import 'package:flutter/material.dart';
import '../models/activity_item.dart';
import '../models/routine.dart';
import '../services/sound_service.dart';

class RoutineEditorScreen extends StatefulWidget {
  final Routine? initialRoutine;
  final List<ActivityItem> activities;

  const RoutineEditorScreen({
    super.key,
    this.initialRoutine,
    this.activities = const [],
  });

  @override
  State<RoutineEditorScreen> createState() => _RoutineEditorScreenState();
}

class _RoutineEditorScreenState extends State<RoutineEditorScreen> {
  late TextEditingController _nameController;
  late int _rounds;
  late List<RoutineStep> _steps;

  @override
  void initState() {
    super.initState();
    final r = widget.initialRoutine;
    _nameController = TextEditingController(text: r?.name ?? '');
    _rounds = r?.rounds ?? 1;
    _steps = r != null
        ? List<RoutineStep>.from(r.steps)
        : [
            RoutineStep(
              id: '${DateTime.now().microsecondsSinceEpoch}_1',
              type: ActivityType.walk,
              customName: 'Caminata',
              durationSeconds: 5 * 60,
            ),
            RoutineStep(
              id: '${DateTime.now().microsecondsSinceEpoch}_2',
              type: ActivityType.run,
              customName: 'Corriendo',
              durationSeconds: 2 * 60,
            ),
            RoutineStep(
              id: '${DateTime.now().microsecondsSinceEpoch}_3',
              type: ActivityType.jog,
              customName: 'Trote',
              durationSeconds: 5 * 60,
            ),
            RoutineStep(
              id: '${DateTime.now().microsecondsSinceEpoch}_4',
              type: ActivityType.walk,
              customName: 'Caminata',
              durationSeconds: 3 * 60,
            ),
          ];
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  int get _totalSeconds =>
      _steps.fold<int>(0, (sum, s) => sum + s.durationSeconds) * _rounds;

  String get _formattedTotal {
    final mins = _totalSeconds ~/ 60;
    final secs = _totalSeconds % 60;
    if (mins > 0 && secs > 0) return '${mins}m ${secs}s';
    if (mins > 0) return '$mins min';
    return '$secs seg';
  }

  List<ActivityItem> get _effectiveActivities => widget.activities.isEmpty
      ? ActivityItem.defaultActivities
      : widget.activities;

  Future<void> _openStepModal({RoutineStep? existing, int? index}) async {
    final result = await showModalBottomSheet<RoutineStep>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _StepEditorSheet(
        initialStep: existing,
        activities: _effectiveActivities,
      ),
    );

    if (result != null) {
      setState(() {
        if (index != null) {
          _steps[index] = result;
        } else {
          _steps.add(result);
        }
      });
    }
  }

  void _quickAddStep(ActivityType type, int minutes) {
    setState(() {
      _steps.add(
        RoutineStep(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          type: type,
          customName: type.defaultName,
          durationSeconds: minutes * 60,
        ),
      );
    });
  }

