import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'routine.dart';

enum EffortLevel {
  easy,
  justRight,
  hard;

  String get label {
    switch (this) {
      case EffortLevel.easy:
        return 'Fácil';
      case EffortLevel.justRight:
        return 'Justo';
      case EffortLevel.hard:
        return 'Muy duro';
    }
  }

  String get emoji {
    switch (this) {
      case EffortLevel.easy:
        return '😌';
      case EffortLevel.justRight:
        return '💪';
      case EffortLevel.hard:
        return '🔥';
    }
  }

  Color get color {
    switch (this) {
      case EffortLevel.easy:
        return const Color(0xFF10B981);
      case EffortLevel.justRight:
        return const Color(0xFF38BDF8);
      case EffortLevel.hard:
        return const Color(0xFFEF4444);
    }
  }
}

class GpsRoutePoint {
  final double latitude;
  final double longitude;
  final double altitude;
  final double speedMps;
  final int elapsedSeconds;
  final int segmentOrderIndex;
  final ActivityType activityType;

  const GpsRoutePoint({
    required this.latitude,
    required this.longitude,
    this.altitude = 25.0,
    required this.speedMps,
    required this.elapsedSeconds,
    required this.segmentOrderIndex,
    required this.activityType,
  });

  double get speedKmh => speedMps * 3.6;

  Map<String, dynamic> toJson() => {
        'lat': latitude,
        'lng': longitude,
        'alt': altitude,
        'spd': speedMps,
        'sec': elapsedSeconds,
        'seg': segmentOrderIndex,
        'type': activityType.name,
      };

  factory GpsRoutePoint.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String? ?? 'walk';
    final actType = ActivityType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => ActivityType.walk,
    );
    return GpsRoutePoint(
      latitude: (json['lat'] as num?)?.toDouble() ?? -34.6037,
      longitude: (json['lng'] as num?)?.toDouble() ?? -58.3816,
      altitude: (json['alt'] as num?)?.toDouble() ?? 25.0,
      speedMps: (json['spd'] as num?)?.toDouble() ?? 0.0,
      elapsedSeconds: (json['sec'] as num?)?.toInt() ?? 0,
      segmentOrderIndex: (json['seg'] as num?)?.toInt() ?? 0,
      activityType: actType,
    );
  }
}

class SegmentRecord {
  final int orderIndex; // 1-based index across whole workout
  final int round; // 1-based round
  final ActivityType activityType;
  final String activityName;
  final int plannedDurationSeconds;
  final int actualDurationSeconds;
  final double distanceMeters;
  final double avgSpeedKmh;
  final double maxSpeedKmh;
  final double elevationGainMeters;
  final double caloriesKcal;
  final int? actualReps;
  final double? actualWeightKg;

  const SegmentRecord({
    required this.orderIndex,
    required this.round,
    required this.activityType,
    required this.activityName,
    required this.plannedDurationSeconds,
    required this.actualDurationSeconds,
    required this.distanceMeters,
    required this.avgSpeedKmh,
    required this.maxSpeedKmh,
    this.elevationGainMeters = 0.0,
    required this.caloriesKcal,
    this.actualReps,
    this.actualWeightKg,
  });

  String get formattedDuration => formatDurationClock(actualDurationSeconds);

  String get formattedDistance => formatDistance(distanceMeters);

  String get formattedPace => formatPaceFromKmh(avgSpeedKmh);

  Map<String, dynamic> toJson() => {
        'orderIndex': orderIndex,
        'round': round,
        'activityType': activityType.name,
        'activityName': activityName,
        'plannedDurationSeconds': plannedDurationSeconds,
        'actualDurationSeconds': actualDurationSeconds,
        'distanceMeters': distanceMeters,
        'avgSpeedKmh': avgSpeedKmh,
        'maxSpeedKmh': maxSpeedKmh,
        'elevationGainMeters': elevationGainMeters,
        'caloriesKcal': caloriesKcal,
        if (actualReps != null) 'actualReps': actualReps,
        if (actualWeightKg != null) 'actualWeightKg': actualWeightKg,
      };

