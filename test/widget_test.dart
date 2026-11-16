import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apprun/main.dart';
import 'package:apprun/models/routine.dart';
import 'package:apprun/models/workout_session.dart';

void main() {
  testWidgets('AppRun loads default routines and navigates to Historial GPS tab', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const AppRunApp());
    await tester.pumpAndSettle();

    expect(find.text('AppRun Intervalos'), findsOneWidget);
    expect(find.text('Mi Entrenamiento Base (15 min)'), findsOneWidget);
    expect(find.text('Historial GPS'), findsOneWidget);

    // Tap on Historial GPS tab
    await tester.tap(find.text('Historial GPS'));
    await tester.pumpAndSettle();

    expect(find.text('HISTORIAL DE SESIONES GPS'), findsOneWidget);
    expect(find.text('Ver mapa y tabla'), findsOneWidget);
  });

  test('Routine total duration and WorkoutSession sample data calculations work', () {
    const routine = Routine(
      id: 'r1',
      name: 'Test',
      rounds: 2,
      steps: [
        RoutineStep(
          id: 's1',
          type: ActivityType.walk,
          customName: 'Caminata',
          durationSeconds: 300,
        ),
        RoutineStep(
          id: 's2',
          type: ActivityType.run,
          customName: 'Corriendo',
          durationSeconds: 120,
        ),
      ],
    );
    expect(routine.singleRoundSeconds, 420);
    expect(routine.totalDurationSeconds, 840);

    final sample = WorkoutSession.createSampleSession();
    expect(sample.segments.length, 4);
    expect(sample.routePoints.isNotEmpty, true);
    expect(sample.totalDistanceMeters, 1845.0);
  });
}