  void _saveRoutine() {
    if (_steps.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Agregá al menos un bloque de actividad a la rutina.'),
        ),
      );
      return;
    }

    final name = _nameController.text.trim().isEmpty
        ? 'Rutina de Entrenamiento'
        : _nameController.text.trim();

    final routine = Routine(
      id: widget.initialRoutine?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      rounds: _rounds,
      steps: _steps,
    );

    Navigator.of(context).pop(routine);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialRoutine != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Editar Rutina' : 'Nueva Rutina'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: _saveRoutine,
              icon: const Icon(Icons.check_rounded, size: 20),
              label: const Text('Guardar'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Top configuration card (Name + Rounds + Summary)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _nameController,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Nombre de la rutina',
                    hintText: 'Ej: 5m Caminata + 2m Correr + 5m Trote',
                    prefixIcon: const Icon(Icons.fitness_center_rounded),
                    filled: true,
                    fillColor: const Color(0xFF0F172A),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Icon(
                      Icons.repeat_rounded,
                      color: Color(0xFF38BDF8),
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Vueltas / Series del circuito',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            'Repite todos los bloques en orden',
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: _rounds > 1
                          ? () => setState(() => _rounds--)
                          : null,
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        '${_rounds}x',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: _rounds < 30
                          ? () => setState(() => _rounds++)
                          : null,
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
                const Divider(height: 24, color: Colors.white10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_steps.length} bloques × $_rounds ${_rounds == 1 ? "vuelta" : "vueltas"}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF38BDF8).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Total: $_formattedTotal',
                        style: const TextStyle(
                          color: Color(0xFF38BDF8),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Quick-Add Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text(
                    'Carga rápida:',
                    style: TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                  const SizedBox(width: 8),
                  _QuickAddChip(
                    type: ActivityType.walk,
                    label: '+ Caminata 5m',
                    onTap: () => _quickAddStep(ActivityType.walk, 5),
                  ),
                  const SizedBox(width: 6),
                  _QuickAddChip(
                    type: ActivityType.run,
                    label: '+ Correr 2m',
                    onTap: () => _quickAddStep(ActivityType.run, 2),
                  ),
                  const SizedBox(width: 6),
                  _QuickAddChip(
                    type: ActivityType.jog,
                    label: '+ Trote 5m',
                    onTap: () => _quickAddStep(ActivityType.jog, 5),
                  ),
                  const SizedBox(width: 6),
                  _QuickAddChip(
                    type: ActivityType.walk,
                    label: '+ Caminata 3m',
                    onTap: () => _quickAddStep(ActivityType.walk, 3),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 4),

          // Reorderable list of steps
          Expanded(
            child: _steps.isEmpty
                ? const Center(
                    child: Text(
                      'No hay actividades cargadas.\nTocá "Agregar Actividad" abajo.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54),
                    ),
                  )
                : ReorderableListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                    itemCount: _steps.length,
                    onReorderItem: (oldIndex, newIndex) {
                      setState(() {
                        final item = _steps.removeAt(oldIndex);
                        _steps.insert(newIndex, item);
                      });
                    },
                    itemBuilder: (context, index) {
                      final step = _steps[index];
                      return Card(
                        key: ValueKey(step.id),
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        color: const Color(0xFF1E293B),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: step.effectiveColor.withValues(alpha: 0.35),
                            width: 1.2,
                          ),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          leading: CircleAvatar(
                            backgroundColor:
                                step.effectiveColor.withValues(alpha: 0.2),
                            foregroundColor: step.effectiveColor,
                            child: Icon(step.effectiveIcon),
                          ),
                          title: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  '${index + 1}. ${step.displayName}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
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
                                  color: step.effectiveColor
                                      .withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  step.formattedTarget,
                                  style: TextStyle(
                                    color: step.effectiveColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'Código: ${step.type.beepDescription}',
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Editar bloque',
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  size: 20,
                                  color: Colors.white70,
                                ),
                                onPressed: () => _openStepModal(
                                  existing: step,
                                  index: index,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Eliminar bloque',
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                  color: Colors.redAccent,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _steps.removeAt(index);
                                  });
                                },
                              ),
                              const Icon(
                                Icons.drag_handle_rounded,
                                color: Colors.white38,
                              ),
                            ],
                          ),
                          onTap: () =>
                              _openStepModal(existing: step, index: index),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openStepModal(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Agregar Actividad'),
      ),
    );
  }
}

class _QuickAddChip extends StatelessWidget {
  final ActivityType type;
  final String label;
  final VoidCallback onTap;

  const _QuickAddChip({
    required this.type,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(type.icon, size: 16, color: type.color),
      label: Text(
        label,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      backgroundColor: type.color.withValues(alpha: 0.12),
      side: BorderSide(color: type.color.withValues(alpha: 0.35)),
      onPressed: onTap,
    );
  }
}

class _StepEditorSheet extends StatefulWidget {
  final RoutineStep? initialStep;
  final List<ActivityItem> activities;

  const _StepEditorSheet({
    this.initialStep,
    required this.activities,
  });

  @override
  State<_StepEditorSheet> createState() => _StepEditorSheetState();
}

class _StepEditorSheetState extends State<_StepEditorSheet> {
  ActivityItem? _selectedActivity;
  late ActivityType _selectedType;
  late MeasurementType _measurementType;
  late bool _usesWeight;
  late TextEditingController _customNameController;
  late int _minutes;
  late int _seconds;
  late int _reps;
  late double _weightKg;

