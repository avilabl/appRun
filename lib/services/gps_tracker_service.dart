import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart' hide ActivityType;
import '../models/routine.dart';
import '../models/workout_session.dart';

class LiveSegmentAccumulator {
  final int orderIndex;
  final int round;
  final ActivityType activityType;
  final String activityName;
  final int plannedDurationSeconds;

  int actualDurationSeconds = 0;
  double distanceMeters = 0.0;
  double maxSpeedKmh = 0.0;
  double elevationGainMeters = 0.0;

  LiveSegmentAccumulator({
    required this.orderIndex,
    required this.round,
    required this.activityType,
    required this.activityName,
    required this.plannedDurationSeconds,
  });

  double get avgSpeedKmh => actualDurationSeconds > 0
      ? (distanceMeters / actualDurationSeconds) * 3.6
      : 0.0;

  double get caloriesKcal {
    // MET approximation based on speed/activity (assuming ~75kg runner)
    final double met;
    switch (activityType) {
      case ActivityType.walk:
        met = 3.8;
        break;
      case ActivityType.jog:
        met = 7.5;
        break;
      case ActivityType.run:
        met = 11.0;
        break;
      case ActivityType.warmup:
        met = 4.0;
        break;
      case ActivityType.rest:
        met = 1.8;
        break;
    }
    final hours = actualDurationSeconds / 3600.0;
    return met * 75.0 * hours;
  }

  SegmentRecord toRecord() => SegmentRecord(
        orderIndex: orderIndex,
        round: round,
        activityType: activityType,
        activityName: activityName,
        plannedDurationSeconds: plannedDurationSeconds,
        actualDurationSeconds: actualDurationSeconds,
        distanceMeters: distanceMeters,
        avgSpeedKmh: avgSpeedKmh,
        maxSpeedKmh: maxSpeedKmh,
        elevationGainMeters: elevationGainMeters,
        caloriesKcal: caloriesKcal,
      );
}

class GpsTrackerSessionController {
  StreamSubscription<Position>? _positionSub;

  bool isRealGpsAvailable = false;
  bool simulateWhenStationary = true;
  bool usedSimulation = false;

  double currentSpeedKmh = 0.0;
  double maxSpeedKmh = 0.0;
  double totalDistanceMeters = 0.0;
  double totalElevationGainMeters = 0.0;

  Position? _lastRealPosition;
  DateTime? _lastRealPositionTime;

  // Simulated coordinates state (used when testing on PC/Chrome or indoors without satellite movement)
  double _simLat = -34.5711;
  double _simLng = -58.4173;
  double _simAlt = 22.0;
  double _simAngle = 0.0;

  final List<GpsRoutePoint> routePoints = [];
  final List<LiveSegmentAccumulator> segments = [];

  LiveSegmentAccumulator? get currentSegment =>
      segments.isNotEmpty ? segments.last : null;

