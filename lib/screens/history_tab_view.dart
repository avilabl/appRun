import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/workout_session.dart';
import 'session_detail_screen.dart';

class HistoryTabView extends StatelessWidget {
  final List<WorkoutSession> sessions;
  final ValueChanged<String> onDeleteSession;
  final VoidCallback onRestoreSample;

  const HistoryTabView({
    super.key,
    required this.sessions,
    required this.onDeleteSession,
    required this.onRestoreSample,
  });

  String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year;
    final hr = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/$y • $hr:$min hs';
  }

  @override
  Widget build(BuildContext context) {
    final totalMeters = sessions.fold<double>(
      0.0,
      (sum, s) => sum + s.totalDistanceMeters,
    );
    final totalSeconds = sessions.fold<int>(
      0,
      (sum, s) => sum + s.totalDurationSeconds,
    );
    final totalKcal = sessions.fold<double>(
      0.0,
      (sum, s) => sum + s.totalCaloriesKcal,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Global Cumulative Stats Header
        Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF10B981).withValues(alpha: 0.22),
                const Color(0xFF0284C7).withValues(alpha: 0.18),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFF10B981).withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _GlobalStatColumn(
                label: 'SESIONES',
                value: '${sessions.length}',
                icon: Icons.emoji_events_rounded,
              ),
              _GlobalStatColumn(
                label: 'DISTANCIA TOTAL',
                value: formatDistance(totalMeters),
                icon: Icons.route_rounded,
              ),
              _GlobalStatColumn(
                label: 'TIEMPO TOTAL',
                value: formatDurationClock(totalSeconds),
                icon: Icons.timer_outlined,
              ),
              _GlobalStatColumn(
                label: 'CALORÍAS',
                value: '${totalKcal.round()} kcal',
                icon: Icons.local_fire_department_rounded,
              ),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'HISTORIAL DE SESIONES GPS',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                  color: Colors.white60,
                ),
              ),
              if (sessions.isEmpty)
                TextButton.icon(
                  onPressed: onRestoreSample,
                  icon: const Icon(Icons.auto_graph_rounded, size: 16),
                  label: const Text('Cargar sesión demo GPS'),
                ),
            ],
          ),
        ),

        Expanded(
          child: sessions.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.satellite_alt_rounded,
                        size: 58,
                        color: Colors.white24,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Todavía no hay sesiones registradas.\nAl entrenar una rutina se guardará el recorrido GPS acá.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white60),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: onRestoreSample,
                        icon: const Icon(Icons.map_rounded),
                        label: const Text('Ver sesión de ejemplo con GPS'),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                  itemCount: sessions.length,
                  itemBuilder: (context, index) {
                    final s = sessions[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 7),
                      color: const Color(0xFF1E293B),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: const BorderSide(color: Colors.white10),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => SessionDetailScreen(session: s),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF10B981)
                                          .withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(
                                      Icons.route_rounded,
                                      color: Color(0xFF10B981),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.routineName,
                                          style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _formatDate(s.startedAt),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.white60,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Eliminar sesión',
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 20,
                                      color: Colors.white54,
                                    ),
                                    onPressed: () => onDeleteSession(s.id),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),

                              // Key Metrics Row
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                  horizontal: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0F172A),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    _SessionMiniStat(
                                      label: 'DISTANCIA',
                                      value: s.formattedDistance,
                                      color: const Color(0xFF10B981),
                                    ),
                                    _SessionMiniStat(
                                      label: 'TIEMPO',
                                      value: s.formattedDuration,
                                      color: Colors.white,
                                    ),
                                    _SessionMiniStat(
                                      label: 'VEL. PROM',
                                      value:
                                          '${s.avgSpeedKmh.toStringAsFixed(1)} km/h',
                                      color: const Color(0xFF38BDF8),
                                    ),
                                    _SessionMiniStat(
                                      label: 'RITMO',
                                      value: s.formattedAvgPace,
                                      color: const Color(0xFFF59E0B),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 12),

                              // Colored Segment Distance Line
                              if (s.segments.isNotEmpty) ...[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: SizedBox(
                                    height: 10,
                                    child: Row(
                                      children: s.segments.map((seg) {
                                        return Expanded(
                                          flex: math
                                              .max(seg.distanceMeters, 10.0)
                                              .round(),
                                          child: Container(
                                            margin: const EdgeInsets.symmetric(
                                              horizontal: 0.8,
                                            ),
                                            color: seg.activityType.color,
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            '${s.segments.length} segmentos • Máx ${s.maxSpeedKmh.toStringAsFixed(1)} km/h • ${s.totalCaloriesKcal.round()} kcal',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.white60,
                                            ),
                                          ),
                                          if (s.effortFeedback != null)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: s.effortFeedback!.color
                                                    .withValues(alpha: 0.16),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                '${s.effortFeedback!.emoji} ${s.effortFeedback!.label}',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                  color:
                                                      s.effortFeedback!.color,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Row(
                                      children: [
                                        Text(
                                          'Ver mapa y tabla',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF38BDF8),
                                          ),
                                        ),
                                        SizedBox(width: 4),
                                        Icon(
                                          Icons.arrow_forward_ios_rounded,
                                          size: 12,
                                          color: Color(0xFF38BDF8),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _GlobalStatColumn extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _GlobalStatColumn({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF10B981)),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            color: Colors.white60,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _SessionMiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SessionMiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            color: Colors.white54,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}
