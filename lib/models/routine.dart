import 'dart:convert';
import 'package:flutter/material.dart';
import 'activity_item.dart';

enum ActivityType {
  walk,
  jog,
  run,
  warmup,
  rest;

  String get defaultName {
    switch (this) {
      case ActivityType.walk:
        return 'Caminata';
      case ActivityType.jog:
        return 'Trote';
      case ActivityType.run:
        return 'Corriendo';
      case ActivityType.warmup:
        return 'Calentamiento';
      case ActivityType.rest:
        return 'Descanso';
    }
  }

  String get beepDescription {
    switch (this) {
      case ActivityType.walk:
        return '1 pitido suave (520 Hz)';
      case ActivityType.jog:
        return '2 pitidos medios (660 Hz)';
      case ActivityType.run:
        return '3 pitidos rápidos agudos (880 Hz)';
      case ActivityType.warmup:
        return '1 pitido ascendente';
      case ActivityType.rest:
        return '1 pitido largo grave (440 Hz)';
    }
  }

  Color get color {
    switch (this) {
      case ActivityType.walk:
        return const Color(0xFF10B981); // Emerald green
      case ActivityType.jog:
        return const Color(0xFFF59E0B); // Amber
      case ActivityType.run:
        return const Color(0xFFEF4444); // Red / High intensity
      case ActivityType.warmup:
        return const Color(0xFF3B82F6); // Blue
      case ActivityType.rest:
        return const Color(0xFF8B5CF6); // Purple
    }
  }

  IconData get icon {
    switch (this) {
      case ActivityType.walk:
        return Icons.directions_walk_rounded;
      case ActivityType.jog:
        return Icons.directions_run_rounded;
      case ActivityType.run:
        return Icons.bolt_rounded;
      case ActivityType.warmup:
        return Icons.wb_sunny_rounded;
      case ActivityType.rest:
        return Icons.self_improvement_rounded;
    }
  }
}

enum SoundMode {
  voiceAndBeeps,
  voiceOnly,
  beepsOnly;

  String get label {
    switch (this) {
      case SoundMode.voiceAndBeeps:
        return 'Voz + Pitidos';
      case SoundMode.voiceOnly:
        return 'Solo Voz';
      case SoundMode.beepsOnly:
        return 'Solo Pitidos';
    }
  }

  String get subtitle {
    switch (this) {
      case SoundMode.voiceAndBeeps:
        return 'Habla la actividad y hace pitidos en 3-2-1 y cambios';
      case SoundMode.voiceOnly:
        return 'Anuncia con voz qué actividad toca y cuál sigue';
      case SoundMode.beepsOnly:
        return 'Usa código de pitidos (1=Caminar, 2=Trote, 3=Correr)';
    }
  }

  IconData get icon {
    switch (this) {
      case SoundMode.voiceAndBeeps:
        return Icons.surround_sound_rounded;
      case SoundMode.voiceOnly:
        return Icons.record_voice_over_rounded;
      case SoundMode.beepsOnly:
        return Icons.notifications_active_rounded;
    }
  }
}

class RoutineStep {
  final String id;
  final ActivityType type;
  final String customName;
  final int durationSeconds;
  final String? activityId;
  final String? customIconKey;
  final int? customColorValue;
  final MeasurementType measurementType;
  final int? reps;
  final double? weightKg;

  const RoutineStep({
    required this.id,
    required this.type,
    required this.customName,
    required this.durationSeconds,
    this.activityId,
    this.customIconKey,
    this.customColorValue,
    this.measurementType = MeasurementType.time,
    this.reps,
    this.weightKg,
  });

  String get displayName =>
      customName.trim().isEmpty ? type.defaultName : customName.trim();

  IconData get effectiveIcon =>
      customIconKey != null ? ActivityIcons.fromKey(customIconKey!) : type.icon;

  Color get effectiveColor =>
      customColorValue != null ? Color(customColorValue!) : type.color;

  bool get isRepsBased => measurementType == MeasurementType.reps;

  String get formattedWeight {
    final w = weightKg;
    if (w == null || w <= 0) return '';
    final formatted = w == w.roundToDouble()
        ? w.toInt().toString()
        : w.toStringAsFixed(1);
    return '$formatted kg';
  }

  String get formattedTarget {
    final base = isRepsBased ? '${reps ?? 10} reps' : formattedDuration;
    final w = formattedWeight;
    return w.isNotEmpty ? '$base • $w' : base;
  }

  String get spokenTarget {
    final base = isRepsBased
        ? '${reps ?? 10} repeticiones'
        : 'durante $spokenDuration';
    final w = weightKg;
    if (w != null && w > 0) {
      final wStr = w == w.roundToDouble()
          ? w.toInt().toString()
          : w.toStringAsFixed(1);
      return '$base con $wStr kilos';
    }
    return base;
  }

