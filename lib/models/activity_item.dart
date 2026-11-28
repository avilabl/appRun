import 'dart:convert';
import 'package:flutter/material.dart';
import 'routine.dart';

class ActivityIcons {
  static const Map<String, IconData> icons = {
    'walk': Icons.directions_walk_rounded,
    'jog': Icons.directions_run_rounded,
    'run': Icons.bolt_rounded,
    'warmup': Icons.wb_sunny_rounded,
    'rest': Icons.self_improvement_rounded,
    'weights': Icons.fitness_center_rounded,
    'gymnastics': Icons.sports_gymnastics_rounded,
    'martial': Icons.sports_martial_arts_rounded,
    'bike': Icons.directions_bike_rounded,
    'accessibility': Icons.accessibility_new_rounded,
    'fire': Icons.local_fire_department_rounded,
    'heart': Icons.favorite_rounded,
    'timer': Icons.timer_rounded,
    'stairs': Icons.stairs_rounded,
    'pool': Icons.pool_rounded,
    'sports': Icons.sports_rounded,
  };

  static const Map<String, String> labels = {
    'walk': 'Caminata',
    'jog': 'Trote',
    'run': 'Velocidad',
    'warmup': 'Calentamiento',
    'rest': 'Descanso',
    'weights': 'Pesas / Gym',
    'gymnastics': 'Calistenia',
    'martial': 'Box / Artes',
    'bike': 'Bici',
    'accessibility': 'Cuerpo',
    'fire': 'Intenso',
    'heart': 'Cardio',
    'timer': 'Tiempo',
    'stairs': 'Escalera',
    'pool': 'Natación',
    'sports': 'Deporte',
  };

  static IconData fromKey(String key) =>
      icons[key] ?? Icons.fitness_center_rounded;
}

class ActivityColors {
  static const List<int> palette = [
    0xFF10B981, // Emerald
    0xFFF59E0B, // Amber
    0xFFEF4444, // Red
    0xFF3B82F6, // Blue
    0xFF8B5CF6, // Purple
    0xFF06B6D4, // Cyan
    0xFFEC4899, // Pink
    0xFFF97316, // Orange
    0xFF84CC16, // Lime
    0xFF14B8A6, // Teal
  ];
}

enum MeasurementType {
  time,
  reps;

  String get label {
    switch (this) {
      case MeasurementType.time:
        return 'Por tiempo';
      case MeasurementType.reps:
        return 'Por repeticiones';
    }
  }

  IconData get icon {
    switch (this) {
      case MeasurementType.time:
        return Icons.timer_rounded;
      case MeasurementType.reps:
        return Icons.repeat_rounded;
    }
  }
}

enum ActivityIntensity {
  veryLight,
  light,
  moderate,
  strong,
  intense;

  String get label {
    switch (this) {
      case ActivityIntensity.veryLight:
        return 'Muy suave';
      case ActivityIntensity.light:
        return 'Suave';
      case ActivityIntensity.moderate:
        return 'Moderado';
      case ActivityIntensity.strong:
        return 'Fuerte';
      case ActivityIntensity.intense:
        return 'Intenso';
    }
  }

  Color get color {
    switch (this) {
      case ActivityIntensity.veryLight:
        return const Color(0xFF38BDF8);
      case ActivityIntensity.light:
        return const Color(0xFF10B981);
      case ActivityIntensity.moderate:
        return const Color(0xFFF59E0B);
      case ActivityIntensity.strong:
        return const Color(0xFFF97316);
      case ActivityIntensity.intense:
        return const Color(0xFFEF4444);
    }
  }

  ActivityType get fallbackBaseType {
    switch (this) {
      case ActivityIntensity.veryLight:
        return ActivityType.rest;
      case ActivityIntensity.light:
        return ActivityType.walk;
      case ActivityIntensity.moderate:
        return ActivityType.jog;
      case ActivityIntensity.strong:
      case ActivityIntensity.intense:
        return ActivityType.run;
    }
  }

  static ActivityIntensity fromBaseType(ActivityType t) {
    switch (t) {
      case ActivityType.rest:
        return ActivityIntensity.veryLight;
      case ActivityType.warmup:
      case ActivityType.walk:
        return ActivityIntensity.light;
      case ActivityType.jog:
        return ActivityIntensity.moderate;
      case ActivityType.run:
        return ActivityIntensity.intense;
    }
  }
}

enum AudioSlotKind {
  file,
  ttsPhrase;
}

