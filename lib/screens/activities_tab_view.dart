import 'package:flutter/material.dart';
import '../models/activity_item.dart';
import '../services/sound_service.dart';

class ActivitiesTabView extends StatelessWidget {
  final List<ActivityItem> activities;
  final VoidCallback onCreateActivity;
  final ValueChanged<ActivityItem> onEditActivity;
  final ValueChanged<ActivityItem> onDeleteActivity;
  final VoidCallback onRestoreDefaults;

  const ActivitiesTabView({
    super.key,
    required this.activities,
    required this.onCreateActivity,
    required this.onEditActivity,
    required this.onDeleteActivity,
    required this.onRestoreDefaults,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.directions_run_rounded,
                    color: Color(0xFF10B981),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'MIS ACTIVIDADES (${activities.length})',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.1,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
              if (activities.isEmpty)
                TextButton(
                  onPressed: onRestoreDefaults,
                  child: const Text('Restaurar base'),
                ),
            ],
          ),
        ),
        Expanded(
          child: activities.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.fitness_center_rounded,
                        size: 56,
                        color: Colors.white24,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'No tenés actividades cargadas.',
                        style: TextStyle(color: Colors.white60),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: onCreateActivity,
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Crear actividad'),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                  itemCount: activities.length,
                  itemBuilder: (context, index) {
                    final item = activities[index];
                    return _ActivityCard(
                      item: item,
                      onTap: () => _openDetailSheet(context, item),
                      onPreviewSound: () => _previewActivitySound(item),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _previewActivitySound(ActivityItem item) {
    if (item.customAudios.isNotEmpty) {
      SoundService.instance.playAudioSlot(item.customAudios.first);
    } else {
      SoundService.instance.playActivityPattern(item.baseType);
    }
  }

  void _openDetailSheet(BuildContext context, ActivityItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          expand: false,
          builder: (_, scrollController) {
            return ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: item.color.withValues(alpha: 0.2),
                      foregroundColor: item.color,
                      child: Icon(item.icon, size: 30),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  item.shortName,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: item.intensity.color
                                      .withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  item.intensity.label,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: item.intensity.color,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.fullName,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.white70,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              _SmallInfoBadge(
                                icon: item.measurementType.icon,
                                label: item.measurementType.label,
                                color: const Color(0xFF38BDF8),
                              ),
                              if (item.usesWeight)
                                const _SmallInfoBadge(
                                  icon: Icons.fitness_center_rounded,
                                  label: 'Con peso (kg)',
                                  color: Color(0xFFF59E0B),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _DetailSection(
                  icon: Icons.menu_book_rounded,
                  iconColor: const Color(0xFF38BDF8),
                  title: 'CÓMO SE REALIZA',
                  body: item.description.trim().isEmpty
                      ? 'Sin descripción cargada todavía.'
                      : item.description,
                ),
                const SizedBox(height: 14),
                _DetailSection(
                  icon: Icons.favorite_rounded,
                  iconColor: const Color(0xFF10B981),
                  title: 'BENEFICIOS Y MÚSCULOS',
                  body: item.benefits.trim().isEmpty
                      ? 'Sin beneficios especificados todavía.'
                      : item.benefits,
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.headphones_rounded,
                            size: 18,
                            color: Color(0xFFF59E0B),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'AUDIOS ASIGNADOS (${item.customAudios.length}/3)',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.8,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (item.customAudios.isEmpty)
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Usa sonido genérico (${item.baseType.beepDescription} + voz).',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.white60,
                                ),
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => SoundService.instance
                                  .playActivityPattern(item.baseType),
                              icon: const Icon(Icons.volume_up_rounded, size: 16),
                              label: const Text('Probar'),
                            ),
                          ],
                        )
                      else
                        ...item.customAudios.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final slot = entry.value;
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 16,
                              backgroundColor: item.color.withValues(alpha: 0.18),
                              foregroundColor: item.color,
                              child: Icon(
                                slot.kind == AudioSlotKind.file
                                    ? Icons.mic_rounded
                                    : Icons.record_voice_over_rounded,
                                size: 16,
                              ),
                            ),
                            title: Text(
                              'Audio ${idx + 1}: ${slot.label}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              slot.kind == AudioSlotKind.file
                                  ? 'Audio grabado'
                                  : '"${slot.value}"',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.white54,
                              ),
                            ),
                            trailing: IconButton(
                              tooltip: 'Reproducir audio',
                              onPressed: () =>
                                  SoundService.instance.playAudioSlot(slot),
                              icon: const Icon(
                                Icons.play_circle_fill_rounded,
                                color: Color(0xFF10B981),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: item.color,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          Navigator.of(sheetCtx).pop();
                          onEditActivity(item);
                        },
                        icon: const Icon(Icons.edit_rounded, size: 18),
                        label: const Text(
                          'Editar actividad',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    if (!item.isBuiltIn) ...[
                      const SizedBox(width: 10),
                      IconButton.filledTonal(
                        tooltip: 'Eliminar actividad',
                        style: IconButton.styleFrom(
                          padding: const EdgeInsets.all(14),
                          backgroundColor:
                              Colors.redAccent.withValues(alpha: 0.18),
                          foregroundColor: Colors.redAccent,
                        ),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: sheetCtx,
                            builder: (dCtx) => AlertDialog(
                              title: const Text('Eliminar actividad'),
                              content: Text(
                                '¿Seguro que querés eliminar "${item.shortName}"?',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(dCtx).pop(false),
                                  child: const Text('Cancelar'),
                                ),
                                FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: Colors.redAccent,
                                  ),
                                  onPressed: () => Navigator.of(dCtx).pop(true),
                                  child: const Text('Eliminar'),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true && sheetCtx.mounted) {
                            Navigator.of(sheetCtx).pop();
                            onDeleteActivity(item);
                          }
                        },
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                    ],
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _ActivityCard extends StatelessWidget {
  final ActivityItem item;
  final VoidCallback onTap;
  final VoidCallback onPreviewSound;

  const _ActivityCard({
    required this.item,
    required this.onTap,
    required this.onPreviewSound,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      color: const Color(0xFF1E293B),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: item.color.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor: item.color.withValues(alpha: 0.2),
                foregroundColor: item.color,
                child: Icon(item.icon, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.shortName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: item.intensity.color.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            item.intensity.label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: item.intensity.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.fullName,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.white70,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _SmallInfoBadge(
                          icon: item.measurementType.icon,
                          label: item.measurementType == MeasurementType.reps
                              ? 'Por reps'
                              : 'Por tiempo',
                          color: Colors.white70,
                        ),
                        if (item.usesWeight)
                          const _SmallInfoBadge(
                            icon: Icons.fitness_center_rounded,
                            label: 'Con peso',
                            color: Color(0xFFF59E0B),
                          ),
                        if (item.customAudios.isNotEmpty)
                          _SmallInfoBadge(
                            icon: Icons.mic_rounded,
                            label: '${item.customAudios.length}/3 audios',
                            color: const Color(0xFF38BDF8),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Probar sonido',
                style: IconButton.styleFrom(
                  backgroundColor: item.color.withValues(alpha: 0.15),
                  foregroundColor: item.color,
                ),
                onPressed: onPreviewSound,
                icon: const Icon(Icons.volume_up_rounded, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SmallInfoBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _SmallInfoBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String body;

  const _DetailSection({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: iconColor),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: const TextStyle(
              fontSize: 14,
              height: 1.45,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
