import 'dart:async';
import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../models/routine.dart';
import '../models/workout_session.dart';
import '../services/gps_tracker_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import 'session_detail_screen.dart';

class WorkoutPlayerScreen extends StatefulWidget {
  final Routine routine;
  final SoundMode initialSoundMode;
  final bool initialPreAlert;
  final ValueChanged<SoundMode>? onSoundModeChanged;

  const WorkoutPlayerScreen({
    super.key,
    required this.routine,
    required this.initialSoundMode,
    required this.initialPreAlert,
    this.onSoundModeChanged,
  });

  @override
  State<WorkoutPlayerScreen> createState() => _WorkoutPlayerScreenState();
}

class _WorkoutPlayerScreenState extends State<WorkoutPlayerScreen> {
  late SoundMode _soundMode;
  late bool _preAlertEnabled;

  int _currentRound = 1; // 1-based
  int _currentStepIndex = 0; // 0-based
  late int _stepSecondsLeft;

  bool _isRunning = false;
  bool _isFinished = false;
  bool _pocketLock = false;

  late DateTime _sessionStartedAt;
  final GpsTrackerSessionController _gpsTracker = GpsTrackerSessionController();
  WorkoutSession? _savedSession;

  Timer? _ticker;
  DateTime? _lastTickTime;