class ActivityAudioSlot {
  final String id;
  final AudioSlotKind kind;
  final String label;
  final String value;

  const ActivityAudioSlot({
    required this.id,
    required this.kind,
    required this.label,
    required this.value,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'label': label,
        'value': value,
      };

  factory ActivityAudioSlot.fromJson(Map<String, dynamic> json) {
    final kindName = json['kind'] as String? ?? 'ttsPhrase';
    final kind = AudioSlotKind.values.firstWhere(
      (k) => k.name == kindName,
      orElse: () => AudioSlotKind.ttsPhrase,
    );
    return ActivityAudioSlot(
      id: json['id'] as String? ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      kind: kind,
      label: json['label'] as String? ?? 'Audio',
      value: json['value'] as String? ?? '',
    );
  }
}

class ActivityItem {
  final String id;
  final String shortName;
  final String fullName;
  final String description;
  final String benefits;
  final String iconKey;
  final int colorValue;
  final ActivityType baseType;
  final MeasurementType measurementType;
  final bool usesWeight;
  final ActivityIntensity intensity;
  final bool isBuiltIn;
  final List<ActivityAudioSlot> customAudios;

  const ActivityItem({
    required this.id,
    required this.shortName,
    required this.fullName,
    required this.description,
    required this.benefits,
    required this.iconKey,
    required this.colorValue,
    required this.baseType,
    this.measurementType = MeasurementType.time,
    this.usesWeight = false,
    this.intensity = ActivityIntensity.moderate,
    this.isBuiltIn = false,
    this.customAudios = const [],
  });

  IconData get icon => ActivityIcons.fromKey(iconKey);
  Color get color => Color(colorValue);

  ActivityItem copyWith({
    String? id,
    String? shortName,
    String? fullName,
    String? description,
    String? benefits,
    String? iconKey,
    int? colorValue,
    ActivityType? baseType,
    MeasurementType? measurementType,
    bool? usesWeight,
    ActivityIntensity? intensity,
    bool? isBuiltIn,
    List<ActivityAudioSlot>? customAudios,
  }) {
    return ActivityItem(
      id: id ?? this.id,
      shortName: shortName ?? this.shortName,
      fullName: fullName ?? this.fullName,
      description: description ?? this.description,
      benefits: benefits ?? this.benefits,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      baseType: baseType ?? this.baseType,
      measurementType: measurementType ?? this.measurementType,
      usesWeight: usesWeight ?? this.usesWeight,
      intensity: intensity ?? this.intensity,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      customAudios: customAudios ?? this.customAudios,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'shortName': shortName,
        'fullName': fullName,
        'description': description,
        'benefits': benefits,
        'iconKey': iconKey,
        'colorValue': colorValue,
        'baseType': baseType.name,
        'measurementType': measurementType.name,
        'usesWeight': usesWeight,
        'intensity': intensity.name,
        'isBuiltIn': isBuiltIn,
        'customAudios': customAudios.map((a) => a.toJson()).toList(),
      };

  factory ActivityItem.fromJson(Map<String, dynamic> json) {
    final typeName = json['baseType'] as String? ?? 'walk';
    final baseType = ActivityType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => ActivityType.walk,
    );
    final measureName = json['measurementType'] as String? ?? 'time';
    final measurementType = MeasurementType.values.firstWhere(
      (m) => m.name == measureName,
      orElse: () => MeasurementType.time,
    );
    final intensityName = json['intensity'] as String?;
    final intensity = intensityName != null
        ? ActivityIntensity.values.firstWhere(
            (i) => i.name == intensityName,
            orElse: () => ActivityIntensity.fromBaseType(baseType),
          )
        : ActivityIntensity.fromBaseType(baseType);

    final rawAudios = (json['customAudios'] as List<dynamic>? ?? [])
        .map((e) => ActivityAudioSlot.fromJson(e as Map<String, dynamic>))
        .take(3)
        .toList();

    final rawShortName = json['shortName'] as String? ?? baseType.defaultName;
    final trimmedShort = rawShortName.length > 20
        ? rawShortName.substring(0, 20)
        : rawShortName;

    return ActivityItem(
      id: json['id'] as String? ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      shortName: trimmedShort,
      fullName: json['fullName'] as String? ?? trimmedShort,
      description: json['description'] as String? ?? '',
      benefits: json['benefits'] as String? ?? '',
      iconKey: json['iconKey'] as String? ?? 'weights',
      colorValue:
          (json['colorValue'] as num?)?.toInt() ?? baseType.color.toARGB32(),
      baseType: baseType,
      measurementType: measurementType,
      usesWeight: json['usesWeight'] as bool? ?? false,
      intensity: intensity,
      isBuiltIn: json['isBuiltIn'] as bool? ?? false,
      customAudios: rawAudios,
    );
  }

