import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/routine.dart';
import '../models/workout_session.dart';

class SessionDetailScreen extends StatefulWidget {
  final WorkoutSession session;

  const SessionDetailScreen({super.key, required this.session});

  @override
  State<SessionDetailScreen> createState() => _SessionDetailScreenState();
}

class _SessionDetailScreenState extends State<SessionDetailScreen> {
  bool _useStreetMap = true;
  int? _highlightedSegmentOrder;

  String _formatDateHeader(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year;
    final hr = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/$y • $hr:$min hs';
  }

  /// Groups consecutive GPS points by segmentOrderIndex so each segment is drawn
  /// with its exact ActivityType color on the map.
  List<_ColoredPolylineSegment> _buildColoredPolylines() {
    final pts = widget.session.routePoints;
    if (pts.isEmpty) return [];

    final result = <_ColoredPolylineSegment>[];
    List<LatLng> currentCoords = [LatLng(pts.first.latitude, pts.first.longitude)];
    int currentSegOrder = pts.first.segmentOrderIndex;
    ActivityType currentType = pts.first.activityType;

    for (int i = 1; i < pts.length; i++) {
      final p = pts[i];
      final latLng = LatLng(p.latitude, p.longitude);
      if (p.segmentOrderIndex == currentSegOrder) {
        currentCoords.add(latLng);
      } else {
        // Connect smoothly to the first point of the next segment
        currentCoords.add(latLng);
        result.add(
          _ColoredPolylineSegment(
            segmentOrder: currentSegOrder,
            activityType: currentType,
            points: currentCoords,
          ),
        );
        currentCoords = [latLng];
        currentSegOrder = p.segmentOrderIndex;
        currentType = p.activityType;
      }
    }

    if (currentCoords.length >= 2) {
      result.add(
        _ColoredPolylineSegment(
          segmentOrder: currentSegOrder,
          activityType: currentType,
          points: currentCoords,
        ),
      );
    }

    return result;
  }