  factory SegmentRecord.fromJson(Map<String, dynamic> json) {
    final typeName = json['activityType'] as String? ?? 'walk';
    final actType = ActivityType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => ActivityType.walk,
    );
    return SegmentRecord(
      orderIndex: (json['orderIndex'] as num?)?.toInt() ?? 1,
      round: (json['round'] as num?)?.toInt() ?? 1,
      activityType: actType,
      activityName: json['activityName'] as String? ?? actType.defaultName,
      plannedDurationSeconds:
          (json['plannedDurationSeconds'] as num?)?.toInt() ?? 60,
      actualDurationSeconds:
          (json['actualDurationSeconds'] as num?)?.toInt() ?? 60,
      distanceMeters: (json['distanceMeters'] as num?)?.toDouble() ?? 0.0,
      avgSpeedKmh: (json['avgSpeedKmh'] as num?)?.toDouble() ?? 0.0,
      maxSpeedKmh: (json['maxSpeedKmh'] as num?)?.toDouble() ?? 0.0,
      elevationGainMeters:
          (json['elevationGainMeters'] as num?)?.toDouble() ?? 0.0,
      caloriesKcal: (json['caloriesKcal'] as num?)?.toDouble() ?? 0.0,
      actualReps: (json['actualReps'] as num?)?.toInt(),
      actualWeightKg: (json['actualWeightKg'] as num?)?.toDouble(),
    );
  }
}

class WorkoutSession {
  final String id;
  final String routineId;
  final String routineName;
  final DateTime startedAt;
  final DateTime endedAt;
  final bool completedFully;
  final bool usedSimulatedGps;
  final int totalDurationSeconds;
  final double totalDistanceMeters;
  final double avgSpeedKmh;
  final double maxSpeedKmh;
  final double totalCaloriesKcal;
  final double totalElevationGainMeters;
  final int estimatedSteps;
  final EffortLevel? effortFeedback;
  final String? notes;
  final List<SegmentRecord> segments;
  final List<GpsRoutePoint> routePoints;

  const WorkoutSession({
    required this.id,
    required this.routineId,
    required this.routineName,
    required this.startedAt,
    required this.endedAt,
    required this.completedFully,
    this.usedSimulatedGps = false,
    required this.totalDurationSeconds,
    required this.totalDistanceMeters,
    required this.avgSpeedKmh,
    required this.maxSpeedKmh,
    required this.totalCaloriesKcal,
    required this.totalElevationGainMeters,
    required this.estimatedSteps,
    this.effortFeedback,
    this.notes,
    required this.segments,
    required this.routePoints,
  });

  WorkoutSession copyWith({
    EffortLevel? effortFeedback,
    String? notes,
  }) {
    return WorkoutSession(
      id: id,
      routineId: routineId,
      routineName: routineName,
      startedAt: startedAt,
      endedAt: endedAt,
      completedFully: completedFully,
      usedSimulatedGps: usedSimulatedGps,
      totalDurationSeconds: totalDurationSeconds,
      totalDistanceMeters: totalDistanceMeters,
      avgSpeedKmh: avgSpeedKmh,
      maxSpeedKmh: maxSpeedKmh,
      totalCaloriesKcal: totalCaloriesKcal,
      totalElevationGainMeters: totalElevationGainMeters,
      estimatedSteps: estimatedSteps,
      effortFeedback: effortFeedback ?? this.effortFeedback,
      notes: notes ?? this.notes,
      segments: segments,
      routePoints: routePoints,
    );
  }

  String get formattedDuration => formatDurationClock(totalDurationSeconds);

  String get formattedDistance => formatDistance(totalDistanceMeters);

  String get formattedAvgPace => formatPaceFromKmh(avgSpeedKmh);

  String get formattedBestPace => formatPaceFromKmh(maxSpeedKmh);