  static String encodeList(List<ActivityItem> items) =>
      jsonEncode(items.map((a) => a.toJson()).toList());

  static List<ActivityItem> decodeList(String source) {
    final list = jsonDecode(source) as List<dynamic>;
    return list
        .map((item) => ActivityItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static List<ActivityItem> get defaultActivities => [
        const ActivityItem(
          id: 'default_walk',
          shortName: 'Caminata',
          fullName: 'Caminata a ritmo constante',
          description:
              'Mantené la espalda erguida, mirada al frente y hombros relajados. Pisá primero con el talón y empujá con la punta del pie acompañando con un braceo natural.',
          benefits:
              'Activa la circulación, favorece la recuperación activa entre series intensas, cuida las articulaciones y fortalece piernas y glúteos.',
          iconKey: 'walk',
          colorValue: 0xFF10B981,
          baseType: ActivityType.walk,
          measurementType: MeasurementType.time,
          usesWeight: false,
          intensity: ActivityIntensity.light,
          isBuiltIn: true,
        ),
        const ActivityItem(
          id: 'default_jog',
          shortName: 'Trote',
          fullName: 'Trote aeróbico moderado',
          description:
              'Zancada corta y fluida con aterrizaje suave en la parte media del pie. Mantené los codos flexionados a 90° y una respiración rítmica que te permita mantener el paso.',
          benefits:
              'Mejora la resistencia cardiovascular y aeróbica, quema grasas de forma sostenida y fortalece cuádriceps, gemelos y core.',
          iconKey: 'jog',
          colorValue: 0xFFF59E0B,
          baseType: ActivityType.jog,
          measurementType: MeasurementType.time,
          usesWeight: false,
          intensity: ActivityIntensity.moderate,
          isBuiltIn: true,
        ),
        const ActivityItem(
          id: 'default_run',
          shortName: 'Corriendo',
          fullName: 'Carrera intensa / Sprint',
          description:
              'Incliná levemente el torso hacia adelante, elevá las rodillas con energía y braceá con fuerza desde los hombros para maximizar la potencia en cada zancada.',
          benefits:
              'Aumenta el VO2 máximo, desarrolla potencia explosiva en piernas y glúteos, y dispara el gasto calórico post-entrenamiento.',
          iconKey: 'run',
          colorValue: 0xFFEF4444,
          baseType: ActivityType.run,
          measurementType: MeasurementType.time,
          usesWeight: false,
          intensity: ActivityIntensity.intense,
          isBuiltIn: true,
        ),
        const ActivityItem(
          id: 'default_warmup',
          shortName: 'Calentamiento',
          fullName: 'Movilidad y entrada en calor',
          description:
              'Comenzá con movimientos articulares suaves (tobillos, rodillas, cadera y hombros) y elevá gradualmente las pulsaciones sin forzar el ritmo.',
          benefits:
              'Prepara músculos, tendones y sistema nervioso para el esfuerzo, aumentando la temperatura corporal y reduciendo el riesgo de lesiones.',
          iconKey: 'warmup',
          colorValue: 0xFF3B82F6,
          baseType: ActivityType.warmup,
          measurementType: MeasurementType.time,
          usesWeight: false,
          intensity: ActivityIntensity.veryLight,
          isBuiltIn: true,
        ),
        const ActivityItem(
          id: 'default_rest',
          shortName: 'Descanso',
          fullName: 'Pausa y recuperación',
          description:
              'Detené el esfuerzo intenso o caminá muy despacio. Inhalá profundo por la nariz y exhalá lento por la boca para normalizar la frecuencia cardíaca.',
          benefits:
              'Permite bajar las pulsaciones, recuperar energía muscular (ATP) y sostener la calidad técnica en los bloques siguientes.',
          iconKey: 'rest',
          colorValue: 0xFF8B5CF6,
          baseType: ActivityType.rest,
          measurementType: MeasurementType.time,
          usesWeight: false,
          intensity: ActivityIntensity.veryLight,
          isBuiltIn: true,
        ),
      ];
}
