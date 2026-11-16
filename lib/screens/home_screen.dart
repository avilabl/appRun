import 'package:flutter/material.dart';
import '../models/routine.dart';
import '../models/workout_session.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import 'history_tab_view.dart';
import 'routine_editor_screen.dart';
import 'workout_player_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTabIndex = 0; // 0 = Rutinas, 1 = Historial GPS
  List<Routine> _routines = [];
  List<WorkoutSession> _sessions = [];
  SoundMode _soundMode = SoundMode.voiceAndBeeps;
  bool _preAlertEnabled = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    SoundService.instance.init();
    final routines = await StorageService.loadRoutines();
    final sessions = await StorageService.loadSessions();
    final soundMode = await StorageService.loadSoundMode();
    final preAlert = await StorageService.loadPreAlertEnabled();
    if (!mounted) return;
    setState(() {
      _routines = routines;
      _sessions = sessions;
      _soundMode = soundMode;
      _preAlertEnabled = preAlert;
      _isLoading = false;
    });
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
        builder: (_) => const RoutineEditorScreen(),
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
        builder: (_) => RoutineEditorScreen(initialRoutine: _routines[index]),
      ),
    );
    if (updated != null) {
      setState(() {
        _routines[index] = updated;
      });
      await StorageService.saveRoutines(_routines);
    }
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
              : HistoryTabView(
                  sessions: _sessions,
                  onDeleteSession: _deleteSession,
                  onRestoreSample: _restoreSampleSession,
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
        ],
      ),
      floatingActionButton: _selectedTabIndex == 0
          ? FloatingActionButton.extended(
              onPressed: _createNewRoutine,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nueva Rutina'),
            )
          : null,
    );
  }

  Widget _buildRoutinesTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Audio Banner
        GestureDetector(
          onTap: _showAudioSettingsModal,
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF0284C7).withValues(alpha: 0.25),
                  const Color(0xFF10B981).withValues(alpha: 0.15),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFF38BDF8).withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  _soundMode.icon,
                  color: const Color(0xFF38BDF8),
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Modo Auriculares: ${_soundMode.label}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        _preAlertEnabled
                            ? 'Pre-aviso a los 10 seg + GPS activo por segmento'
                            : 'Tocá para configurar voz o probar pitidos',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.tune_rounded,
                  color: Colors.white70,
                  size: 20,
                ),
              ],
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 4,
          ),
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
                    color: step.type.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: step.type.color.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(step.type.icon, size: 14, color: step.type.color),
                      const SizedBox(width: 5),
                      Text(
                        '${step.displayName} (${step.formattedDuration})',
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
