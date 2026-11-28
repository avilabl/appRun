import 'dart:convert';

enum FitnessGoal {
  loseWeight,
  hypertrophy,
  endurance,
  strength,
  health;

  String get label {
    switch (this) {
      case FitnessGoal.loseWeight:
        return 'Bajar de peso';
      case FitnessGoal.hypertrophy:
        return 'Hipertrofia';
      case FitnessGoal.endurance:
        return 'Resistencia / Running';
      case FitnessGoal.strength:
        return 'Fuerza';
      case FitnessGoal.health:
        return 'Salud general';
    }
  }
}

class UserProfile {
  final String name;
  final double weightKg;
  final int heightCm;
  final int age;
  final FitnessGoal goal;
  final double ttsSpeechRate;
  final int defaultRestSeconds;
  final bool vibrationEnabled;

  const UserProfile({
    this.name = 'Brian',
    this.weightKg = 75.0,
    this.heightCm = 175,
    this.age = 28,
    this.goal = FitnessGoal.endurance,
    this.ttsSpeechRate = 0.52,
    this.defaultRestSeconds = 60,
    this.vibrationEnabled = true,
  });

  double get bmi {
    if (heightCm <= 0) return 0.0;
    final hMeters = heightCm / 100.0;
    return weightKg / (hMeters * hMeters);
  }

  UserProfile copyWith({
    String? name,
    double? weightKg,
    int? heightCm,
    int? age,
    FitnessGoal? goal,
    double? ttsSpeechRate,
    int? defaultRestSeconds,
    bool? vibrationEnabled,
  }) {
    return UserProfile(
      name: name ?? this.name,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      age: age ?? this.age,
      goal: goal ?? this.goal,
      ttsSpeechRate: ttsSpeechRate ?? this.ttsSpeechRate,
      defaultRestSeconds: defaultRestSeconds ?? this.defaultRestSeconds,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'weightKg': weightKg,
        'heightCm': heightCm,
        'age': age,
        'goal': goal.name,
        'ttsSpeechRate': ttsSpeechRate,
        'defaultRestSeconds': defaultRestSeconds,
        'vibrationEnabled': vibrationEnabled,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final goalName = json['goal'] as String? ?? 'endurance';
    final goal = FitnessGoal.values.firstWhere(
      (g) => g.name == goalName,
      orElse: () => FitnessGoal.endurance,
    );
    return UserProfile(
      name: (json['name'] as String?)?.trim().isNotEmpty == true
          ? (json['name'] as String).trim()
          : 'Brian',
      weightKg: ((json['weightKg'] as num?)?.toDouble() ?? 75.0).clamp(30.0, 250.0),
      heightCm: ((json['heightCm'] as num?)?.toInt() ?? 175).clamp(100, 240),
      age: ((json['age'] as num?)?.toInt() ?? 28).clamp(10, 100),
      goal: goal,
      ttsSpeechRate:
          ((json['ttsSpeechRate'] as num?)?.toDouble() ?? 0.52).clamp(0.3, 0.8),
      defaultRestSeconds:
          ((json['defaultRestSeconds'] as num?)?.toInt() ?? 60).clamp(10, 300),
      vibrationEnabled: json['vibrationEnabled'] as bool? ?? true,
    );
  }

  String encode() => jsonEncode(toJson());

  static UserProfile decode(String raw) =>
      UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}