  String get formattedDuration {
    final mins = durationSeconds ~/ 60;
    final secs = durationSeconds % 60;
    if (mins > 0 && secs > 0) {
      return '${mins}m ${secs}s';
    } else if (mins > 0) {
      return '$mins min';
    } else {
      return '$secs seg';
    }
  }

  String get spokenDuration {
    final mins = durationSeconds ~/ 60;
    final secs = durationSeconds % 60;
    final parts = <String>[];
    if (mins > 0) {
      parts.add('$mins ${mins == 1 ? "minuto" : "minutos"}');
    }
    if (secs > 0) {
      parts.add('$secs ${secs == 1 ? "segundo" : "segundos"}');
    }
    return parts.join(' y ');
  }

  RoutineStep copyWith({
    String? id,
    ActivityType? type,
    String? customName,
    int? durationSeconds,
    String? activityId,
    String? customIconKey,
    int? customColorValue,
    MeasurementType? measurementType,
    int? reps,
    double? weightKg,
  }) {
    return RoutineStep(
      id: id ?? this.id,
      type: type ?? this.type,
      customName: customName ?? this.customName,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      activityId: activityId ?? this.activityId,
      customIconKey: customIconKey ?? this.customIconKey,
      customColorValue: customColorValue ?? this.customColorValue,
      measurementType: measurementType ?? this.measurementType,
      reps: reps ?? this.reps,
      weightKg: weightKg ?? this.weightKg,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'customName': customName,
        'durationSeconds': durationSeconds,
        if (activityId != null) 'activityId': activityId,
        if (customIconKey != null) 'customIconKey': customIconKey,
        if (customColorValue != null) 'customColorValue': customColorValue,
        'measurementType': measurementType.name,
        if (reps != null) 'reps': reps,
        if (weightKg != null) 'weightKg': weightKg,
      };

  factory RoutineStep.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String? ?? 'walk';
    final activityType = ActivityType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => ActivityType.walk,
    );
    final measureName = json['measurementType'] as String? ?? 'time';
    final measurementType = MeasurementType.values.firstWhere(
      (m) => m.name == measureName,
      orElse: () => MeasurementType.time,
    );
    return RoutineStep(
      id: json['id'] as String? ?? DateTime.now().microsecondsSinceEpoch.toString(),
      type: activityType,
      customName: json['customName'] as String? ?? activityType.defaultName,
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 60,
      activityId: json['activityId'] as String?,
      customIconKey: json['customIconKey'] as String?,
      customColorValue: (json['customColorValue'] as num?)?.toInt(),
      measurementType: measurementType,
      reps: (json['reps'] as num?)?.toInt(),
      weightKg: (json['weightKg'] as num?)?.toDouble(),
    );
  }
}

class Routine {
  final String id;
  final String name;
  final int rounds;
  final List<RoutineStep> steps;

  const Routine({
    required this.id,
    required this.name,
    this.rounds = 1,
    required this.steps,
  });

  int get singleRoundSeconds =>
      steps.fold(0, (sum, item) => sum + item.durationSeconds);

  int get totalDurationSeconds => singleRoundSeconds * rounds;

  int get totalStepsCount => steps.length * rounds;

  String get formattedTotalDuration {
    final total = totalDurationSeconds;
    final mins = total ~/ 60;
    final secs = total % 60;
    if (mins > 0 && secs > 0) {
      return '$mins min $secs s';
    } else if (mins > 0) {
      return '$mins min';
    } else {
      return '$secs seg';
    }
  }

  Routine copyWith({
    String? id,
    String? name,
    int? rounds,
    List<RoutineStep>? steps,
  }) {
    return Routine(
      id: id ?? this.id,
      name: name ?? this.name,
      rounds: rounds ?? this.rounds,
      steps: steps ?? this.steps,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'rounds': rounds,
        'steps': steps.map((s) => s.toJson()).toList(),
      };

  factory Routine.fromJson(Map<String, dynamic> json) {
    final stepsList = (json['steps'] as List<dynamic>? ?? [])
        .map((e) => RoutineStep.fromJson(e as Map<String, dynamic>))
        .toList();
    return Routine(
      id: json['id'] as String? ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: json['name'] as String? ?? 'Mi Rutina',
      rounds: (json['rounds'] as num?)?.toInt() ?? 1,
      steps: stepsList,
    );
  }

  static String encodeList(List<Routine> routines) =>
      jsonEncode(routines.map((r) => r.toJson()).toList());

  static List<Routine> decodeList(String source) {
    final list = jsonDecode(source) as List<dynamic>;
    return list
        .map((item) => Routine.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