  LatLngBounds _computeBounds(List<GpsRoutePoint> pts) {
    double minLat = pts.first.latitude;
    double maxLat = pts.first.latitude;
    double minLng = pts.first.longitude;
    double maxLng = pts.first.longitude;

    for (final p in pts) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    // Ensure minimum span so single-point or tiny routes don't zoom infinitely
    if ((maxLat - minLat).abs() < 0.0008) {
      minLat -= 0.0008;
      maxLat += 0.0008;
    }
    if ((maxLng - minLng).abs() < 0.0008) {
      minLng -= 0.0008;
      maxLng += 0.0008;
    }

    return LatLngBounds(
      LatLng(minLat, minLng),
      LatLng(maxLat, maxLng),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    final polylines = _buildColoredPolylines();

    // Aggregate distance and time by ActivityType
    final Map<ActivityType, double> distByType = {};
    final Map<ActivityType, int> timeByType = {};
    for (final seg in s.segments) {
      distByType[seg.activityType] =
          (distByType[seg.activityType] ?? 0.0) + seg.distanceMeters;
      timeByType[seg.activityType] =
          (timeByType[seg.activityType] ?? 0) + seg.actualDurationSeconds;
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.routineName,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              _formatDateHeader(s.startedAt),
              style: const TextStyle(fontSize: 12, color: Colors.white60),
            ),
          ],
        ),
        actions: [
          if (s.usedSimulatedGps)
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Chip(
                visualDensity: VisualDensity.compact,
                avatar: Icon(
                  Icons.satellite_alt_rounded,
                  size: 15,
                  color: Color(0xFF38BDF8),
                ),
                label: Text(
                  'GPS Demo/Interior',
                  style: TextStyle(fontSize: 11),
                ),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          // 1. GPS Colored Route Map Card
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.route_rounded,
                            color: Color(0xFF10B981),
                            size: 22,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'RECORRIDO GPS POR COLORES',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                      SegmentedButton<bool>(
                        style: const ButtonStyle(
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        segments: const [
                          ButtonSegment(
                            value: true,
                            label: Text('Mapa', style: TextStyle(fontSize: 11)),
                            icon: Icon(Icons.map_outlined, size: 15),
                          ),
                          ButtonSegment(
                            value: false,
                            label: Text('Línea', style: TextStyle(fontSize: 11)),
                            icon: Icon(Icons.timeline_rounded, size: 15),
                          ),
                        ],
                        selected: {_useStreetMap},
                        onSelectionChanged: (val) {
                          setState(() => _useStreetMap = val.first);
                        },
                      ),
                    ],
                  ),
                ),
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(22),
                  ),
                  child: SizedBox(
                    height: 290,
                    width: double.infinity,
                    child: s.routePoints.length < 2
                        ? const Center(
                            child: Text(
                              'Sin suficientes puntos GPS en esta sesión.',
                              style: TextStyle(color: Colors.white54),
                            ),
                          )
                        : _useStreetMap
                            ? _buildInteractiveMap(polylines)
                            : _buildVectorRouteCanvas(s.routePoints),
                  ),
                ),
                // Color Legend + Segment Filter Pills
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ChoiceChip(
                              label: const Text('Todos los segmentos'),
                              selected: _highlightedSegmentOrder == null,
                              onSelected: (_) => setState(
                                () => _highlightedSegmentOrder = null,
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                            const SizedBox(width: 6),
                            ...s.segments.map((seg) {
                              final isSelected =
                                  _highlightedSegmentOrder == seg.orderIndex;
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  avatar: CircleAvatar(
                                    backgroundColor: seg.activityType.color,
                                    radius: 6,
                                  ),
                                  label: Text(
                                    '#${seg.orderIndex} ${seg.activityName} (${seg.formattedDistance})',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  selected: isSelected,
                                  selectedColor: seg.activityType.color
                                      .withValues(alpha: 0.3),
                                  visualDensity: VisualDensity.compact,
                                  onSelected: (_) {
                                    setState(() {
                                      _highlightedSegmentOrder = isSelected
                                          ? null
                                          : seg.orderIndex;
                                    });
                                  },
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 2. Linear Proportional Segment Bar (Línea de Recorrido y Distancias)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.linear_scale_rounded,
                      color: Color(0xFF38BDF8),
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'LÍNEA DE SEGMENTOS Y DISTANCIAS',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Proportional multi-color bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    height: 22,
                    child: Row(
                      children: s.segments.map((seg) {
                        final weight = math
                            .max(seg.distanceMeters, 10.0)
                            .round();
                        return Expanded(
                          flex: weight,
                          child: Tooltip(
                            message:
                                '#${seg.orderIndex} ${seg.activityName}: ${seg.formattedDistance} (${seg.avgSpeedKmh.toStringAsFixed(1)} km/h)',
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _highlightedSegmentOrder =
                                      _highlightedSegmentOrder == seg.orderIndex
                                          ? null
                                          : seg.orderIndex;
                                });
                              },
                              child: Container(
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 1),
                                color: seg.activityType.color,
                                alignment: Alignment.center,
                                child: Text(
                                  '#${seg.orderIndex}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Activity Type Breakdown summary pills
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: distByType.entries.map((entry) {
                    final type = entry.key;
                    final dist = entry.value;
                    final secs = timeByType[type] ?? 0;
                    final pct = s.totalDistanceMeters > 0
                        ? ((dist / s.totalDistanceMeters) * 100).round()
                        : 0;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: type.color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: type.color.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(type.icon, size: 15, color: type.color),
                          const SizedBox(width: 6),
                          Text(
                            '${type.defaultName}: ${formatDistance(dist)} ($pct%) • ${formatDurationClock(secs)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 3. Complete Metrics Grid (8 Cards with all GPS metrics)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Text(
              'MÉTRICAS GENERALES DEL ENTRENAMIENTO',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: Colors.white60,
              ),
            ),
          ),
          const SizedBox(height: 6),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.15,
            children: [
              _MetricTile(
                icon: Icons.straighten_rounded,
                color: const Color(0xFF10B981),
                label: 'DISTANCIA TOTAL',
                value: s.formattedDistance,
                sub: '${s.totalDistanceMeters.toStringAsFixed(0)} metros',
              ),
              _MetricTile(
                icon: Icons.timer_rounded,
                color: const Color(0xFF38BDF8),
                label: 'TIEMPO ACTIVO',
                value: s.formattedDuration,
                sub: s.completedFully ? 'Rutina completa' : 'Sesión parcial',
              ),
              _MetricTile(
                icon: Icons.speed_rounded,
                color: const Color(0xFFF59E0B),
                label: 'VELOCIDAD PROM.',
                value: '${s.avgSpeedKmh.toStringAsFixed(1)} km/h',
                sub: 'Máx: ${s.maxSpeedKmh.toStringAsFixed(1)} km/h',
              ),
              _MetricTile(
                icon: Icons.av_timer_rounded,
                color: const Color(0xFFEC4899),
                label: 'RITMO PROM. (PACE)',
                value: s.formattedAvgPace,
                sub: 'Mejor: ${s.formattedBestPace}',
              ),
              _MetricTile(
                icon: Icons.local_fire_department_rounded,
                color: const Color(0xFFEF4444),
                label: 'CALORÍAS EST.',
                value: '${s.totalCaloriesKcal.toStringAsFixed(0)} kcal',
                sub:
                    '${(s.totalCaloriesKcal / math.max(s.totalDurationSeconds / 60, 1)).toStringAsFixed(1)} kcal/min',
              ),
              _MetricTile(
                icon: Icons.terrain_rounded,
                color: const Color(0xFF8B5CF6),
                label: 'DESNIVEL Y PASOS',
                value: '+${s.totalElevationGainMeters.toStringAsFixed(1)} m',
                sub: '${s.estimatedSteps} pasos (${s.avgCadenceSpm} p/m)',
              ),
            ],
          ),

          const SizedBox(height: 18),

          // 4. Speed Line Chart (Curva de Velocidad km/h en línea)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.show_chart_rounded,
                          color: Color(0xFFF59E0B),
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'CURVA DE VELOCIDAD (KM/H) EN EL TIEMPO',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Máx ${s.maxSpeedKmh.toStringAsFixed(1)} km/h',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFF59E0B),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 170,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _SpeedLineChartPainter(
                      points: s.routePoints,
                      avgSpeedKmh: s.avgSpeedKmh,
                      maxSpeedKmh: s.maxSpeedKmh,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          if (s.effortFeedback != null ||
              (s.notes != null && s.notes!.trim().isNotEmpty)) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: (s.effortFeedback?.color ?? const Color(0xFF38BDF8))
                      .withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.rate_review_rounded,
                            color: Color(0xFF38BDF8),
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'SENSACIÓN Y NOTAS',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                      if (s.effortFeedback != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: s.effortFeedback!.color
                                .withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${s.effortFeedback!.emoji} ${s.effortFeedback!.label}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: s.effortFeedback!.color,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (s.notes != null && s.notes!.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      s.notes!.trim(),
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white70,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],

          // 5. Detailed Segment Split Table (Tabla de Segmentos)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.table_chart_rounded,
                      color: Color(0xFF38BDF8),
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'TABLA DETALLADA POR SEGMENTO',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowHeight: 40,
                    dataRowMinHeight: 44,
                    dataRowMaxHeight: 48,
                    columnSpacing: 18,
                    horizontalMargin: 8,
                    headingTextStyle: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: Colors.white70,
                    ),
                    columns: const [
                      DataColumn(label: Text('#')),
                      DataColumn(label: Text('Actividad')),
                      DataColumn(label: Text('Distancia'), numeric: true),
                      DataColumn(label: Text('Tiempo'), numeric: true),
                      DataColumn(label: Text('Vel. Prom'), numeric: true),
                      DataColumn(label: Text('Vel. Máx'), numeric: true),
                      DataColumn(label: Text('Ritmo'), numeric: true),
                      DataColumn(label: Text('Kcal'), numeric: true),
                    ],
                    rows: s.segments.map((seg) {
                      final isHighlighted =
                          _highlightedSegmentOrder == seg.orderIndex;
                      return DataRow(
                        selected: isHighlighted,
                        onSelectChanged: (_) {
                          setState(() {
                            _highlightedSegmentOrder = isHighlighted
                                ? null
                                : seg.orderIndex;
                          });
                        },
                        cells: [
                          DataCell(
                            Text(
                              '${seg.orderIndex} (V${seg.round})',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: seg.activityType.color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  () {
                                    final extras = <String>[];
                                    if (seg.actualReps != null) {
                                      extras.add('${seg.actualReps}r');
                                    }
                                    if (seg.actualWeightKg != null &&
                                        seg.actualWeightKg! > 0) {
                                      final w = seg.actualWeightKg!;
                                      final wStr = w == w.roundToDouble()
                                          ? w.toInt().toString()
                                          : w.toStringAsFixed(1);
                                      extras.add('${wStr}kg');
                                    }
                                    return extras.isEmpty
                                        ? seg.activityName
                                        : '${seg.activityName} (${extras.join(" • ")})';
                                  }(),
                                  style: TextStyle(
                                    color: seg.activityType.color,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          DataCell(
                            Text(
                              seg.formattedDistance,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          DataCell(Text(seg.formattedDuration)),
                          DataCell(
                            Text(
                              '${seg.avgSpeedKmh.toStringAsFixed(1)} km/h',
                              style: const TextStyle(
                                color: Color(0xFF38BDF8),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          DataCell(
                            Text('${seg.maxSpeedKmh.toStringAsFixed(1)} km/h'),
                          ),
                          DataCell(Text(seg.formattedPace)),
                          DataCell(
                            Text('${seg.caloriesKcal.toStringAsFixed(0)} kcal'),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInteractiveMap(List<_ColoredPolylineSegment> polylines) {
    final pts = widget.session.routePoints;
    final bounds = _computeBounds(pts);

    // Build transition markers for Start, Each Segment Start, and Finish
    final markers = <Marker>[];
    int? lastSeg;
    for (int i = 0; i < pts.length; i++) {
      final p = pts[i];
      if (i == 0) {
        markers.add(
          Marker(
            point: LatLng(p.latitude, p.longitude),
            width: 34,
            height: 34,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF10B981),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.play_arrow_rounded,
                size: 18,
                color: Colors.black,
              ),
            ),
          ),
        );
        lastSeg = p.segmentOrderIndex;
      } else if (p.segmentOrderIndex != lastSeg) {
        lastSeg = p.segmentOrderIndex;
        markers.add(
          Marker(
            point: LatLng(p.latitude, p.longitude),
            width: 24,
            height: 24,
            child: Container(
              decoration: BoxDecoration(
                color: p.activityType.color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(
                '${p.segmentOrderIndex}',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ),
          ),
        );
      }
    }

    // Finish marker
    final lastPt = pts.last;
    markers.add(
      Marker(
        point: LatLng(lastPt.latitude, lastPt.longitude),
        width: 34,
        height: 34,
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFEF4444),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.flag_rounded,
            size: 17,
            color: Colors.white,
          ),
        ),
      ),
    );

    return FlutterMap(
      options: MapOptions(
        initialCameraFit: CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.all(36),
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.apprun.intervalos',
        ),
        PolylineLayer(
          polylines: polylines.map((seg) {
            final isDimmed = _highlightedSegmentOrder != null &&
                _highlightedSegmentOrder != seg.segmentOrder;
            return Polyline(
              points: seg.points,
              strokeWidth: isDimmed ? 4.0 : 7.0,
              color: isDimmed
                  ? seg.activityType.color.withValues(alpha: 0.25)
                  : seg.activityType.color,
            );
          }).toList(),
        ),
        MarkerLayer(markers: markers),
      ],
    );
  }

  Widget _buildVectorRouteCanvas(List<GpsRoutePoint> points) {
    return Container(
      color: const Color(0xFF090D16),
      padding: const EdgeInsets.all(20),
      child: CustomPaint(
        painter: _VectorRoutePainter(
          points: points,
          highlightedSegmentOrder: _highlightedSegmentOrder,
        ),
      ),
    );
  }
}

class _ColoredPolylineSegment {
  final int segmentOrder;
  final ActivityType activityType;
  final List<LatLng> points;

  const _ColoredPolylineSegment({
    required this.segmentOrder,
    required this.activityType,
    required this.points,
  });
}

class _MetricTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final String sub;

  const _MetricTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.sub,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.white54,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  sub,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.white60,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VectorRoutePainter extends CustomPainter {
  final List<GpsRoutePoint> points;
  final int? highlightedSegmentOrder;

  _VectorRoutePainter({
    required this.points,
    this.highlightedSegmentOrder,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    // Draw subtle grid lines
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..strokeWidth = 1;
    for (int i = 1; i < 5; i++) {
      final dy = (size.height / 5) * i;
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), gridPaint);
      final dx = (size.width / 5) * i;
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), gridPaint);
    }

    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;

    for (final p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    final latSpan = math.max(maxLat - minLat, 0.0001);
    final lngSpan = math.max(maxLng - minLng, 0.0001);

    Offset toCanvas(GpsRoutePoint p) {
      final nx = (p.longitude - minLng) / lngSpan;
      final ny = 1.0 - ((p.latitude - minLat) / latSpan);
      return Offset(
        16 + nx * (size.width - 32),
        16 + ny * (size.height - 32),
      );
    }

    for (int i = 0; i < points.length - 1; i++) {
      final p1 = points[i];
      final p2 = points[i + 1];
      final isDimmed = highlightedSegmentOrder != null &&
          highlightedSegmentOrder != p1.segmentOrderIndex;
      final paint = Paint()
        ..color = isDimmed
            ? p1.activityType.color.withValues(alpha: 0.22)
            : p1.activityType.color
        ..strokeWidth = isDimmed ? 3.5 : 6.0
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(toCanvas(p1), toCanvas(p2), paint);
    }

    // Draw start and finish circles
    final startOffset = toCanvas(points.first);
    final endOffset = toCanvas(points.last);
    canvas.drawCircle(
      startOffset,
      7,
      Paint()..color = const Color(0xFF10B981),
    );
    canvas.drawCircle(
      endOffset,
      7,
      Paint()..color = const Color(0xFFEF4444),
    );
  }

  @override
  bool shouldRepaint(covariant _VectorRoutePainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.highlightedSegmentOrder != highlightedSegmentOrder;
}

class _SpeedLineChartPainter extends CustomPainter {
  final List<GpsRoutePoint> points;
  final double avgSpeedKmh;
  final double maxSpeedKmh;

  _SpeedLineChartPainter({
    required this.points,
    required this.avgSpeedKmh,
    required this.maxSpeedKmh,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final chartMaxSpeed = math.max(maxSpeedKmh * 1.15, 10.0);
    const double leftPad = 34.0;
    const double bottomPad = 20.0;
    final double w = size.width - leftPad;
    final double h = size.height - bottomPad;

    // Horizontal reference lines + labels
    final gridPaint = Paint()
      ..color = Colors.white12
      ..strokeWidth = 1;

    for (int i = 0; i <= 3; i++) {
      final val = (chartMaxSpeed / 3) * i;
      final y = h - (val / chartMaxSpeed) * h;
      canvas.drawLine(Offset(leftPad, y), Offset(size.width, y), gridPaint);

      final tp = TextPainter(
        text: TextSpan(
          text: val.toStringAsFixed(0),
          style: const TextStyle(color: Colors.white54, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - 6));
    }

    // Average speed line
    if (avgSpeedKmh > 0) {
      final avgY = (h - (avgSpeedKmh / chartMaxSpeed) * h).clamp(0.0, h);
      final avgPaint = Paint()
        ..color = const Color(0xFF38BDF8).withValues(alpha: 0.6)
        ..strokeWidth = 1.2;
      canvas.drawLine(Offset(leftPad, avgY), Offset(size.width, avgY), avgPaint);
    }

    // Colored speed line segments
    for (int i = 0; i < points.length - 1; i++) {
      final p1 = points[i];
      final p2 = points[i + 1];

      final x1 = leftPad + (i / (points.length - 1)) * w;
      final x2 = leftPad + ((i + 1) / (points.length - 1)) * w;

      final y1 = (h - (p1.speedKmh / chartMaxSpeed) * h).clamp(2.0, h);
      final y2 = (h - (p2.speedKmh / chartMaxSpeed) * h).clamp(2.0, h);

      final linePaint = Paint()
        ..color = p1.activityType.color
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SpeedLineChartPainter oldDelegate) =>
      oldDelegate.points != points;
}
