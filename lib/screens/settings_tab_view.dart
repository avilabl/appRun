import 'package:flutter/material.dart';
import '../models/routine.dart';
import '../models/user_profile.dart';
import '../services/sound_service.dart';

class SettingsTabView extends StatelessWidget {
  final UserProfile userProfile;
  final ValueChanged<UserProfile> onUserProfileChanged;
  final SoundMode currentSoundMode;
  final bool preAlertEnabled;
  final ValueChanged<SoundMode> onSoundModeChanged;
  final ValueChanged<bool> onPreAlertChanged;

  const SettingsTabView({
    super.key,
    required this.userProfile,
    required this.onUserProfileChanged,
    required this.currentSoundMode,
    required this.preAlertEnabled,
    required this.onSoundModeChanged,
    required this.onPreAlertChanged,
  });

  @override
  Widget build(BuildContext context) {
    final bmi = userProfile.bmi;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
      children: [
        // 1. MI PERFIL FÍSICO
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Row(
            children: [
              Icon(Icons.person_rounded, color: Color(0xFF10B981), size: 22),
              SizedBox(width: 8),
              Text(
                'MI PERFIL FÍSICO',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFF10B981).withValues(alpha: 0.3),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor:
                        const Color(0xFF10B981).withValues(alpha: 0.2),
                    foregroundColor: const Color(0xFF10B981),
                    child: Text(
                      userProfile.name.isNotEmpty
                          ? userProfile.name[0].toUpperCase()
                          : 'B',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userProfile.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Objetivo: ${userProfile.goal.label}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF38BDF8),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => _openEditProfileDialog(context),
                    icon: const Icon(Icons.edit_rounded, size: 16),
                    label: const Text('Editar'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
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
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _ProfileStat(
                      label: 'PESO',
                      value:
                          '${userProfile.weightKg == userProfile.weightKg.roundToDouble() ? userProfile.weightKg.toInt() : userProfile.weightKg.toStringAsFixed(1)} kg',
                    ),
                    _ProfileStat(
                      label: 'ALTURA',
                      value: '${userProfile.heightCm} cm',
                    ),
                    _ProfileStat(
                      label: 'EDAD',
                      value: '${userProfile.age} años',
                    ),
                    _ProfileStat(
                      label: 'IMC',
                      value: bmi.toStringAsFixed(1),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Tu peso corporal se usa para calcular las calorías reales en cada entrenamiento.',
                style: TextStyle(fontSize: 11, color: Colors.white54),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // 2. PREFERENCIAS DE ENTRENAMIENTO
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Row(
            children: [
              Icon(Icons.bolt_rounded, color: Color(0xFFF59E0B), size: 22),
              SizedBox(width: 8),
              Text(
                'PREFERENCIAS DE ENTRENAMIENTO',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),
        Card(
          margin: EdgeInsets.zero,
          color: const Color(0xFF1E293B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Colors.white10),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Velocidad de la voz',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      await SoundService.instance
                          .setSpeechRate(userProfile.ttsSpeechRate);
                      await SoundService.instance.speak(
                        'Hola ${userProfile.name}, así suena la guía de voz a esta velocidad.',
                      );
                    },
                    icon: const Icon(Icons.volume_up_rounded, size: 17),
                    label: const Text('Probar voz'),
                  ),
                ],
              ),
              Row(
                children: [
                  const Text(
                    'Lenta',
                    style: TextStyle(fontSize: 11, color: Colors.white54),
                  ),
                  Expanded(
                    child: Slider(
                      value: userProfile.ttsSpeechRate.clamp(0.3, 0.8),
                      min: 0.3,
                      max: 0.8,
                      divisions: 10,
                      label: userProfile.ttsSpeechRate.toStringAsFixed(2),
                      onChanged: (v) {
                        onUserProfileChanged(
                          userProfile.copyWith(ttsSpeechRate: v),
                        );
                      },
                    ),
                  ),
                  const Text(
                    'Rápida',
                    style: TextStyle(fontSize: 11, color: Colors.white54),
                  ),
                ],
              ),
              const Divider(height: 22, color: Colors.white10),
              const Text(
                'Descanso sugerido por defecto:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [30, 45, 60, 90, 120].map((secs) {
                  final selected = userProfile.defaultRestSeconds == secs;
                  return ChoiceChip(
                    label: Text('${secs}s'),
                    selected: selected,
                    selectedColor: const Color(0xFF38BDF8),
                    labelStyle: TextStyle(
                      color: selected ? Colors.black : Colors.white70,
                      fontWeight:
                          selected ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: (_) {
                      onUserProfileChanged(
                        userProfile.copyWith(defaultRestSeconds: secs),
                      );
                    },
                  );
                }).toList(),
              ),
              const Divider(height: 22, color: Colors.white10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(
                  Icons.vibration_rounded,
                  color: Color(0xFF8B5CF6),
                ),
                title: const Text(
                  'Vibrar en cambios de bloque',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                subtitle: const Text(
                  'Vibración háptica al pasar de una actividad a otra',
                  style: TextStyle(fontSize: 12, color: Colors.white60),
                ),
                value: userProfile.vibrationEnabled,
                onChanged: (val) {
                  onUserProfileChanged(
                    userProfile.copyWith(vibrationEnabled: val),
                  );
                },
              ),
            ],
          ),
        ),
        ),

        const SizedBox(height: 18),

        // 3. AUDIO Y AVISOS POR AURICULARES
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Row(
            children: [
              Icon(Icons.tune_rounded, color: Color(0xFF38BDF8), size: 22),
              SizedBox(width: 8),
              Text(
                'AUDIO Y AVISOS POR AURICULARES',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),

        ...SoundMode.values.map((mode) {
          final isSelected = mode == currentSoundMode;
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 6),
            color: isSelected
                ? const Color(0xFF38BDF8).withValues(alpha: 0.15)
                : const Color(0xFF1E293B),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color:
                    isSelected ? const Color(0xFF38BDF8) : Colors.white10,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              leading: CircleAvatar(
                backgroundColor: isSelected
                    ? const Color(0xFF38BDF8).withValues(alpha: 0.25)
                    : Colors.white10,
                foregroundColor:
                    isSelected ? const Color(0xFF38BDF8) : Colors.white60,
                child: Icon(mode.icon),
              ),
              title: Text(
                mode.label,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isSelected ? const Color(0xFF38BDF8) : Colors.white,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  mode.subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.white60,
                  ),
                ),
              ),
              trailing: isSelected
                  ? const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF38BDF8),
                    )
                  : const Icon(
                      Icons.radio_button_unchecked_rounded,
                      color: Colors.white30,
                    ),
              onTap: () {
                onSoundModeChanged(mode);
                SoundService.instance.announceStepStart(
                  const RoutineStep(
                    id: 'sample',
                    type: ActivityType.run,
                    customName: 'Corriendo',
                    durationSeconds: 120,
                  ),
                  mode,
                );
              },
            ),
          );
        }),

        const SizedBox(height: 12),

        Card(
          color: const Color(0xFF1E293B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Colors.white10),
          ),
          child: SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 4,
            ),
            secondary: const Icon(
              Icons.alarm_on_rounded,
              color: Color(0xFF10B981),
            ),
            title: const Text(
              'Pre-aviso faltando 10 segundos',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            subtitle: const Text(
              'Te anticipa por voz o pitido la próxima actividad antes de terminar el bloque actual',
              style: TextStyle(fontSize: 12, color: Colors.white60),
            ),
            value: preAlertEnabled,
            onChanged: onPreAlertChanged,
          ),
        ),

        const SizedBox(height: 20),

        Card(
          margin: EdgeInsets.zero,
          color: const Color(0xFF1E293B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Colors.white10),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.volume_up_rounded,
                    color: Color(0xFFF59E0B),
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'PROBAR CÓDIGOS DE PITIDOS',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      letterSpacing: 0.9,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Tocá cada botón para escuchar en tus auriculares cómo suena cada tipo de actividad:',
                style: TextStyle(fontSize: 12, color: Colors.white60),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActivityType.walk,
                  ActivityType.jog,
                  ActivityType.run,
                  ActivityType.rest,
                ].map((type) {
                  return OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: type.color,
                      side: BorderSide(
                        color: type.color.withValues(alpha: 0.5),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    onPressed: () =>
                        SoundService.instance.playActivityPattern(type),
                    icon: Icon(type.icon, size: 18),
                    label: Text(
                      '${type.defaultName} (${type == ActivityType.walk ? "1 beep" : type == ActivityType.jog ? "2 beeps" : type == ActivityType.run ? "3 beeps" : "1 largo"})',
                      style: const TextStyle(fontSize: 12),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        ),
      ],
    );
  }

  Future<void> _openEditProfileDialog(BuildContext context) async {
    final nameCtrl = TextEditingController(text: userProfile.name);
    final weightCtrl = TextEditingController(
      text: userProfile.weightKg.toStringAsFixed(1),
    );
    final heightCtrl = TextEditingController(
      text: userProfile.heightCm.toString(),
    );
    final ageCtrl = TextEditingController(text: userProfile.age.toString());
    var selectedGoal = userProfile.goal;

    final updated = await showDialog<UserProfile>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Editar Perfil Físico'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Tu nombre',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: weightCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Peso (kg)',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: heightCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Altura (cm)',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: ageCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Edad (años)',
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Objetivo:',
                      style: TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: FitnessGoal.values.map((g) {
                        return ChoiceChip(
                          label: Text(g.label, style: const TextStyle(fontSize: 12)),
                          selected: selectedGoal == g,
                          onSelected: (_) {
                            setDialogState(() => selectedGoal = g);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () {
                    final name = nameCtrl.text.trim().isEmpty
                        ? userProfile.name
                        : nameCtrl.text.trim();
                    final weight = double.tryParse(
                          weightCtrl.text.trim().replaceAll(',', '.'),
                        ) ??
                        userProfile.weightKg;
                    final height =
                        int.tryParse(heightCtrl.text.trim()) ?? userProfile.heightCm;
                    final age =
                        int.tryParse(ageCtrl.text.trim()) ?? userProfile.age;
                    Navigator.of(ctx).pop(
                      userProfile.copyWith(
                        name: name,
                        weightKg: weight.clamp(30.0, 250.0),
                        heightCm: height.clamp(100, 240),
                        age: age.clamp(10, 100),
                        goal: selectedGoal,
                      ),
                    );
                  },
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );

    nameCtrl.dispose();
    weightCtrl.dispose();
    heightCtrl.dispose();
    ageCtrl.dispose();

    if (updated != null) {
      onUserProfileChanged(updated);
    }
  }
}

class _ProfileStat extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: Colors.white54,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