  @override
  void initState() {
    super.initState();
    final step = widget.initialStep;
    _selectedType = step?.type ?? ActivityType.walk;

    if (step?.activityId != null) {
      final match = widget.activities.where((a) => a.id == step!.activityId);
      if (match.isNotEmpty) {
        _selectedActivity = match.first;
      }
    }
    _selectedActivity ??= widget.activities.firstWhere(
      (a) => a.isBuiltIn && a.baseType == _selectedType,
      orElse: () => widget.activities.first,
    );

    _measurementType =
        step?.measurementType ?? _selectedActivity?.measurementType ?? MeasurementType.time;
    _usesWeight = (step?.weightKg != null && step!.weightKg! > 0) ||
        (_selectedActivity?.usesWeight ?? false);
    _reps = step?.reps ?? 12;
    _weightKg = step?.weightKg ?? (_usesWeight ? 10.0 : 0.0);

    _customNameController = TextEditingController(
      text: step?.customName ?? _selectedActivity?.shortName ?? _selectedType.defaultName,
    );
    final totalSecs = step?.durationSeconds ?? 120;
    _minutes = totalSecs ~/ 60;
    _seconds = totalSecs % 60;
  }

  @override
  void dispose() {
    _customNameController.dispose();
    super.dispose();
  }

  void _selectActivity(ActivityItem item) {
    final oldDefault = _selectedActivity?.shortName ?? _selectedType.defaultName;
    setState(() {
      _selectedActivity = item;
      _selectedType = item.baseType;
      _measurementType = item.measurementType;
      _usesWeight = item.usesWeight;
      if (_usesWeight && _weightKg <= 0) {
        _weightKg = 10.0;
      } else if (!_usesWeight) {
        _weightKg = 0.0;
      }
      if (_customNameController.text.trim().isEmpty ||
          _customNameController.text.trim() == oldDefault) {
        _customNameController.text = item.shortName;
      }
    });
    if (item.customAudios.isNotEmpty) {
      SoundService.instance.playAudioSlot(item.customAudios.first);
    } else {
      SoundService.instance.playActivityPattern(item.baseType);
    }
  }

