import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Languages voice typing offers (like the web: English or বাংলা).
enum VoiceLang {
  en('en', 'English', 'en_US'),
  bn('bn', 'বাংলা', 'bn_BD');

  final String code;
  final String label;

  /// What the recogniser is asked for (the web uses en-US / bn-BD).
  final String localeId;
  const VoiceLang(this.code, this.label, this.localeId);
}

/// Voice typing for a text box, with the phone's own speech recogniser.
/// Words appear in the box as they're recognised; the user reviews them and
/// sends. Mirrors the web's useSpeechInput:
/// - [start] keeps the box's text and adds what it hears after it;
/// - it keeps listening through short pauses and stops after [silence]
///   with nothing heard, or when [stop] is called;
/// - [level] (0–1) is the live loudness, for a ring or waveform;
/// - [error] is a sentence to show, cleared on the next start.
class VoiceTyping extends ChangeNotifier {
  VoiceTyping({required this.onText});

  /// Gets the box's text before voice started plus everything heard so far.
  final ValueChanged<String> onText;

  static const silence = Duration(seconds: 7);
  static const _langKey = 'nj-voice-lang';

  // One recogniser for the app: initialise once, reuse.
  static final SpeechToText _stt = SpeechToText();
  static bool _ready = false;

  bool _listening = false;
  bool get listening => _listening;

  double _level = 0;
  double get level => _level;

  String? _error;
  String? get error => _error;

  VoiceLang _lang = VoiceLang.en;
  VoiceLang get lang => _lang;

  bool _disposed = false;
  bool _userStopped = false;
  bool _heardAny = false; // since the mic was tapped
  String _base = '';
  String _heard = '';
  DateTime _lastHeard = DateTime.now();

  /// Loads the saved language (else the phone's, if it's Bangla).
  Future<void> loadLang() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_langKey);
      final phoneBn =
          PlatformDispatcher.instance.locale.languageCode.toLowerCase() == 'bn';
      _lang = saved == 'bn' || (saved == null && phoneBn)
          ? VoiceLang.bn
          : VoiceLang.en;
      _notify();
    } catch (_) {}
  }

  Future<void> setLang(VoiceLang lang) async {
    if (lang == _lang) return;
    _lang = lang;
    _notify();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_langKey, lang.code);
    } catch (_) {}
    // Switching mid-sentence restarts in the new language.
    if (_listening) {
      _base = _join(_base, _heard);
      _heard = '';
      await _stt.cancel();
      await _listen();
    }
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
    _notify();
  }

  /// Starts listening; [current] is what's already in the box.
  Future<void> start(String current) async {
    if (_listening) return;
    _error = null;
    _userStopped = false;
    _heardAny = false;
    _base = current.trimRight();
    _heard = '';
    _lastHeard = DateTime.now();

    if (!_ready) {
      try {
        // Asks for the microphone the first time.
        _ready = await _stt.initialize(
          onError: _onError,
          onStatus: _onStatus,
        );
      } catch (_) {
        _ready = false;
      }
      if (!_ready) {
        _fail("Voice typing isn't available. Allow the microphone for "
            'NidusJob in your phone settings, then try again.');
        return;
      }
    }
    _active = this;
    await _listen();
  }

  Future<void> stop() async {
    _userStopped = true;
    if (_listening) await _stt.stop();
    _end();
  }

  // ── internals ─────────────────────────────────────────────────────────

  // The recogniser's listeners are set once (at initialise), so they talk
  // to whichever box is listening now.
  static VoiceTyping? _active;

  // The language is asked for directly, not checked against the plugin's
  // locales(): on Android 13+ that lists only the offline languages (often
  // just English), though the online recogniser does বাংলা fine. A phone
  // that really can't answers error_language_not_supported (see _onError).
  Future<void> _listen() async {
    _listening = true;
    _notify();
    try {
      await _stt.listen(
        onResult: (r) {
          if (_active != this) return;
          final words = r.recognizedWords.trim();
          if (words.isEmpty) return;
          _heard = words;
          _heardAny = true;
          _lastHeard = DateTime.now();
          onText(_join(_base, _heard));
        },
        onSoundLevelChange: (db) {
          if (_active != this) return;
          // Android reports roughly -2…10 dB.
          _level = ((db + 2) / 12).clamp(0.0, 1.0);
          _notify();
        },
        listenOptions: SpeechListenOptions(
          localeId: _lang.localeId,
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
          pauseFor: silence,
          listenFor: const Duration(minutes: 2),
        ),
      );
    } catch (_) {
      _fail('Voice typing stopped. Tap the mic to try again.');
    }
  }

  static void _onStatus(String status) {
    final v = _active;
    if (v == null || v._disposed) return;
    if (status == SpeechToText.doneStatus ||
        status == SpeechToText.notListeningStatus) {
      v._sessionEnded();
    }
  }

  static void _onError(SpeechRecognitionError e) {
    final v = _active;
    if (v == null || v._disposed) return;
    switch (e.errorMsg) {
      // Silence or nothing understood: end quietly if it was a long pause,
      // or say so if nothing was heard at all.
      case 'error_no_match':
      case 'error_speech_timeout':
        if (!v._heardAny) {
          v._fail("I didn't hear anything. Tap the mic and try again.");
        } else {
          v._sessionEnded();
        }
      case 'error_permission':
      case 'error_insufficient_permissions':
        v._fail('Microphone blocked. Allow it for NidusJob in your phone '
            'settings, then try again.');
      case 'error_network':
      case 'error_network_timeout':
      case 'error_server':
      case 'error_server_disconnected':
        v._fail('Voice typing needs an internet connection.');
      case 'error_language_not_supported':
      case 'error_language_unavailable':
        v._fail(v._lang == VoiceLang.bn
            ? "This phone can't do voice typing in বাংলা. Try English."
            : "This phone can't do voice typing in English right now.");
      case 'error_busy':
        v._fail('The microphone is busy. Try again in a moment.');
      default:
        if (e.permanent) {
          v._fail('Voice typing stopped. Tap the mic to try again.');
        }
    }
  }

  /// The phone's recogniser ends a session at a pause. Keep going (a new
  /// session after the words so far) until [silence] passes with nothing
  /// heard, like the web.
  Future<void> _sessionEnded() async {
    // An error and a "done" status can both report the same ending.
    if (!_listening || _disposed || _restarting) return;
    final quietFor = DateTime.now().difference(_lastHeard);
    if (_userStopped || _heard.isEmpty || quietFor >= silence) {
      _end();
      return;
    }
    _restarting = true;
    try {
      _base = _join(_base, _heard);
      _heard = '';
      await Future<void>.delayed(const Duration(milliseconds: 150));
      if (_listening && !_userStopped && !_disposed) await _listen();
    } finally {
      _restarting = false;
    }
  }

  bool _restarting = false;

  void _fail(String message) {
    _error = message;
    _end();
  }

  void _end() {
    _listening = false;
    _level = 0;
    _notify();
  }

  static String _join(String a, String b) {
    if (a.isEmpty) return b;
    if (b.isEmpty) return a;
    return '$a $b';
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    if (_active == this) {
      _active = null;
      if (_listening) _stt.cancel();
    }
    super.dispose();
  }
}
