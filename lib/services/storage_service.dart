import 'package:shared_preferences/shared_preferences.dart';
import '../models/activity_item.dart';
import '../models/routine.dart';
import '../models/user_profile.dart';
import '../models/workout_session.dart';

class StorageService {
  static const String _routinesKey = 'apprun_routines_v1';
  static const String _soundModeKey = 'apprun_sound_mode_v1';
  static const String _preAlertKey = 'apprun_pre_alert_v1';
  static const String _sessionsKey = 'apprun_sessions_v1';
  static const String _activitiesKey = 'apprun_activities_v1';
  static const String _userProfileKey = 'apprun_user_profile_v1';

  static List<Routine> get defaultRoutines => [
        const Routine(
          id: 'default_custom_1',
          name: 'Mi Entrenamiento Base (15 min)',
          rounds: 1,
          steps: [
            RoutineStep(
              id: 's1',
              type: ActivityType.walk,
              customName: 'Caminata',
              durationSeconds: 5 * 60,
            ),
            RoutineStep(
              id: 's2',
              type: ActivityType.run,
              customName: 'Corriendo',
              durationSeconds: 2 * 60,
            ),
            RoutineStep(
              id: 's3',
              type: ActivityType.jog,
              customName: 'Trote',
              durationSeconds: 5 * 60,
            ),
            RoutineStep(
              id: 's4',
              type: ActivityType.walk,
              customName: 'Caminata final',
              durationSeconds: 3 * 60,
            ),
          ],
        ),
        const Routine(
          id: 'default_hiit_1',
          name: 'Circuito Running x3 Vueltas',
          rounds: 3,
          steps: [
            RoutineStep(
              id: 'h1',
              type: ActivityType.walk,
              customName: 'Caminata activa',
              durationSeconds: 2 * 60,
            ),
            RoutineStep(
              id: 'h2',
              type: ActivityType.jog,
              customName: 'Trote constante',
              durationSeconds: 3 * 60,
            ),
            RoutineStep(
              id: 'h3',
              type: ActivityType.run,
              customName: 'Correr fuerte',
              durationSeconds: 1 * 60,
            ),
          ],
        ),
        const Routine(
          id: 'default_demo_fast',
          name: '⚡ Prueba Rápida de Auriculares (45 seg)',
          rounds: 1,
          steps: [
            RoutineStep(
              id: 'd1',
              type: ActivityType.walk,
              customName: 'Caminata',
              durationSeconds: 15,
            ),
            RoutineStep(
              id: 'd2',
              type: ActivityType.run,
              customName: 'Corriendo',
              durationSeconds: 15,
            ),
            RoutineStep(
              id: 'd3',
              type: ActivityType.jog,
              customName: 'Trote',
              durationSeconds: 15,
            ),
          ],
        ),
      ];

  static Future<List<Routine>> loadRoutines() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_routinesKey);
    if (raw == null || raw.isEmpty) {
      final defaults = defaultRoutines;
      await saveRoutines(defaults);
      return defaults;
    }
    try {
      return Routine.decodeList(raw);
    } catch (_) {
      return defaultRoutines;
    }
  }

  static Future<void> saveRoutines(List<Routine> routines) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_routinesKey, Routine.encodeList(routines));
  }

  static Future<SoundMode> loadSoundMode() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_soundModeKey);
    return SoundMode.values.firstWhere(
      (m) => m.name == name,
      orElse: () => SoundMode.voiceAndBeeps,
    );
  }

  static Future<void> saveSoundMode(SoundMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_soundModeKey, mode.name);
  }

  static Future<bool> loadPreAlertEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_preAlertKey) ?? true;
  }

  static Future<void> savePreAlertEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_preAlertKey, enabled);
  }

  static Future<List<WorkoutSession>> loadSessions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionsKey);
    if (raw == null || raw.isEmpty) {
      final initial = [WorkoutSession.createSampleSession()];
      await saveSessions(initial);
      return initial;
    }
    try {
      return WorkoutSession.decodeList(raw);
    } catch (_) {
      return [WorkoutSession.createSampleSession()];
    }
  }

  static Future<void> saveSessions(List<WorkoutSession> sessions) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionsKey, WorkoutSession.encodeList(sessions));
  }

  static Future<void> addSession(WorkoutSession session) async {
    final current = await loadSessions();
    current.insert(0, session);
    await saveSessions(current);
  }

  static Future<void> updateSession(WorkoutSession updated) async {
    final current = await loadSessions();
    final idx = current.indexWhere((s) => s.id == updated.id);
    if (idx != -1) {
      current[idx] = updated;
      await saveSessions(current);
    }
  }

  static Future<void> deleteSession(String sessionId) async {
    final current = await loadSessions();
    current.removeWhere((s) => s.id == sessionId);
    await saveSessions(current);
  }

  static Future<UserProfile> loadUserProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userProfileKey);
    if (raw == null || raw.isEmpty) {
      const def = UserProfile();
      await saveUserProfile(def);
      return def;
    }
    try {
      return UserProfile.decode(raw);
    } catch (_) {
      return const UserProfile();
    }
  }

  static Future<void> saveUserProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userProfileKey, profile.encode());
  }

  static Future<List<ActivityItem>> loadActivities() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_activitiesKey);
    if (raw == null || raw.isEmpty) {
      final defaults = ActivityItem.defaultActivities;
      await saveActivities(defaults);
      return defaults;
    }
    try {
      final decoded = ActivityItem.decodeList(raw);
      return decoded.isEmpty ? ActivityItem.defaultActivities : decoded;
    } catch (_) {
      return ActivityItem.defaultActivities;
    }
  }

  static Future<void> saveActivities(List<ActivityItem> activities) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_activitiesKey, ActivityItem.encodeList(activities));
  }
}