  Future<void> startTracking({
    required RoutineStep firstStep,
    required int round,
    required VoidCallback onUpdate,
  }) async {
    segments.clear();
    routePoints.clear();
    startNewSegment(step: firstStep, round: round);

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.always ||
            permission == LocationPermission.whileInUse) {
          isRealGpsAvailable = true;

          try {
            final initialPos = await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.high,
                timeLimit: Duration(seconds: 4),
              ),
            );
            _lastRealPosition = initialPos;
            _lastRealPositionTime = DateTime.now();
            _simLat = initialPos.latitude;
            _simLng = initialPos.longitude;
            _simAlt = initialPos.altitude;
          } catch (_) {}

          _positionSub = Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.bestForNavigation,
              distanceFilter: 2,
            ),
          ).listen(
            (Position pos) {
              _onRealPositionReceived(pos, onUpdate);
            },
            onError: (e) {
              debugPrint('GPS stream notice: $e');
            },
          );
        }
      }
    } catch (e) {
      debugPrint('Geolocator init notice: $e');
    }
  }

  void startNewSegment({required RoutineStep step, required int round}) {
    final nextOrder = segments.length + 1;
    segments.add(
      LiveSegmentAccumulator(
        orderIndex: nextOrder,
        round: round,
        activityType: step.type,
        activityName: step.displayName,
        plannedDurationSeconds: step.durationSeconds,
      ),
    );
  }

  void _onRealPositionReceived(Position pos, VoidCallback onUpdate) {
    final seg = currentSegment;
    if (seg == null) return;

    double deltaDist = 0.0;
    double elevGain = 0.0;

    if (_lastRealPosition != null) {
      deltaDist = Geolocator.distanceBetween(
        _lastRealPosition!.latitude,
        _lastRealPosition!.longitude,
        pos.latitude,
        pos.longitude,
      );
      final altDiff = pos.altitude - _lastRealPosition!.altitude;
      if (altDiff > 0.3 && altDiff < 20.0) {
        elevGain = altDiff;
      }
    }

    // Ignore erratic GPS jumps > 80m in a single tick
    if (deltaDist > 80.0) {
      deltaDist = 0.0;
    }

    double speedMps = pos.speed;
    if (speedMps <= 0.1 &&
        deltaDist > 0.5 &&
        _lastRealPositionTime != null) {
      final secs =
          DateTime.now().difference(_lastRealPositionTime!).inMilliseconds /
              1000.0;
      if (secs > 0) {
        speedMps = deltaDist / secs;
      }
    }

    _lastRealPosition = pos;
    _lastRealPositionTime = DateTime.now();

    if (deltaDist > 0.3) {
      totalDistanceMeters += deltaDist;
      seg.distanceMeters += deltaDist;
      totalElevationGainMeters += elevGain;
      seg.elevationGainMeters += elevGain;

      currentSpeedKmh = (speedMps * 3.6).clamp(0.0, 38.0);
      if (currentSpeedKmh > seg.maxSpeedKmh) {
        seg.maxSpeedKmh = currentSpeedKmh;
      }
      if (currentSpeedKmh > maxSpeedKmh) {
        maxSpeedKmh = currentSpeedKmh;
      }

      final totalElapsed =
          segments.fold<int>(0, (s, item) => s + item.actualDurationSeconds);

      routePoints.add(
        GpsRoutePoint(
          latitude: pos.latitude,
          longitude: pos.longitude,
          altitude: pos.altitude,
          speedMps: currentSpeedKmh / 3.6,
          elapsedSeconds: totalElapsed,
          segmentOrderIndex: seg.orderIndex,
          activityType: seg.activityType,
        ),
      );
      onUpdate();
    }
  }

  /// Called once per elapsed second by the WorkoutPlayer timer.
  void onOneSecondTick(int totalElapsedSeconds) {
    final seg = currentSegment;
    if (seg == null) return;
    seg.actualDurationSeconds++;

    final hasRecentRealMovement = _lastRealPositionTime != null &&
        DateTime.now().difference(_lastRealPositionTime!).inSeconds < 5 &&
        currentSpeedKmh > 0.8;

    if (!hasRecentRealMovement && simulateWhenStationary) {
      usedSimulation = true;
      // Realistic target speed (km/h) based on current ActivityType
      final double baseKmh;
      switch (seg.activityType) {
        case ActivityType.walk:
          baseKmh = 5.3;
          break;
        case ActivityType.jog:
          baseKmh = 8.9;
          break;
        case ActivityType.run:
          baseKmh = 13.2;
          break;
        case ActivityType.warmup:
          baseKmh = 4.6;
          break;
        case ActivityType.rest:
          baseKmh = 1.8;
          break;
      }

      final variation = math.sin(totalElapsedSeconds * 0.35) * 0.45;
      currentSpeedKmh = (baseKmh + variation).clamp(0.5, 25.0);
      final speedMps = currentSpeedKmh / 3.6;

      totalDistanceMeters += speedMps;
      seg.distanceMeters += speedMps;

      if (currentSpeedKmh > seg.maxSpeedKmh) {
        seg.maxSpeedKmh = currentSpeedKmh;
      }
      if (currentSpeedKmh > maxSpeedKmh) {
        maxSpeedKmh = currentSpeedKmh;
      }

      if (totalElapsedSeconds % 12 == 0) {
        totalElevationGainMeters += 0.25;
        seg.elevationGainMeters += 0.25;
      }

      // Record a route point every 2 seconds so the map line is smooth and detailed
      if (totalElapsedSeconds % 2 == 0 || routePoints.isEmpty) {
        _simAngle += (speedMps * 2.0) / 260.0;
        final lat = _simLat + 0.0032 * math.sin(_simAngle);
        final lng = _simLng + 0.0045 * (1.0 - math.cos(_simAngle));
        final alt = _simAlt + 3.5 * math.sin(_simAngle * 2.0);

        routePoints.add(
          GpsRoutePoint(
            latitude: lat,
            longitude: lng,
            altitude: alt,
            speedMps: speedMps,
            elapsedSeconds: totalElapsedSeconds,
            segmentOrderIndex: seg.orderIndex,
            activityType: seg.activityType,
          ),
        );
      }
    }
  }

  WorkoutSession buildCompletedSession({
    required Routine routine,
    required DateTime startedAt,
    required bool completedFully,
  }) {
    final endedAt = DateTime.now();
    final validSegments = segments
        .where((s) => s.actualDurationSeconds > 0)
        .map((s) => s.toRecord())
        .toList();

    final totalSecs = validSegments.fold<int>(
      0,
      (sum, s) => sum + s.actualDurationSeconds,
    );
    final avgKmh =
        totalSecs > 0 ? (totalDistanceMeters / totalSecs) * 3.6 : 0.0;
    final totalCalories = validSegments.fold<double>(
      0.0,
      (sum, s) => sum + s.caloriesKcal,
    );
    // Estimate steps (~1.25 steps per meter for mixed walk/run)
    final estimatedSteps = (totalDistanceMeters * 1.22).round();

    return WorkoutSession(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      routineId: routine.id,
      routineName: routine.name,
      startedAt: startedAt,
      endedAt: endedAt,
      completedFully: completedFully,
      usedSimulatedGps: usedSimulation,
      totalDurationSeconds: totalSecs,
      totalDistanceMeters: totalDistanceMeters,
      avgSpeedKmh: avgKmh,
      maxSpeedKmh: maxSpeedKmh,
      totalCaloriesKcal: totalCalories,
      totalElevationGainMeters: totalElevationGainMeters,
      estimatedSteps: estimatedSteps,
      segments: validSegments,
      routePoints: List<GpsRoutePoint>.from(routePoints),
    );
  }

  Future<void> dispose() async {
    await _positionSub?.cancel();
    _positionSub = null;
  }
}