  int get avgCadenceSpm => totalDurationSeconds > 0
      ? ((estimatedSteps / totalDurationSeconds) * 60).round()
      : 0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'routineId': routineId,
        'routineName': routineName,
        'startedAt': startedAt.toIso8601String(),
        'endedAt': endedAt.toIso8601String(),
        'completedFully': completedFully,
        'usedSimulatedGps': usedSimulatedGps,
        'totalDurationSeconds': totalDurationSeconds,
        'totalDistanceMeters': totalDistanceMeters,
        'avgSpeedKmh': avgSpeedKmh,
        'maxSpeedKmh': maxSpeedKmh,
        'totalCaloriesKcal': totalCaloriesKcal,
        'totalElevationGainMeters': totalElevationGainMeters,
        'estimatedSteps': estimatedSteps,
        if (effortFeedback != null) 'effortFeedback': effortFeedback!.name,
        if (notes != null) 'notes': notes,
        'segments': segments.map((s) => s.toJson()).toList(),
        'routePoints': routePoints.map((p) => p.toJson()).toList(),
      };

  factory WorkoutSession.fromJson(Map<String, dynamic> json) {
    final effortName = json['effortFeedback'] as String?;
    final effort = effortName != null
        ? EffortLevel.values.firstWhere(
            (e) => e.name == effortName,
            orElse: () => EffortLevel.justRight,
          )
        : null;
    return WorkoutSession(
      id: json['id'] as String? ?? '',
      routineId: json['routineId'] as String? ?? '',
      routineName: json['routineName'] as String? ?? 'Entrenamiento',
      startedAt: DateTime.tryParse(json['startedAt'] as String? ?? '') ??
          DateTime.now(),
      endedAt:
          DateTime.tryParse(json['endedAt'] as String? ?? '') ?? DateTime.now(),
      completedFully: json['completedFully'] as bool? ?? true,
      usedSimulatedGps: json['usedSimulatedGps'] as bool? ?? false,
      totalDurationSeconds:
          (json['totalDurationSeconds'] as num?)?.toInt() ?? 0,
      totalDistanceMeters:
          (json['totalDistanceMeters'] as num?)?.toDouble() ?? 0.0,
      avgSpeedKmh: (json['avgSpeedKmh'] as num?)?.toDouble() ?? 0.0,
      maxSpeedKmh: (json['maxSpeedKmh'] as num?)?.toDouble() ?? 0.0,
      totalCaloriesKcal: (json['totalCaloriesKcal'] as num?)?.toDouble() ?? 0.0,
      totalElevationGainMeters:
          (json['totalElevationGainMeters'] as num?)?.toDouble() ?? 0.0,
      estimatedSteps: (json['estimatedSteps'] as num?)?.toInt() ?? 0,
      effortFeedback: effort,
      notes: json['notes'] as String?,
      segments: (json['segments'] as List<dynamic>? ?? [])
          .map((e) => SegmentRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
      routePoints: (json['routePoints'] as List<dynamic>? ?? [])
          .map((e) => GpsRoutePoint.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  static String encodeList(List<WorkoutSession> sessions) =>
      jsonEncode(sessions.map((s) => s.toJson()).toList());

  static List<WorkoutSession> decodeList(String source) {
    final list = jsonDecode(source) as List<dynamic>;
    return list
        .map((e) => WorkoutSession.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Creates a realistic sample session with GPS route coordinates so the user
  /// can inspect how the map, color segments, speed chart, and split table look right away.
  static WorkoutSession createSampleSession() {
    final now = DateTime.now().subtract(const Duration(hours: 2));
    // Parque Tres de Febrero / Palermo lake loop coordinates in Buenos Aires
    const double baseLat = -34.5711;
    const double baseLng = -58.4173;

    final segments = <SegmentRecord>[
      const SegmentRecord(
        orderIndex: 1,
        round: 1,
        activityType: ActivityType.walk,
        activityName: 'Caminata',
        plannedDurationSeconds: 300,
        actualDurationSeconds: 300,
        distanceMeters: 440.0,
        avgSpeedKmh: 5.28,
        maxSpeedKmh: 5.8,
        elevationGainMeters: 3.2,
        caloriesKcal: 26.5,
      ),
      const SegmentRecord(
        orderIndex: 2,
        round: 1,
        activityType: ActivityType.run,
        activityName: 'Corriendo',
        plannedDurationSeconds: 120,
        actualDurationSeconds: 120,
        distanceMeters: 415.0,
        avgSpeedKmh: 12.45,
        maxSpeedKmh: 13.8,
        elevationGainMeters: 4.5,
        caloriesKcal: 34.0,
      ),
      const SegmentRecord(
        orderIndex: 3,
        round: 1,
        activityType: ActivityType.jog,
        activityName: 'Trote',
        plannedDurationSeconds: 300,
        actualDurationSeconds: 300,
        distanceMeters: 735.0,
        avgSpeedKmh: 8.82,
        maxSpeedKmh: 9.6,
        elevationGainMeters: 5.1,
        caloriesKcal: 58.2,
      ),
      const SegmentRecord(
        orderIndex: 4,
        round: 1,
        activityType: ActivityType.walk,
        activityName: 'Caminata final',
        plannedDurationSeconds: 180,
        actualDurationSeconds: 180,
        distanceMeters: 255.0,
        avgSpeedKmh: 5.10,
        maxSpeedKmh: 5.5,
        elevationGainMeters: 1.8,
        caloriesKcal: 15.3,
      ),
    ];

    final points = <GpsRoutePoint>[];
    int elapsed = 0;
    double angle = 0.0;
    double currentLat = baseLat;
    double currentLng = baseLng;
    double currentAlt = 22.0;

    for (final seg in segments) {
      final stepCount = seg.actualDurationSeconds ~/ 5;
      final baseSpeedMps = seg.avgSpeedKmh / 3.6;

      for (int i = 0; i <= stepCount; i++) {
        final wave = math.sin(i * 0.45) * 0.25;
        final speedMps = (baseSpeedMps + wave).clamp(0.8, 5.5);
        // Advance along a curved park circuit
        angle += (speedMps * 5.0) / 310.0;
        currentLat = baseLat + 0.0038 * math.sin(angle);
        currentLng = baseLng + 0.0052 * (1.0 - math.cos(angle));
        currentAlt = 22.0 + 4.0 * math.sin(angle * 2.0);

        points.add(
          GpsRoutePoint(
            latitude: currentLat,
            longitude: currentLng,
            altitude: currentAlt,
            speedMps: speedMps,
            elapsedSeconds: elapsed,
            segmentOrderIndex: seg.orderIndex,
            activityType: seg.activityType,
          ),
        );
        elapsed += 5;
      }
    }

    return WorkoutSession(
      id: 'sample_session_1',
      routineId: 'default_custom_1',
      routineName: 'Mi Entrenamiento Base (15 min)',
      startedAt: now.subtract(const Duration(minutes: 15)),
      endedAt: now,
      completedFully: true,
      usedSimulatedGps: true,
      totalDurationSeconds: 900,
      totalDistanceMeters: 1845.0,
      avgSpeedKmh: 7.38,
      maxSpeedKmh: 13.8,
      totalCaloriesKcal: 134.0,
      totalElevationGainMeters: 14.6,
      estimatedSteps: 2180,
      segments: segments,
      routePoints: points,
    );
  }
}

String formatDurationClock(int totalSeconds) {
  final hrs = totalSeconds ~/ 3600;
  final mins = (totalSeconds % 3600) ~/ 60;
  final secs = totalSeconds % 60;
  if (hrs > 0) {
    return '${hrs}h ${mins.toString().padLeft(2, '0')}m ${secs.toString().padLeft(2, '0')}s';
  }
  return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
}

String formatDistance(double meters) {
  if (meters >= 1000) {
    return '${(meters / 1000).toStringAsFixed(2)} km';
  }
  return '${meters.round()} m';
}

String formatPaceFromKmh(double speedKmh) {
  if (speedKmh <= 0.3) return '--\'--"/km';
  final minutesPerKm = 60.0 / speedKmh;
  if (minutesPerKm > 59) return '>59\'/km';
  final wholeMins = minutesPerKm.floor();
  final remSecs = ((minutesPerKm - wholeMins) * 60).round().clamp(0, 59);
  return '$wholeMins\'${remSecs.toString().padLeft(2, '0')}"/km';
}
