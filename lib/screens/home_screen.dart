import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/activity_item.dart';
import '../models/routine.dart';
import '../models/user_profile.dart';
import '../models/workout_session.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import 'activities_tab_view.dart';
import 'activity_editor_screen.dart';
import 'history_tab_view.dart';
import 'routine_editor_screen.dart';
import 'settings_tab_view.dart';
import 'workout_player_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTabIndex = 0; // 0 = Rutinas, 1 = Actividades, 2 = Historial GPS, 3 = Configuración
  List<Routine> _routines = [];
  List<ActivityItem> _activities = [];
  List<WorkoutSession> _sessions = [];
  SoundMode _soundMode = SoundMode.voiceAndBeeps;
  bool _preAlertEnabled = true;
  bool _isLoading = true;
  UserProfile _userProfile = const UserProfile();
  late String _welcomeGreeting;

  @override
  void initState() {
    super.initState();
    _welcomeGreeting = _generateRandomGreeting(_userProfile.name);
    _loadInitialData();
  }

  String _generateRandomGreeting(String name) {
    final hour = DateTime.now().hour;
    final timeGreeting = hour >= 6 && hour < 13
        ? 'Buen día'
        : hour >= 13 && hour < 20
            ? 'Buenas tardes'
            : 'Buenas noches';

    final options = [
      '¡Hola, $name!',
      '¿Cómo va, $name?',
      '¿Qué tal, $name?',
      '¡Buenas, $name!',
      '¡$timeGreeting, $name!',
      '¿Listo para entrenar, $name?',
    ];

    final random = math.Random();
    return options[random.nextInt(options.length)];
  }

  Future<void> _loadInitialData() async {
    SoundService.instance.init();
    final routines = await StorageService.loadRoutines();
    final activities = await StorageService.loadActivities();
    final sessions = await StorageService.loadSessions();
    final soundMode = await StorageService.loadSoundMode();
    final preAlert = await StorageService.loadPreAlertEnabled();
    final profile = await StorageService.loadUserProfile();
    if (!mounted) return;
    setState(() {
      _routines = routines;
      _activities = activities;
      _sessions = sessions;
      _soundMode = soundMode;
      _preAlertEnabled = preAlert;
      _userProfile = profile;
      _welcomeGreeting = _generateRandomGreeting(profile.name);
      _isLoading = false;
    });
    SoundService.instance.setSpeechRate(profile.ttsSpeechRate);
  }

  Future<void> _updateUserProfile(UserProfile updated) async {
    final nameChanged = updated.name != _userProfile.name;
    setState(() {
      _userProfile = updated;
      if (nameChanged) {
        _welcomeGreeting = _generateRandomGreeting(updated.name);
      }
    });
    await StorageService.saveUserProfile(updated);
    await SoundService.instance.setSpeechRate(updated.ttsSpeechRate);
  }

  Future<void> _reloadSessions() async {
    final sessions = await StorageService.loadSessions();
    if (!mounted) return;
    setState(() {
      _sessions = sessions;
    });
  }

  Future<void> _updateSoundMode(SoundMode mode) async {
    setState(() => _soundMode = mode);
    await StorageService.saveSoundMode(mode);
  }

  Future<void> _updatePreAlert(bool enabled) async {
    setState(() => _preAlertEnabled = enabled);
    await StorageService.savePreAlertEnabled(enabled);
  }

  Future<void> _createNewRoutine() async {
    final created = await Navigator.of(context).push<Routine>(
      MaterialPageRoute(
        builder: (_) => RoutineEditorScreen(activities: _activities),
      ),
    );
    if (created != null) {
      setState(() {
        _routines.insert(0, created);
      });
      await StorageService.saveRoutines(_routines);
    }
  }

  Future<void> _editRoutine(int index) async {
    final updated = await Navigator.of(context).push<Routine>(
      MaterialPageRoute(
        builder: (_) => RoutineEditorScreen(
          initialRoutine: _routines[index],
          activities: _activities,
        ),
      ),
    );
    if (updated != null) {
      setState(() {
        _routines[index] = updated;
      });
      await StorageService.saveRoutines(_routines);
    }
  }

  Future<void> _createActivity() async {
    final created = await Navigator.of(context).push<ActivityItem>(
      MaterialPageRoute(
        builder: (_) => const ActivityEditorScreen(),
      ),
    );
    if (created != null) {
      setState(() {
        _activities.add(created);
      });
      await StorageService.saveActivities(_activities);
    }
  }

  Future<void> _editActivity(ActivityItem item) async {
    final updated = await Navigator.of(context).push<ActivityItem>(
      MaterialPageRoute(
        builder: (_) => ActivityEditorScreen(initialActivity: item),
      ),
    );
    if (updated != null) {
      setState(() {
        final idx = _activities.indexWhere((a) => a.id == updated.id);
        if (idx != -1) {
          _activities[idx] = updated;
        }
      });
      await StorageService.saveActivities(_activities);
    }
  }

  Future<void> _deleteActivity(ActivityItem item) async {
    setState(() {
      _activities.removeWhere((a) => a.id == item.id);
    });
    await StorageService.saveActivities(_activities);
  }

  Future<void> _restoreDefaultActivities() async {
    final defaults = ActivityItem.defaultActivities;
    setState(() {
      _activities = defaults;
    });
    await StorageService.saveActivities(_activities);
  }

  Future<void> _deleteRoutine(int index) async {
    final routine = _routines[index];
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar rutina'),
        content: Text('¿Seguro que querés eliminar "${routine.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        _routines.removeAt(index);
      });
      await StorageService.saveRoutines(_routines);
    }
  }

  Future<void> _deleteSession(String sessionId) async {
    await StorageService.deleteSession(sessionId);
    await _reloadSessions();
  }

  Future<void> _restoreSampleSession() async {
    final sample = WorkoutSession.createSampleSession();
    await StorageService.addSession(sample);
    await _reloadSessions();
  }

  Future<void> _startRoutine(Routine routine) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WorkoutPlayerScreen(
          routine: routine,
          activities: _activities,
          userProfile: _userProfile,
          initialSoundMode: _soundMode,
          initialPreAlert: _preAlertEnabled,
          onSoundModeChanged: (newMode) {
            setState(() => _soundMode = newMode);
          },
        ),
      ),
    );
    await _reloadSessions();
  }

  void _showAudioSettingsModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E293B),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.headphones_rounded, color: Color(0xFF38BDF8)),
                      SizedBox(width: 10),
                      Text(
                        'Configuración de Audio y Pitidos',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ...SoundMode.values.map((mode) {
                    final selected = mode == _soundMode;
                    return Card(
                      color: selected
                          ? const Color(0xFF38BDF8).withValues(alpha: 0.15)
                          : const Color(0xFF0F172A),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: selected
                              ? const Color(0xFF38BDF8)
                              : Colors.white10,
                        ),
                      ),
                      child: ListTile(
                        leading: Icon(
                          mode.icon,
                          color: selected
                              ? const Color(0xFF38BDF8)
                              : Colors.white60,
                        ),
                        title: Text(
                          mode.label,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          mode.subtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white60,
                          ),
                        ),
                        trailing: selected
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: Color(0xFF38BDF8),
                              )
                            : null,
                        onTap: () {
                          _updateSoundMode(mode);
                          setModalState(() {});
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
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                    title: const Text(
                      'Pre-aviso faltando 10 segundos',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Te avisa qué actividad viene antes de que termine el bloque actual',
                      style: TextStyle(fontSize: 12, color: Colors.white60),
                    ),
                    value: _preAlertEnabled,
                    onChanged: (val) {
                      _updatePreAlert(val);
                      setModalState(() {});
                    },
                  ),
                  const Divider(height: 24, color: Colors.white12),
                  const Text(
                    'Probá el código de pitidos en tus auriculares:',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white70,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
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
                        ),
                        onPressed: () =>
                            SoundService.instance.playActivityPattern(type),
                        icon: Icon(type.icon, size: 18),
                        label: Text(
                          '${type.defaultName} (${type == ActivityType.walk ? "1 beep" : type == ActivityType.jog ? "2 beeps" : type == ActivityType.run ? "3 beeps" : "largo"})',
                          style: const TextStyle(fontSize: 12),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.directions_run_rounded, color: Color(0xFF10B981)),
            SizedBox(width: 8),
            Text(
              'AppRun Intervalos',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ActionChip(
              avatar: const Icon(
                Icons.headphones_rounded,
                size: 18,
                color: Color(0xFF38BDF8),
              ),
              label: Text(
                _soundMode.label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: _showAudioSettingsModal,
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _selectedTabIndex == 0
              ? _buildRoutinesTab()
              : _selectedTabIndex == 1
                  ? ActivitiesTabView(
                      activities: _activities,
                      onCreateActivity: _createActivity,
                      onEditActivity: _editActivity,
                      onDeleteActivity: _deleteActivity,
                      onRestoreDefaults: _restoreDefaultActivities,
                    )
                  : _selectedTabIndex == 2
                      ? HistoryTabView(
                          sessions: _sessions,
                          onDeleteSession: _deleteSession,
                          onRestoreSample: _restoreSampleSession,
                        )
                      : SettingsTabView(
                          userProfile: _userProfile,
                          onUserProfileChanged: _updateUserProfile,
                          currentSoundMode: _soundMode,
                          preAlertEnabled: _preAlertEnabled,
                          onSoundModeChanged: _updateSoundMode,
                          onPreAlertChanged: _updatePreAlert,
                        ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTabIndex,
        onDestinationSelected: (idx) {
          setState(() => _selectedTabIndex = idx);
        },
        backgroundColor: const Color(0xFF1E293B),
        indicatorColor: const Color(0xFF10B981).withValues(alpha: 0.22),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.timer_outlined),
            selectedIcon: Icon(
              Icons.timer_rounded,
              color: Color(0xFF10B981),
            ),
            label: 'Rutinas',
          ),
          const NavigationDestination(
            icon: Icon(Icons.fitness_center_outlined),
            selectedIcon: Icon(
              Icons.fitness_center_rounded,
              color: Color(0xFF10B981),
            ),
            label: 'Actividades',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _sessions.isNotEmpty,
              label: Text('${_sessions.length}'),
              child: const Icon(Icons.route_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: _sessions.isNotEmpty,
              label: Text('${_sessions.length}'),
              child: const Icon(
                Icons.route_rounded,
                color: Color(0xFF10B981),
              ),
            ),
            label: 'Historial GPS',
          ),
          const NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(
              Icons.settings_rounded,
              color: Color(0xFF10B981),
            ),
            label: 'Configuración',
          ),
        ],
      ),
      floatingActionButton: _selectedTabIndex == 0
          ? FloatingActionButton.extended(
              onPressed: _createNewRoutine,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nueva Rutina'),
            )
          : _selectedTabIndex == 1
              ? FloatingActionButton.extended(
                  onPressed: _createActivity,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Nueva Actividad'),
                )
              : null,
    );
  }

  Widget _buildRoutinesTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Banner de Bienvenida Dinámico
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF10B981).withValues(alpha: 0.20),
                const Color(0xFF0284C7).withValues(alpha: 0.16),
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFF10B981).withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.waving_hand_rounded,
                  color: Color(0xFF10B981),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _welcomeGreeting,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Elegí una rutina y dale play para arrancar.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'MIS RUTINAS DE ENTRENAMIENTO',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                  color: Colors.white60,
                ),
              ),
              if (_routines.isEmpty)
                TextButton(
                  onPressed: () async {
                    final defaults = StorageService.defaultRoutines;
                    await StorageService.saveRoutines(defaults);
                    setState(() => _routines = defaults);
                  },
                  child: const Text('Restaurar ejemplos'),
                ),
            ],
          ),
        ),

        Expanded(
          child: _routines.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.timer_outlined,
                        size: 60,
                        color: Colors.white24,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'No tenés rutinas cargadas todavía.',
                        style: TextStyle(color: Colors.white60),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _createNewRoutine,
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Crear mi primera rutina'),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                  itemCount: _routines.length,
                  itemBuilder: (context, index) {
                    final routine = _routines[index];
                    return _RoutineCard(
                      routine: routine,
                      onPlay: () => _startRoutine(routine),
                      onEdit: () => _editRoutine(index),
                      onDelete: () => _deleteRoutine(index),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _RoutineCard extends StatelessWidget {
  final Routine routine;
  final VoidCallback onPlay;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _RoutineCard({
    required this.routine,
    required this.onPlay,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        routine.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 15,
                            color: Color(0xFF38BDF8),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Total: ${routine.formattedTotalDuration}',
                            style: const TextStyle(
                              color: Color(0xFF38BDF8),
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Icon(
                            Icons.repeat_rounded,
                            size: 15,
                            color: Colors.white54,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${routine.rounds} ${routine.rounds == 1 ? "vuelta" : "vueltas"}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Editar rutina',
                  visualDensity: VisualDensity.compact,
                  onPressed: onEdit,
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 20,
                    color: Colors.white70,
                  ),
                ),
                IconButton(
                  tooltip: 'Borrar rutina',
                  visualDensity: VisualDensity.compact,
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: Colors.white54,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: routine.steps.map((step) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: step.effectiveColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: step.effectiveColor.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        step.effectiveIcon,
                        size: 14,
                        color: step.effectiveColor,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${step.displayName} (${step.formattedTarget})',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: onPlay,
                icon: const Icon(Icons.play_arrow_rounded, size: 24),
                label: const Text(
                  'ENTRENAR AHORA (PLAY)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
