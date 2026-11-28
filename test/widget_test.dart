import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apprun/main.dart';
import 'package:apprun/models/activity_item.dart';
import 'package:apprun/models/routine.dart';
import 'package:apprun/models/user_profile.dart';
import 'package:apprun/models/workout_session.dart';
import 'package:apprun/services/gps_tracker_service.dart';

void main() {
  testWidgets(
      'AppRun loads default routines and navigates across Actividades, Historial GPS, and Configuración tabs',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const AppRunApp());
    await tester.pumpAndSettle();

    expect(find.text('AppRun Intervalos'), findsOneWidget);
    expect(find.text('Mi Entrenamiento Base (15 min)'), findsOneWidget);
    expect(find.text('Historial GPS'), findsOneWidget);
    expect(find.text('Actividades'), findsOneWidget);
    expect(find.text('Configuración'), findsOneWidget);

    // Tap on Actividades tab
    await tester.tap(find.text('Actividades'));
    await tester.pumpAndSettle();

    expect(find.text('MIS ACTIVIDADES (5)'), findsOneWidget);
    expect(find.text('Nueva Actividad'), findsOneWidget);
    expect(find.text('Caminata'), findsWidgets);

    // Open detail bottom sheet for Caminata
    await tester.tap(find.text('Caminata').first);
    await tester.pumpAndSettle();

    expect(find.text('CÓMO SE REALIZA'), findsOneWidget);
    expect(find.text('BENEFICIOS Y MÚSCULOS'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Editar actividad'),
      200.0,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Editar actividad'), findsOneWidget);

    // Dismiss bottom sheet by tapping barrier
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    // Tap on Configuración tab
    await tester.tap(find.text('Configuración'));
    await tester.pumpAndSettle();

    expect(find.text('MI PERFIL FÍSICO'), findsOneWidget);
    expect(find.text('PREFERENCIAS DE ENTRENAMIENTO'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('AUDIO Y AVISOS POR AURICULARES'),
      200.0,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('AUDIO Y AVISOS POR AURICULARES'), findsOneWidget);

    // Tap on Historial GPS tab
    await tester.tap(find.text('Historial GPS'));
    await tester.pumpAndSettle();

    expect(find.text('HISTORIAL DE SESIONES GPS'), findsOneWidget);
    expect(find.text('Ver mapa y tabla'), findsOneWidget);
  });

  test('UserProfile JSON round-trip, BMI, and calorie scaling by weight work', () {
    const profile = UserProfile(
      name: 'Lucas',
      weightKg: 90.0,
      heightCm: 180,
      age: 30,
      goal: FitnessGoal.hypertrophy,
      ttsSpeechRate: 0.6,
      defaultRestSeconds: 90,
      vibrationEnabled: false,
    );

    final decoded = UserProfile.decode(profile.encode());
    expect(decoded.name, 'Lucas');
    expect(decoded.weightKg, 90.0);
    expect(decoded.heightCm, 180);
    expect(decoded.goal, FitnessGoal.hypertrophy);
    expect(decoded.defaultRestSeconds, 90);
    expect(decoded.vibrationEnabled, false);
    expect(decoded.bmi, closeTo(27.77, 0.1));

    final segLight = LiveSegmentAccumulator(
      orderIndex: 1,
      round: 1,
      activityType: ActivityType.run,
      activityName: 'Corriendo',
      plannedDurationSeconds: 1800,
      userWeightKg: 60.0,
    )..actualDurationSeconds = 1800;

    final segHeavy = LiveSegmentAccumulator(
      orderIndex: 1,
      round: 1,
      activityType: ActivityType.run,
      activityName: 'Corriendo',
      plannedDurationSeconds: 1800,
      userWeightKg: 90.0,
    )..actualDurationSeconds = 1800;

    expect(segHeavy.caloriesKcal, greaterThan(segLight.caloriesKcal));
  });

  test('ActivityItem and WorkoutSession feedback JSON round-trips preserve new fields', () {
    const item = ActivityItem(
      id: 'act_sq2',
      shortName: 'Sentadilla 2',
      fullName: 'Sentadilla profunda con peso',
      description: 'Pies al ancho de hombros.',
      benefits: 'Fortalece cuádriceps y glúteos.',
      iconKey: 'weights',
      colorValue: 0xFFEF4444,
      baseType: ActivityType.run,
      measurementType: MeasurementType.reps,
      usesWeight: true,
      intensity: ActivityIntensity.strong,
    );

    final loadedItem = ActivityItem.decodeList(ActivityItem.encodeList([item])).first;
    expect(loadedItem.measurementType, MeasurementType.reps);
    expect(loadedItem.usesWeight, true);
    expect(loadedItem.intensity, ActivityIntensity.strong);

    final sample = WorkoutSession.createSampleSession().copyWith(
      effortFeedback: EffortLevel.hard,
      notes: 'Buen entrenamiento de piernas',
    );
    final decodedSession =
        WorkoutSession.decodeList(WorkoutSession.encodeList([sample])).first;
    expect(decodedSession.effortFeedback, EffortLevel.hard);
    expect(decodedSession.notes, 'Buen entrenamiento de piernas');
  });

  test('RoutineStep formatting works for reps + weight and time-based steps', () {
    const repsStep = RoutineStep(
      id: 'st1',
      type: ActivityType.run,
      customName: 'Sentadilla 2',
      durationSeconds: 45,
      measurementType: MeasurementType.reps,
      reps: 15,
      weightKg: 20.0,
    );
    expect(repsStep.isRepsBased, true);
    expect(repsStep.formattedTarget, '15 reps • 20 kg');
    expect(repsStep.spokenTarget, '15 repeticiones con 20 kilos');

    const timeStep = RoutineStep(
      id: 'st2',
      type: ActivityType.walk,
      customName: 'Caminata',
      durationSeconds: 300,
    );
    expect(timeStep.isRepsBased, false);
    expect(timeStep.formattedTarget, '5 min');
    expect(timeStep.spokenTarget, 'durante 5 minutos');
  });
}
