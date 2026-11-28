import 'dart:convert';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../models/activity_item.dart';
import '../models/routine.dart';

class ToneSpec {
  final double frequencyHz;
  final int durationMs;
  final int pauseAfterMs;
  final double volume;

  const ToneSpec({
    required this.frequencyHz,
    required this.durationMs,
    this.pauseAfterMs = 0,
    this.volume = 0.85,
  });
}

class SoundService {
  static final SoundService instance = SoundService._internal();
  SoundService._internal();

  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _beepPlayer = AudioPlayer();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      // Configure AudioPlayer context so it mixes with music in headphones (Spotify, etc.)
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: true,
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.assistanceSonification,
            audioFocus: AndroidAudioFocus.gainTransientMayDuck,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: const {
              AVAudioSessionOptions.mixWithOthers,
              AVAudioSessionOptions.duckOthers,
            },
          ),
        ),
      );
      await _beepPlayer.setReleaseMode(ReleaseMode.stop);
    } catch (e) {
      debugPrint('AudioContext init notice: $e');
    }

    try {
      // Configure TTS for Spanish and headphone ducking
      await _tts.setLanguage('es-ES');
      await _tts.setSpeechRate(0.52);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);

      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        await _tts.setSharedInstance(true);
        await _tts.setIosAudioCategory(
          IosTextToSpeechAudioCategory.playback,
          [
            IosTextToSpeechAudioCategoryOptions.mixWithOthers,
            IosTextToSpeechAudioCategoryOptions.duckOthers,
          ],
          IosTextToSpeechAudioMode.voicePrompt,
        );
      }
    } catch (e) {
      debugPrint('TTS init notice: $e');
    }
  }

  /// Updates TTS speech rate (0.3 to 0.8).
  Future<void> setSpeechRate(double rate) async {
    await init();
    try {
      await _tts.setSpeechRate(rate.clamp(0.3, 0.8));
    } catch (e) {
      debugPrint('TTS speech rate error: $e');
    }
  }

  /// Speaks a text message if the current SoundMode includes voice.
  Future<void> speak(String text) async {
    await init();
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (e) {
      debugPrint('TTS speak error: $e');
    }
  }

  /// Stops any active speech or beep.
  Future<void> stopAll() async {
    try {
      await _tts.stop();
      await _beepPlayer.stop();
    } catch (_) {}
  }

  /// Plays a custom audio slot (recorded file, web blob/base64, or TTS phrase).
  Future<void> playAudioSlot(ActivityAudioSlot slot) async {
    await init();
    if (slot.kind == AudioSlotKind.ttsPhrase) {
      await speak(slot.value);
      return;
    }
    try {
      await _tts.stop();
      await _beepPlayer.stop();
      if (slot.value.startsWith('base64:')) {
        final bytes = base64Decode(slot.value.substring(7));
        await _beepPlayer.play(BytesSource(bytes));
      } else if (slot.value.startsWith('blob:') ||
          slot.value.startsWith('http://') ||
          slot.value.startsWith('https://')) {
        await _beepPlayer.play(UrlSource(slot.value));
      } else {
        await _beepPlayer.play(DeviceFileSource(slot.value));
      }
    } catch (e) {
      debugPrint('Custom audio playback error: $e');
    }
  }

  /// Announces the start of a step according to the user's selected SoundMode
  /// and any custom audios assigned to [activity].
  Future<void> announceStepStart(
    RoutineStep step,
    SoundMode mode, {
    ActivityItem? activity,
    int? currentRound,
    int? totalRounds,
    bool isFirstStepOfNewRound = false,
  }) async {
    await init();

    if (activity != null && activity.customAudios.isNotEmpty) {
      final slot = activity.customAudios[
          math.Random().nextInt(activity.customAudios.length)];

      if (slot.kind == AudioSlotKind.file) {
        await playAudioSlot(slot);
        return;
      }

      if (mode == SoundMode.beepsOnly || mode == SoundMode.voiceAndBeeps) {
        await playActivityPattern(step.type);
      }
      if (mode == SoundMode.voiceOnly || mode == SoundMode.voiceAndBeeps) {
        if (mode == SoundMode.voiceAndBeeps) {
          await Future.delayed(const Duration(milliseconds: 400));
        }
        await speak(slot.value);
      }
      return;
    }

    if (mode == SoundMode.beepsOnly || mode == SoundMode.voiceAndBeeps) {
      await playActivityPattern(step.type);
    }

    if (mode == SoundMode.voiceOnly || mode == SoundMode.voiceAndBeeps) {
      if (mode == SoundMode.voiceAndBeeps) {
        // Brief delay so the activity beep finishes cleanly before voice starts
        await Future.delayed(const Duration(milliseconds: 450));
      }
      final roundPrefix = (isFirstStepOfNewRound &&
              currentRound != null &&
              totalRounds != null &&
              totalRounds > 1)
          ? 'Vuelta $currentRound de $totalRounds. '
          : '';
      final message =
          '$roundPrefix¡Vamos! ${step.displayName}, ${step.spokenTarget}.';
      await speak(message);
    }
  }

  /// Pre-alert (e.g. 10 seconds before the current step ends) announcing what comes next.
  Future<void> announceUpcomingStep(
    RoutineStep nextStep,
    SoundMode mode,
    int secondsRemaining,
  ) async {
    await init();

    if (mode == SoundMode.beepsOnly) {
      // Double quick low-high alert followed by the next activity's code
      await _playTones([
        const ToneSpec(frequencyHz: 587.33, durationMs: 90, pauseAfterMs: 60),
        const ToneSpec(frequencyHz: 783.99, durationMs: 90, pauseAfterMs: 120),
      ]);
      return;
    }

    if (mode == SoundMode.voiceAndBeeps) {
      await _playTones([
        const ToneSpec(frequencyHz: 659.25, durationMs: 80, pauseAfterMs: 60),
      ]);
      await Future.delayed(const Duration(milliseconds: 150));
    }

    await speak(
      'En $secondsRemaining segundos: ${nextStep.displayName}, ${nextStep.spokenTarget}.',
    );
  }

  /// Countdown tick for 3, 2, 1 seconds left.
  Future<void> playCountdownTick(int secondsLeft, SoundMode mode) async {
    await init();
    if (mode == SoundMode.voiceOnly) {
      await speak('$secondsLeft');
      return;
    }
    // For voiceAndBeeps and beepsOnly, a crisp countdown beep
    await _playTones([
      const ToneSpec(
        frequencyHz: 740.0,
        durationMs: 110,
        volume: 0.75,
      ),
    ]);
  }

  /// Announces workout completion.
  Future<void> announceWorkoutFinished(SoundMode mode) async {
    await init();
    if (mode == SoundMode.beepsOnly || mode == SoundMode.voiceAndBeeps) {
      // Victory fanfare (C5 - E5 - G5 - C6)
      await _playTones([
        const ToneSpec(frequencyHz: 523.25, durationMs: 120, pauseAfterMs: 40),
        const ToneSpec(frequencyHz: 659.25, durationMs: 120, pauseAfterMs: 40),
        const ToneSpec(frequencyHz: 783.99, durationMs: 120, pauseAfterMs: 40),
        const ToneSpec(frequencyHz: 1046.50, durationMs: 360),
      ]);
    }
    if (mode == SoundMode.voiceOnly || mode == SoundMode.voiceAndBeeps) {
      if (mode == SoundMode.voiceAndBeeps) {
        await Future.delayed(const Duration(milliseconds: 650));
      }
      await speak('¡Entrenamiento completado! Excelente trabajo.');
    }
  }

  /// Plays the specific beep code for an ActivityType:
  /// - Caminata: 1 smooth mid-tone beep (520 Hz)
  /// - Trote: 2 medium energetic beeps (660 Hz)
  /// - Corriendo: 3 fast high-pitched sprint beeps (880 Hz)
  /// - Calentamiento: 2 ascending beeps (440 -> 587 Hz)
  /// - Descanso: 1 long relaxing tone (440 Hz)
  Future<void> playActivityPattern(ActivityType type) async {
    await init();
    switch (type) {
      case ActivityType.walk:
        await _playTones([
          const ToneSpec(frequencyHz: 520.0, durationMs: 280),
        ]);
        break;
      case ActivityType.jog:
        await _playTones([
          const ToneSpec(frequencyHz: 660.0, durationMs: 160, pauseAfterMs: 90),
          const ToneSpec(frequencyHz: 660.0, durationMs: 200),
        ]);
        break;
      case ActivityType.run:
        await _playTones([
          const ToneSpec(frequencyHz: 880.0, durationMs: 110, pauseAfterMs: 65),
          const ToneSpec(frequencyHz: 880.0, durationMs: 110, pauseAfterMs: 65),
          const ToneSpec(frequencyHz: 987.77, durationMs: 220),
        ]);
        break;
      case ActivityType.warmup:
        await _playTones([
          const ToneSpec(frequencyHz: 440.0, durationMs: 140, pauseAfterMs: 60),
          const ToneSpec(frequencyHz: 587.33, durationMs: 200),
        ]);
        break;
      case ActivityType.rest:
        await _playTones([
          const ToneSpec(frequencyHz: 440.0, durationMs: 380),
        ]);
        break;
    }
  }

  Future<void> _playTones(List<ToneSpec> specs) async {
    try {
      final wavBytes = _generateWavBuffer(specs);
      await _beepPlayer.stop();
      await _beepPlayer.play(BytesSource(wavBytes));
    } catch (e) {
      debugPrint('Beep playback error: $e');
    }
  }

  /// Synthesizes a 16-bit PCM mono WAV buffer at 22050 Hz with smooth envelope fade-in/out
  /// so there are zero clicks or pops in the headphones.
  Uint8List _generateWavBuffer(List<ToneSpec> specs, {int sampleRate = 22050}) {
    int totalSamples = 0;
    for (final s in specs) {
      totalSamples += ((s.durationMs + s.pauseAfterMs) * sampleRate) ~/ 1000;
    }

    final int dataByteCount = totalSamples * 2; // 16-bit = 2 bytes per sample
    final int fileSize = 44 + dataByteCount;
    final ByteData buffer = ByteData(fileSize);

    // RIFF header
    _writeAscii(buffer, 0, 'RIFF');
    buffer.setUint32(4, fileSize - 8, Endian.little);
    _writeAscii(buffer, 8, 'WAVE');

    // fmt subchunk
    _writeAscii(buffer, 12, 'fmt ');
    buffer.setUint32(16, 16, Endian.little); // PCM chunk size
    buffer.setUint16(20, 1, Endian.little); // AudioFormat 1 = PCM
    buffer.setUint16(22, 1, Endian.little); // NumChannels = 1 (Mono)
    buffer.setUint32(24, sampleRate, Endian.little);
    buffer.setUint32(28, sampleRate * 2, Endian.little); // ByteRate
    buffer.setUint16(32, 2, Endian.little); // BlockAlign
    buffer.setUint16(34, 16, Endian.little); // BitsPerSample

    // data subchunk
    _writeAscii(buffer, 36, 'data');
    buffer.setUint32(40, dataByteCount, Endian.little);

    int sampleOffset = 0;
    final int fadeSamples = (sampleRate * 0.008).round(); // 8ms anti-click envelope

    for (final spec in specs) {
      final int toneSamples = (spec.durationMs * sampleRate) ~/ 1000;
      final int pauseSamples = (spec.pauseAfterMs * sampleRate) ~/ 1000;

      for (int i = 0; i < toneSamples; i++) {
        double envelope = 1.0;
        if (i < fadeSamples) {
          envelope = i / fadeSamples;
        } else if (i > toneSamples - fadeSamples) {
          envelope = (toneSamples - i) / fadeSamples;
        }

        final double t = i / sampleRate;
        // Pure sine + subtle 2nd harmonic for warm headphone presence
        final double wave = 0.85 * math.sin(2.0 * math.pi * spec.frequencyHz * t) +
            0.15 * math.sin(4.0 * math.pi * spec.frequencyHz * t);
        final int pcmValue =
            (wave * spec.volume * envelope * 32767.0).round().clamp(-32768, 32767);
        buffer.setInt16(44 + sampleOffset * 2, pcmValue, Endian.little);
        sampleOffset++;
      }

      for (int i = 0; i < pauseSamples; i++) {
        buffer.setInt16(44 + sampleOffset * 2, 0, Endian.little);
        sampleOffset++;
      }
    }

    return buffer.buffer.asUint8List();
  }

  void _writeAscii(ByteData data, int offset, String text) {
    for (int i = 0; i < text.length; i++) {
      data.setUint8(offset + i, text.codeUnitAt(i));
    }
  }
}