  @override
  void initState() {
    super.initState();
    _soundMode = widget.initialSoundMode;
    _preAlertEnabled = widget.initialPreAlert;
    _stepSecondsLeft = widget.routine.steps.first.durationSeconds;
    _sessionStartedAt = DateTime.now();

    _enableWakelock();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _gpsTracker.startTracking(
        firstStep: _currentStep,
        round: _currentRound,
        onUpdate: () {
          if (mounted) setState(() {});
        },
      );
      if (mounted) {
        _startWorkout(announceCurrent: true);
      }
    });
  }

  Future<void> _enableWakelock() async {
    try {
      await WakelockPlus.enable();
    } catch (_) {}
  }

  Future<void> _disableWakelock() async {
    try {
      await WakelockPlus.disable();
    } catch (_) {}
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _gpsTracker.dispose();
    SoundService.instance.stopAll();
    _disableWakelock();
    super.dispose();
  }

  RoutineStep get _currentStep => widget.routine.steps[_currentStepIndex];

  RoutineStep? get _nextStep {
    if (_currentStepIndex + 1 < widget.routine.steps.length) {
      return widget.routine.steps[_currentStepIndex + 1];
    }
    if (_currentRound < widget.routine.rounds) {
      return widget.routine.steps.first;
    }
    return null;
  }

  int get _elapsedTotalSeconds {
    final completedRoundsSeconds =
        (_currentRound - 1) * widget.routine.singleRoundSeconds;
    int completedStepsInCurrentRound = 0;
    for (int i = 0; i < _currentStepIndex; i++) {
      completedStepsInCurrentRound += widget.routine.steps[i].durationSeconds;
    }
    final elapsedInCurrentStep =
        _currentStep.durationSeconds - _stepSecondsLeft;
    return completedRoundsSeconds +
        completedStepsInCurrentRound +
        elapsedInCurrentStep;
  }

  int get _remainingTotalSeconds =>
      (widget.routine.totalDurationSeconds - _elapsedTotalSeconds)
          .clamp(0, widget.routine.totalDurationSeconds);

  void _startWorkout({bool announceCurrent = false}) {
    if (_isFinished) {
      _resetWorkout(autoStart: true);
      return;
    }

    setState(() {
      _isRunning = true;
      _lastTickTime = DateTime.now();
    });

    if (announceCurrent) {
      SoundService.instance.announceStepStart(
        _currentStep,
        _soundMode,
        currentRound: _currentRound,
        totalRounds: widget.routine.rounds,
        isFirstStepOfNewRound: _currentStepIndex == 0,
      );
    }

    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!_isRunning || _lastTickTime == null) return;
      final now = DateTime.now();
      final diffSecs = now.difference(_lastTickTime!).inSeconds;
      if (diffSecs >= 1) {
        _lastTickTime = _lastTickTime!.add(Duration(seconds: diffSecs));
        for (int i = 0; i < diffSecs; i++) {
          _onOneSecondElapsed();
          if (_isFinished) break;
        }
      }
    });
  }

  void _pauseWorkout() {
    _ticker?.cancel();
    SoundService.instance.stopAll();
    setState(() {
      _isRunning = false;
      _lastTickTime = null;
    });
  }

  void _togglePlayPause() {
    if (_isRunning) {
      _pauseWorkout();
    } else {
      _startWorkout(
        announceCurrent: _stepSecondsLeft == _currentStep.durationSeconds,
      );
    }
  }

  void _onOneSecondElapsed() {
    _gpsTracker.onOneSecondTick(_elapsedTotalSeconds + 1);

    if (_stepSecondsLeft > 1) {
      setState(() {
        _stepSecondsLeft--;
      });

      if (_preAlertEnabled && _stepSecondsLeft == 10 && _nextStep != null) {
        SoundService.instance.announceUpcomingStep(
          _nextStep!,
          _soundMode,
          10,
        );
      } else if (_stepSecondsLeft <= 3 && _stepSecondsLeft >= 1) {
        SoundService.instance.playCountdownTick(_stepSecondsLeft, _soundMode);
      }
    } else {
      _advanceToNextStep();
    }
  }

  void _advanceToNextStep() {
    if (_currentStepIndex + 1 < widget.routine.steps.length) {
      setState(() {
        _currentStepIndex++;
        _stepSecondsLeft = _currentStep.durationSeconds;
        _lastTickTime = DateTime.now();
      });
      _gpsTracker.startNewSegment(step: _currentStep, round: _currentRound);
      SoundService.instance.announceStepStart(
        _currentStep,
        _soundMode,
        currentRound: _currentRound,
        totalRounds: widget.routine.rounds,
        isFirstStepOfNewRound: false,
      );
    } else if (_currentRound < widget.routine.rounds) {
      setState(() {
        _currentRound++;
        _currentStepIndex = 0;
        _stepSecondsLeft = _currentStep.durationSeconds;
        _lastTickTime = DateTime.now();
      });
      _gpsTracker.startNewSegment(step: _currentStep, round: _currentRound);
      SoundService.instance.announceStepStart(
        _currentStep,
        _soundMode,
        currentRound: _currentRound,
        totalRounds: widget.routine.rounds,
        isFirstStepOfNewRound: true,
      );
    } else {
      _completeAndSaveWorkout(completedFully: true);
    }
  }

  Future<void> _completeAndSaveWorkout({required bool completedFully}) async {
    _ticker?.cancel();
    final session = _gpsTracker.buildCompletedSession(
      routine: widget.routine,
      startedAt: _sessionStartedAt,
      completedFully: completedFully,
    );
    await StorageService.addSession(session);
    if (!mounted) return;
    setState(() {
      _stepSecondsLeft = 0;
      _isRunning = false;
      _isFinished = true;
      _savedSession = session;
    });
    if (completedFully) {
      SoundService.instance.announceWorkoutFinished(_soundMode);
    }
  }

  void _skipPrevious() {
    if (_currentStep.durationSeconds - _stepSecondsLeft > 3) {
      setState(() {
        _stepSecondsLeft = _currentStep.durationSeconds;
        _lastTickTime = DateTime.now();
      });
    } else if (_currentStepIndex > 0) {
      setState(() {
        _currentStepIndex--;
        _stepSecondsLeft = _currentStep.durationSeconds;
        _isFinished = false;
        _lastTickTime = DateTime.now();
      });
      _gpsTracker.startNewSegment(step: _currentStep, round: _currentRound);
    } else if (_currentRound > 1) {
      setState(() {
        _currentRound--;
        _currentStepIndex = widget.routine.steps.length - 1;
        _stepSecondsLeft = _currentStep.durationSeconds;
        _isFinished = false;
        _lastTickTime = DateTime.now();
      });
      _gpsTracker.startNewSegment(step: _currentStep, round: _currentRound);
    }

    if (_isRunning) {
      SoundService.instance.announceStepStart(
        _currentStep,
        _soundMode,
        currentRound: _currentRound,
        totalRounds: widget.routine.rounds,
      );
    }
  }

  void _skipNext() {
    _advanceToNextStep();
  }

  Future<void> _resetWorkout({bool autoStart = false}) async {
    _ticker?.cancel();
    SoundService.instance.stopAll();
    _sessionStartedAt = DateTime.now();
    await _gpsTracker.startTracking(
      firstStep: widget.routine.steps.first,
      round: 1,
      onUpdate: () {
        if (mounted) setState(() {});
      },
    );
    if (!mounted) return;
    setState(() {
      _currentRound = 1;
      _currentStepIndex = 0;
      _stepSecondsLeft = widget.routine.steps.first.durationSeconds;
      _isFinished = false;
      _isRunning = false;
      _savedSession = null;
      _lastTickTime = null;
    });
    if (autoStart) {
      _startWorkout(announceCurrent: true);
    }
  }

  void _cycleSoundMode() {
    final modes = SoundMode.values;
    final nextIndex = (modes.indexOf(_soundMode) + 1) % modes.length;
    final nextMode = modes[nextIndex];
    setState(() {
      _soundMode = nextMode;
    });
    StorageService.saveSoundMode(nextMode);
    widget.onSoundModeChanged?.call(nextMode);
  }

  String _formatClock(int totalSeconds) {
    final mins = totalSeconds ~/ 60;
    final secs = totalSeconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final step = _currentStep;
    final next = _nextStep;
    final activeColor =
        _isFinished ? const Color(0xFF10B981) : step.type.color;

    final stepProgress = _isFinished
        ? 1.0
        : 1.0 - (_stepSecondsLeft / step.durationSeconds).clamp(0.0, 1.0);

    final totalProgress = widget.routine.totalDurationSeconds > 0
        ? (_elapsedTotalSeconds / widget.routine.totalDurationSeconds)
            .clamp(0.0, 1.0)
        : 0.0;

    final isPreAlertWindow =
        !_isFinished && _stepSecondsLeft <= 10 && _stepSecondsLeft > 0;

    final currentSegDist = _gpsTracker.currentSegment?.distanceMeters ?? 0.0;

    return Scaffold(
      backgroundColor: const Color(0xFF090D16),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.routine.name,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            Text(
              'Vuelta $_currentRound/${widget.routine.rounds} • Bloque ${_currentStepIndex + 1}/${widget.routine.steps.length}',
              style: const TextStyle(fontSize: 12, color: Colors.white60),
            ),
          ],
        ),
        actions: [
          if (!_isFinished && _elapsedTotalSeconds >= 5)
            TextButton.icon(
              onPressed: () => _completeAndSaveWorkout(completedFully: false),
              icon: const Icon(
                Icons.save_alt_rounded,
                size: 16,
                color: Color(0xFF10B981),
              ),
              label: const Text(
                'Finalizar',
                style: TextStyle(
                  color: Color(0xFF10B981),
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionChip(
              avatar: Icon(
                _soundMode.icon,
                size: 15,
                color: const Color(0xFF38BDF8),
              ),
              label: Text(
                _soundMode.label,
                style: const TextStyle(fontSize: 11),
              ),
              onPressed: _cycleSoundMode,
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              child: Column(
                children: [
                  // Overall routine progress bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Transcurrido: ${_formatClock(_elapsedTotalSeconds)}',
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 12,
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(
                            Icons.satellite_alt_rounded,
                            size: 13,
                            color: Color(0xFF10B981),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _gpsTracker.isRealGpsAvailable &&
                                    !_gpsTracker.usedSimulation
                                ? 'GPS Activo'
                                : 'GPS + Telemetría Activa',
                            style: const TextStyle(
                              color: Color(0xFF10B981),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        'Restante: ${_formatClock(_remainingTotalSeconds)}',
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: totalProgress,
                      minHeight: 7,
                      backgroundColor: Colors.white12,
                      valueColor: AlwaysStoppedAnimation<Color>(activeColor),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Live GPS Telemetry Bar (Distancia, Velocidad, Ritmo, Seg. Actual)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _LiveGpsItem(
                          label: 'DISTANCIA TOTAL',
                          value: formatDistance(_gpsTracker.totalDistanceMeters),
                          color: const Color(0xFF10B981),
                        ),
                        _LiveGpsItem(
                          label: 'VELOCIDAD',
                          value:
                              '${_gpsTracker.currentSpeedKmh.toStringAsFixed(1)} km/h',
                          color: const Color(0xFF38BDF8),
                        ),
                        _LiveGpsItem(
                          label: 'RITMO ACTUAL',
                          value:
                              formatPaceFromKmh(_gpsTracker.currentSpeedKmh),
                          color: const Color(0xFFF59E0B),
                        ),
                        _LiveGpsItem(
                          label: 'ESTE BLOQUE',
                          value: formatDistance(currentSegDist),
                          color: activeColor,
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // Main Circular Timer
                  SizedBox(
                    width: 245,
                    height: 245,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 235,
                          height: 235,
                          child: CircularProgressIndicator(
                            value: stepProgress,
                            strokeWidth: 14,
                            backgroundColor:
                                activeColor.withValues(alpha: 0.15),
                            valueColor:
                                AlwaysStoppedAnimation<Color>(activeColor),
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: activeColor.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _isFinished
                                        ? Icons.emoji_events_rounded
                                        : step.type.icon,
                                    color: activeColor,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _isFinished
                                        ? '¡GUARDADO!'
                                        : step.displayName.toUpperCase(),
                                    style: TextStyle(
                                      color: activeColor,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                      letterSpacing: 1.1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _formatClock(_stepSecondsLeft),
                              style: TextStyle(
                                fontSize: 60,
                                fontWeight: FontWeight.w900,
                                height: 1.0,
                                color: isPreAlertWindow
                                    ? const Color(0xFFFBBF24)
                                    : Colors.white,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _isFinished
                                  ? 'Sesión guardada en Historial'
                                  : _isRunning
                                      ? step.type.beepDescription
                                      : 'EN PAUSA',
                              style: TextStyle(
                                color: _isRunning
                                    ? Colors.white60
                                    : Colors.amberAccent,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // If finished: button to open GPS Map & Split Table immediately!
                  if (_isFinished && _savedSession != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF0284C7),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: () {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => SessionDetailScreen(
                                  session: _savedSession!,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.map_rounded),
                          label: const Text(
                            'VER MAPA GPS, VELOCIDADES Y TABLA DE SEGMENTOS',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    // Upcoming Activity Banner ("Qué viene después")
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isPreAlertWindow
                            ? const Color(0xFFF59E0B).withValues(alpha: 0.18)
                            : const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isPreAlertWindow
                              ? const Color(0xFFFBBF24)
                              : Colors.white12,
                          width: isPreAlertWindow ? 2 : 1,
                        ),
                      ),
                      child: next == null
                          ? const Row(
                              children: [
                                Icon(
                                  Icons.flag_rounded,
                                  color: Color(0xFF10B981),
                                  size: 26,
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    '¡Último bloque! Al terminar se guardará el mapa GPS.',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor:
                                      next.type.color.withValues(alpha: 0.2),
                                  foregroundColor: next.type.color,
                                  child: Icon(next.type.icon),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isPreAlertWindow
                                            ? '⚠️ PREPARATE — EN $_stepSecondsLeft SEG VIENE:'
                                            : 'PRÓXIMA ACTIVIDAD:',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.9,
                                          color: isPreAlertWindow
                                              ? const Color(0xFFFBBF24)
                                              : Colors.white54,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${next.displayName} • ${next.formattedDuration}',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Escuchar aviso',
                                  onPressed: () => SoundService.instance
                                      .announceStepStart(next, _soundMode),
                                  icon: const Icon(
                                    Icons.volume_up_rounded,
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                    ),

                  const SizedBox(height: 16),

                  // Playback Controls
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton.filledTonal(
                        tooltip: 'Reiniciar rutina',
                        iconSize: 24,
                        onPressed: () => _resetWorkout(autoStart: false),
                        icon: const Icon(Icons.replay_rounded),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Actividad anterior',
                        iconSize: 28,
                        onPressed: _skipPrevious,
                        icon: const Icon(Icons.skip_previous_rounded),
                      ),
                      SizedBox(
                        width: 76,
                        height: 76,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: activeColor,
                            foregroundColor: Colors.white,
                            shape: const CircleBorder(),
                          ),
                          onPressed: _togglePlayPause,
                          child: Icon(
                            _isFinished
                                ? Icons.replay_rounded
                                : _isRunning
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                            size: 40,
                          ),
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Saltar a siguiente actividad',
                        iconSize: 28,
                        onPressed: _isFinished ? null : _skipNext,
                        icon: const Icon(Icons.skip_next_rounded),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Modo bolsillo (Bloquear pantalla)',
                        iconSize: 24,
                        onPressed: () => setState(() => _pocketLock = true),
                        icon: const Icon(Icons.lock_outline_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),

          // Pocket Lock Overlay
          if (_pocketLock)
            Positioned.fill(
              child: GestureDetector(
                onLongPress: () => setState(() => _pocketLock = false),
                child: Container(
                  color: Colors.black.withValues(alpha: 0.94),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.lock_rounded,
                        size: 56,
                        color: Colors.white54,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _formatClock(_stepSecondsLeft),
                        style: TextStyle(
                          fontSize: 64,
                          fontWeight: FontWeight.bold,
                          color: activeColor.withValues(alpha: 0.8),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${step.displayName} • ${formatDistance(_gpsTracker.totalDistanceMeters)}',
                        style: const TextStyle(
                          fontSize: 20,
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 36),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white24),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: const Text(
                          'Mantené presionada la pantalla para desbloquear',
                          style: TextStyle(color: Colors.white60, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LiveGpsItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _LiveGpsItem({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            color: Colors.white54,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      ],
    );
  }
}