  void _save() {
    int totalSeconds = (_minutes * 60) + _seconds;
    if (_measurementType == MeasurementType.reps) {
      totalSeconds = (_reps * 3).clamp(10, 300);
    } else if (totalSeconds < 5) {
      totalSeconds = 5; // Minimum 5 seconds
    }
    final act = _selectedActivity;
    final fallbackName = act?.shortName ?? _selectedType.defaultName;
    final step = RoutineStep(
      id: widget.initialStep?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      type: _selectedType,
      customName: _customNameController.text.trim().isEmpty
          ? fallbackName
          : _customNameController.text.trim(),
      durationSeconds: totalSeconds,
      activityId: act?.id,
      customIconKey: act?.iconKey,
      customColorValue: act?.colorValue,
      measurementType: _measurementType,
      reps: _measurementType == MeasurementType.reps ? _reps : null,
      weightKg: (_usesWeight && _weightKg > 0) ? _weightKg : null,
    );
    Navigator.of(context).pop(step);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final activeColor = _selectedActivity?.color ?? _selectedType.color;
    final activeIcon = _selectedActivity?.icon ?? _selectedType.icon;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.initialStep == null
                      ? 'Nueva Actividad'
                      : 'Editar Actividad',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    final act = _selectedActivity;
                    if (act != null && act.customAudios.isNotEmpty) {
                      SoundService.instance.playAudioSlot(act.customAudios.first);
                    } else {
                      SoundService.instance.playActivityPattern(_selectedType);
                    }
                  },
                  icon: const Icon(Icons.volume_up_rounded, size: 18),
                  label: const Text('Probar audio'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Elegí la actividad:',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.activities.map((item) {
                final isSelected = _selectedActivity?.id == item.id;
                return ChoiceChip(
                  avatar: Icon(
                    item.icon,
                    size: 18,
                    color: isSelected ? Colors.white : item.color,
                  ),
                  label: Text(item.shortName),
                  selected: isSelected,
                  selectedColor: item.color,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : Colors.white70,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  onSelected: (_) => _selectActivity(item),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _customNameController,
              decoration: InputDecoration(
                labelText: 'Nombre que dirá la voz (opcional)',
                hintText: _selectedActivity?.shortName ?? _selectedType.defaultName,
                prefixIcon: Icon(activeIcon, color: activeColor),
                filled: true,
                fillColor: const Color(0xFF0F172A),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 18),
            if (_measurementType == MeasurementType.reps) ...[
              const Text(
                'Cantidad de repeticiones:',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 10),
              _DurationCounter(
                label: 'REPETICIONES',
                value: _reps,
                step: 1,
                onChanged: (v) => setState(() => _reps = v.clamp(1, 500)),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [8, 10, 12, 15, 20, 30].map((r) {
                  return _PresetTimeButton(
                    label: '$r reps',
                    onTap: () => setState(() => _reps = r),
                  );
                }).toList(),
              ),
            ] else ...[
              const Text(
                'Duración del bloque:',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _DurationCounter(
                      label: 'MINUTOS',
                      value: _minutes,
                      onChanged: (v) =>
                          setState(() => _minutes = v.clamp(0, 120)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DurationCounter(
                      label: 'SEGUNDOS',
                      value: _seconds,
                      step: 5,
                      onChanged: (v) =>
                          setState(() => _seconds = v.clamp(0, 55)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _PresetTimeButton(
                    label: '30 seg',
                    onTap: () => setState(() {
                      _minutes = 0;
                      _seconds = 30;
                    }),
                  ),
                  _PresetTimeButton(
                    label: '1 min',
                    onTap: () => setState(() {
                      _minutes = 1;
                      _seconds = 0;
                    }),
                  ),
                  _PresetTimeButton(
                    label: '2 min',
                    onTap: () => setState(() {
                      _minutes = 2;
                      _seconds = 0;
                    }),
                  ),
                  _PresetTimeButton(
                    label: '3 min',
                    onTap: () => setState(() {
                      _minutes = 3;
                      _seconds = 0;
                    }),
                  ),
                  _PresetTimeButton(
                    label: '5 min',
                    onTap: () => setState(() {
                      _minutes = 5;
                      _seconds = 0;
                    }),
                  ),
                  _PresetTimeButton(
                    label: '10 min',
                    onTap: () => setState(() {
                      _minutes = 10;
                      _seconds = 0;
                    }),
                  ),
                ],
              ),
            ],
            if (_usesWeight) ...[
              const SizedBox(height: 18),
              const Text(
                'Peso (kg):',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    const Text(
                      'KILOGRAMOS',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white54,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        IconButton.filledTonal(
                          onPressed: () => setState(() =>
                              _weightKg = (_weightKg - 2.5).clamp(0.0, 400.0)),
                          icon: const Icon(Icons.remove_rounded, size: 20),
                        ),
                        Text(
                          _weightKg == _weightKg.roundToDouble()
                              ? '${_weightKg.toInt()} kg'
                              : '${_weightKg.toStringAsFixed(1)} kg',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton.filledTonal(
                          onPressed: () => setState(() =>
                              _weightKg = (_weightKg + 2.5).clamp(0.0, 400.0)),
                          icon: const Icon(Icons.add_rounded, size: 20),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [5.0, 10.0, 15.0, 20.0, 30.0, 40.0].map((kg) {
                  return _PresetTimeButton(
                    label: '${kg.toInt()} kg',
                    onTap: () => setState(() => _weightKg = kg),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: activeColor,
                  foregroundColor: Colors.white,
                ),
                onPressed: _save,
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: const Text(
                  'Confirmar Actividad',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DurationCounter extends StatelessWidget {
  final String label;
  final int value;
  final int step;
  final ValueChanged<int> onChanged;

  const _DurationCounter({
    required this.label,
    required this.value,
    this.step = 1,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.white54,
              letterSpacing: 1.1,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton.filledTonal(
                onPressed: () => onChanged(value - step),
                icon: const Icon(Icons.remove_rounded, size: 20),
              ),
              Text(
                value.toString().padLeft(2, '0'),
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton.filledTonal(
                onPressed: () => onChanged(value + step),
                icon: const Icon(Icons.add_rounded, size: 20),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PresetTimeButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _PresetTimeButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onPressed: onTap,
      child: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }
}
