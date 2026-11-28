import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:record/record.dart';
import '../models/activity_item.dart';
import '../services/audio_file_helper.dart';
import '../services/sound_service.dart';

class ActivityEditorScreen extends StatefulWidget {
  final ActivityItem? initialActivity;

  const ActivityEditorScreen({super.key, this.initialActivity});

  @override
  State<ActivityEditorScreen> createState() => _ActivityEditorScreenState();
}

class _ActivityEditorScreenState extends State<ActivityEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _shortNameController;
  late TextEditingController _fullNameController;
  late TextEditingController _descriptionController;
  late TextEditingController _benefitsController;

  late String _selectedIconKey;
  late int _selectedColorValue;
  late MeasurementType _measurementType;
  late bool _usesWeight;
  late ActivityIntensity _selectedIntensity;
  late List<ActivityAudioSlot> _customAudios;

  @override
  void initState() {
    super.initState();
    final a = widget.initialActivity;
    _shortNameController = TextEditingController(text: a?.shortName ?? '');
    _fullNameController = TextEditingController(text: a?.fullName ?? '');
    _descriptionController = TextEditingController(text: a?.description ?? '');
    _benefitsController = TextEditingController(text: a?.benefits ?? '');

    _selectedIconKey = a?.iconKey ?? 'weights';
    _selectedColorValue = a?.colorValue ?? ActivityColors.palette.first;
    _measurementType = a?.measurementType ?? MeasurementType.time;
    _usesWeight = a?.usesWeight ?? false;
    _selectedIntensity = a?.intensity ?? ActivityIntensity.moderate;
    _customAudios =
        a != null ? List<ActivityAudioSlot>.from(a.customAudios) : [];
  }

  @override
  void dispose() {
    _shortNameController.dispose();
    _fullNameController.dispose();
    _descriptionController.dispose();
    _benefitsController.dispose();
    super.dispose();
  }

  Future<void> _openRecordAudioDialog() async {
    if (_customAudios.length >= 3) return;
    final slot = await showDialog<ActivityAudioSlot>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _RecordAudioDialog(
        defaultLabel: 'Grabación ${_customAudios.length + 1}',
        accentColor: Color(_selectedColorValue),
      ),
    );
    if (slot != null && mounted) {
      setState(() {
        _customAudios.add(slot);
      });
    }
  }

  Future<void> _addVoicePhraseDialog() async {
    if (_customAudios.length >= 3) return;
    final phraseController = TextEditingController();

    final phrase = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Frase de voz personalizada'),
        content: TextField(
          controller: phraseController,
          autofocus: true,
          maxLines: 2,
          decoration: const InputDecoration(
            hintText: 'Ej: ¡Espalda recta y bajá profundo!',
            labelText: 'Texto que dirá la voz al iniciar',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(ctx).pop(phraseController.text.trim()),
            child: const Text('Agregar'),
          ),
        ],
      ),
    );

    phraseController.dispose();

    if (phrase != null && phrase.isNotEmpty) {
      setState(() {
        _customAudios.add(
          ActivityAudioSlot(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            kind: AudioSlotKind.ttsPhrase,
            label:
                phrase.length > 28 ? '${phrase.substring(0, 28)}...' : phrase,
            value: phrase,
          ),
        );
      });
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final shortName = _shortNameController.text.trim();
    final fullName = _fullNameController.text.trim();

    final item = ActivityItem(
      id: widget.initialActivity?.id ??
          'act_${DateTime.now().microsecondsSinceEpoch}',
      shortName: shortName,
      fullName: fullName.isEmpty ? shortName : fullName,
      description: _descriptionController.text.trim(),
      benefits: _benefitsController.text.trim(),
      iconKey: _selectedIconKey,
      colorValue: _selectedColorValue,
      baseType: _selectedIntensity.fallbackBaseType,
      measurementType: _measurementType,
      usesWeight: _usesWeight,
      intensity: _selectedIntensity,
      isBuiltIn: widget.initialActivity?.isBuiltIn ?? false,
      customAudios: _customAudios.take(3).toList(),
    );

    Navigator.of(context).pop(item);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialActivity != null;
    final selectedColor = Color(_selectedColorValue);
    final selectedIcon = ActivityIcons.fromKey(_selectedIconKey);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Editar Actividad' : 'Nueva Actividad'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check_rounded, size: 20),
              label: const Text('Guardar'),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
          children: [
            // Live Preview Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selectedColor.withValues(alpha: 0.45),
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: selectedColor.withValues(alpha: 0.2),
                    foregroundColor: selectedColor,
                    child: Icon(selectedIcon, size: 30),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _shortNameController.text.trim().isEmpty
                              ? 'Vista previa (Nombre corto)'
                              : _shortNameController.text.trim(),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _fullNameController.text.trim().isEmpty
                              ? 'Nombre completo del ejercicio'
                              : _fullNameController.text.trim(),
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.white60,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Icon Picker
            const Text(
              'ÍCONO DE LA ACTIVIDAD',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: Colors.white60,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 76,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: ActivityIcons.icons.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final entry = ActivityIcons.icons.entries.elementAt(index);
                  final isSelected = entry.key == _selectedIconKey;
                  final label = ActivityIcons.labels[entry.key] ?? entry.key;

                  return GestureDetector(
                    onTap: () => setState(() => _selectedIconKey = entry.key),
                    child: Container(
                      width: 68,
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? selectedColor.withValues(alpha: 0.22)
                            : const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected ? selectedColor : Colors.white10,
                          width: isSelected ? 1.8 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            entry.value,
                            color: isSelected ? selectedColor : Colors.white70,
                            size: 24,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 10,
                              color:
                                  isSelected ? selectedColor : Colors.white54,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 16),

            // Color Picker
            const Text(
              'COLOR',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: Colors.white60,
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ActivityColors.palette.map((colorInt) {
                  final isSelected = colorInt == _selectedColorValue;
                  final c = Color(colorInt);
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: GestureDetector(
                      onTap: () =>
                          setState(() => _selectedColorValue = colorInt),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color:
                                isSelected ? Colors.white : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: isSelected
                            ? const Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: Colors.black,
                              )
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 20),

            // Form Fields
            TextFormField(
              controller: _shortNameController,
              maxLength: 20,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Nombre corto (máx. 20 caracteres)',
                hintText: 'Ej: Sentadilla 2',
                prefixIcon: Icon(selectedIcon, color: selectedColor),
                filled: true,
                fillColor: const Color(0xFF1E293B),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              validator: (val) {
                final text = val?.trim() ?? '';
                if (text.isEmpty) {
                  return 'Ingresá un nombre corto';
                }
                if (text.length > 20) {
                  return 'Máximo 20 caracteres';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _fullNameController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Nombre completo',
                hintText: 'Ej: Sentadilla profunda con peso',
                prefixIcon: const Icon(Icons.title_rounded),
                filled: true,
                fillColor: const Color(0xFF1E293B),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Ingresá el nombre completo del ejercicio';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _descriptionController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Descripción (cómo se realiza)',
                hintText:
                    'Explicá la técnica paso a paso: postura, respiración, recorrido...',
                alignLabelWithHint: true,
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(bottom: 42),
                  child: Icon(Icons.menu_book_rounded),
                ),
                filled: true,
                fillColor: const Color(0xFF1E293B),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _benefitsController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Beneficios y músculos que trabaja',
                hintText:
                    'Ej: Fortalece cuádriceps, glúteos, isquios y zona media (core)...',
                alignLabelWithHint: true,
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(bottom: 42),
                  child: Icon(Icons.favorite_rounded),
                ),
                filled: true,
                fillColor: const Color(0xFF1E293B),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Tipo de Medida + ¿Lleva peso?
            const Text(
              'TIPO DE MEDIDA',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: Colors.white60,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<MeasurementType>(
                segments: MeasurementType.values.map((m) {
                  return ButtonSegment<MeasurementType>(
                    value: m,
                    icon: Icon(m.icon, size: 18),
                    label: Text(m.label),
                  );
                }).toList(),
                selected: {_measurementType},
                onSelectionChanged: (sel) {
                  setState(() => _measurementType = sel.first);
                },
              ),
            ),
            const SizedBox(height: 10),
            Card(
              color: const Color(0xFF1E293B),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Colors.white10),
              ),
              child: SwitchListTile(
                secondary: Icon(
                  Icons.fitness_center_rounded,
                  color: _usesWeight ? const Color(0xFFF59E0B) : Colors.white54,
                ),
                title: const Text(
                  '¿Lleva peso?',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                subtitle: const Text(
                  'Permite cargar los kilos (kg) al armar la rutina (ej. mancuernas, barra)',
                  style: TextStyle(fontSize: 12, color: Colors.white60),
                ),
                value: _usesWeight,
                onChanged: (val) => setState(() => _usesWeight = val),
              ),
            ),

            const SizedBox(height: 18),

            // 5-level Intensity selector
            const Text(
              'INTENSIDAD',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: Colors.white60,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ActivityIntensity.values.map((level) {
                final selected = level == _selectedIntensity;
                return ChoiceChip(
                  avatar: CircleAvatar(
                    radius: 6,
                    backgroundColor: selected ? Colors.white : level.color,
                  ),
                  label: Text(level.label),
                  selected: selected,
                  selectedColor: level.color,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : Colors.white70,
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  ),
                  onSelected: (_) => setState(() => _selectedIntensity = level),
                );
              }).toList(),
            ),

            const SizedBox(height: 22),

            // Custom Audios Section (up to 3)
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
                    children: [
                      const Icon(
                        Icons.headphones_rounded,
                        color: Color(0xFF38BDF8),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'AUDIOS DE LA ACTIVIDAD (${_customAudios.length}/3)',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Grabá un audio con tu micrófono o escribí una frase de voz para que suene al iniciar esta actividad en lugar del sonido genérico.',
                    style: TextStyle(fontSize: 12, color: Colors.white60),
                  ),
                  const SizedBox(height: 12),
                  if (_customAudios.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'Ningún audio personalizado cargado (usará sonido genérico).',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white54,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    )
                  else
                    ..._customAudios.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final slot = entry.value;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          dense: true,
                          leading: Icon(
                            slot.kind == AudioSlotKind.file
                                ? Icons.mic_rounded
                                : Icons.record_voice_over_rounded,
                            color: selectedColor,
                          ),
                          title: Text(
                            '${idx + 1}. ${slot.label}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          subtitle: Text(
                            slot.kind == AudioSlotKind.file
                                ? 'Audio grabado'
                                : 'Frase de voz',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white54,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Probar',
                                onPressed: () =>
                                    SoundService.instance.playAudioSlot(slot),
                                icon: const Icon(
                                  Icons.play_arrow_rounded,
                                  color: Color(0xFF10B981),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Quitar',
                                onPressed: () {
                                  setState(() => _customAudios.removeAt(idx));
                                },
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: Colors.redAccent,
                                  size: 20,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  if (_customAudios.length < 3) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _openRecordAudioDialog,
                            icon: const Icon(Icons.mic_rounded, size: 18),
                            label: const Text(
                              'Grabar audio',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _addVoicePhraseDialog,
                            icon: const Icon(
                              Icons.record_voice_over_rounded,
                              size: 18,
                            ),
                            label: const Text(
                              'Agregar frase voz',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecordAudioDialog extends StatefulWidget {
  final String defaultLabel;
  final Color accentColor;

  const _RecordAudioDialog({
    required this.defaultLabel,
    required this.accentColor,
  });

  @override
  State<_RecordAudioDialog> createState() => _RecordAudioDialogState();
}

class _RecordAudioDialogState extends State<_RecordAudioDialog> {
  final AudioRecorder _recorder = AudioRecorder();
  late TextEditingController _labelController;
  bool _isRecording = false;
  int _elapsedSeconds = 0;
  String? _errorMessage;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _labelController = TextEditingController(text: widget.defaultLabel);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _labelController.dispose();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      await _stopAndReturn();
    } else {
      await _startRecording();
    }
  }

  Future<void> _startRecording() async {
    setState(() => _errorMessage = null);
    try {
      final hasPerm = await _recorder.hasPermission();
      if (!hasPerm) {
        setState(() {
          _errorMessage =
              'Se necesita permiso de micrófono para grabar el audio.';
        });
        return;
      }

      final path = kIsWeb ? '' : await buildRecordingFilePath();
      await _recorder.start(
        RecordConfig(
          encoder: kIsWeb ? AudioEncoder.opus : AudioEncoder.aacLc,
        ),
        path: path,
      );

      setState(() {
        _isRecording = true;
        _elapsedSeconds = 0;
      });

      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted || !_isRecording) {
          t.cancel();
          return;
        }
        setState(() => _elapsedSeconds++);
        if (_elapsedSeconds >= 15) {
          _stopAndReturn();
        }
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'No se pudo iniciar la grabación: $e';
      });
    }
  }

  Future<void> _stopAndReturn() async {
    _timer?.cancel();
    try {
      final outputPath = await _recorder.stop();
      if (!mounted) return;
      setState(() => _isRecording = false);
      if (outputPath != null && outputPath.isNotEmpty) {
        final label = _labelController.text.trim().isEmpty
            ? widget.defaultLabel
            : _labelController.text.trim();
        Navigator.of(context).pop(
          ActivityAudioSlot(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            kind: AudioSlotKind.file,
            label: label,
            value: outputPath,
          ),
        );
      } else {
        setState(() {
          _errorMessage = 'No se generó ningún archivo de grabación.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isRecording = false;
          _errorMessage = 'Error al detener la grabación: $e';
        });
      }
    }
  }

  Future<void> _cancel() async {
    _timer?.cancel();
    if (_isRecording) {
      try {
        await _recorder.stop();
      } catch (_) {}
    }
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final secsStr = _elapsedSeconds.toString().padLeft(2, '0');
    return AlertDialog(
      title: const Text('Grabar audio personalizado'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _labelController,
            enabled: !_isRecording,
            decoration: const InputDecoration(
              labelText: 'Nombre del audio',
              hintText: 'Ej: Aviso sentadilla',
            ),
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: _toggleRecording,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: _isRecording
                    ? Colors.redAccent
                    : widget.accentColor.withValues(alpha: 0.2),
                shape: BoxShape.circle,
                border: Border.all(
                  color: _isRecording ? Colors.red : widget.accentColor,
                  width: 3,
                ),
              ),
              child: Icon(
                _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                size: 40,
                color: _isRecording ? Colors.white : widget.accentColor,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _isRecording
                ? 'Grabando... 00:$secsStr / 00:15'
                : 'Tocá el micrófono para empezar (máx. 15s)',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: _isRecording ? Colors.redAccent : Colors.white70,
              fontSize: 13,
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 10),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.redAccent, fontSize: 12),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _cancel,
          child: const Text('Cancelar'),
        ),
        if (_isRecording)
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: _stopAndReturn,
            icon: const Icon(Icons.check_rounded, size: 18),
            label: const Text('Detener y guardar'),
          ),
      ],
    );
  }
}
