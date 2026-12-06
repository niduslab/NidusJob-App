import 'dart:async';

import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/services/voice/voice_typing.dart';

/// Round mic key (44px) next to send. Teal while listening, with a ring that
/// swells with the voice. Tap to start, tap again to stop.
class VoiceMicButton extends StatelessWidget {
  final VoiceTyping voice;

  /// False while sending / uploading / out of messages.
  final bool enabled;

  /// Starts listening (usually `voice.start(controller.text)`).
  final VoidCallback onStart;

  const VoiceMicButton({
    super.key,
    required this.voice,
    required this.enabled,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return ListenableBuilder(
      listenable: voice,
      builder: (context, _) {
        final on = voice.listening;
        final canTap = on || enabled;
        return Semantics(
          button: true,
          toggled: on,
          label: on ? 'Stop listening' : 'Speak to Nijo',
          excludeSemantics: true,
          child: Tooltip(
            message: on
                ? 'Stop listening'
                : 'Speak instead of typing (English or বাংলা)',
            child: SizedBox(
              width: 44,
              height: 44,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  if (on && !reduceMotion)
                    AnimatedScale(
                      scale: 1 + (voice.level * 0.45).clamp(0.0, 0.35),
                      duration: const Duration(milliseconds: 90),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.brand600.withValues(alpha: 0.22),
                        ),
                      ),
                    ),
                  Material(
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    color: on ? AppColors.brand700 : AppColors.sunken,
                    child: InkWell(
                      onTap: !canTap
                          ? null
                          : () => on ? voice.stop() : onStart(),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          on ? Icons.stop_rounded : Icons.mic_none_rounded,
                          size: 22,
                          color: on
                              ? AppColors.surface
                              : canTap
                                  ? AppColors.brand950
                                  : AppColors.subtle,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// While listening: five bars following the voice, "Listening…", and the
/// English / বাংলা switch. Shows a voice error for a few seconds instead.
/// Nothing (zero height) otherwise.
class VoiceStatusBar extends StatefulWidget {
  final VoiceTyping voice;

  /// Whether the box has text (changes the hint).
  final bool hasText;

  final EdgeInsetsGeometry padding;

  /// Shown while listening with an empty box.
  final String emptyHint;

  const VoiceStatusBar({
    super.key,
    required this.voice,
    required this.hasText,
    this.emptyHint = 'Listening… say what you need',
    this.padding = const EdgeInsets.fromLTRB(
        AppSpacing.s12, 0, AppSpacing.s4, AppSpacing.s8),
  });

  @override
  State<VoiceStatusBar> createState() => _VoiceStatusBarState();
}

class _VoiceStatusBarState extends State<VoiceStatusBar> {
  Timer? _errorTimer;
  String? _shownError;

  @override
  void initState() {
    super.initState();
    widget.voice.addListener(_onVoice);
  }

  @override
  void didUpdateWidget(covariant VoiceStatusBar old) {
    super.didUpdateWidget(old);
    if (old.voice != widget.voice) {
      old.voice.removeListener(_onVoice);
      widget.voice.addListener(_onVoice);
    }
  }

  // An error shows for six seconds, then clears itself.
  void _onVoice() {
    final error = widget.voice.error;
    if (error != null && error != _shownError) {
      _errorTimer?.cancel();
      _errorTimer = Timer(const Duration(seconds: 6), widget.voice.clearError);
    }
    _shownError = error;
  }

  @override
  void dispose() {
    _errorTimer?.cancel();
    widget.voice.removeListener(_onVoice);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.voice,
      builder: (context, _) {
        final v = widget.voice;
        final Widget? content = v.error != null
            ? Text(v.error!,
                style: AppText.caption.copyWith(color: AppColors.errorText))
            : v.listening
                ? Row(
                    children: [
                      _Bars(level: v.level),
                      const SizedBox(width: AppSpacing.s8),
                      Expanded(
                        child: Text(
                          widget.hasText
                              ? 'Listening'
                              : widget.emptyHint,
                          style: AppText.caption.copyWith(
                              color: AppColors.brand700,
                              fontWeight: FontWeight.w600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      _LangSwitch(voice: v),
                    ],
                  )
                : null;
        return AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: content == null
              ? const SizedBox(width: double.infinity)
              : Semantics(
                  liveRegion: true,
                  child: Padding(padding: widget.padding, child: content),
                ),
        );
      },
    );
  }
}

class _Bars extends StatelessWidget {
  final double level;
  const _Bars({required this.level});

  static const _weights = [0.55, 0.85, 1.0, 0.85, 0.55];

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: 18,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final w in _weights)
              AnimatedContainer(
                duration: const Duration(milliseconds: 90),
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                width: 3,
                height: 4 + (level * 30 * w).clamp(0.0, 14.0),
                decoration: BoxDecoration(
                  color: AppColors.brand600,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// English / বাংলা pill switch (the language the user speaks).
class _LangSwitch extends StatelessWidget {
  final VoiceTyping voice;
  const _LangSwitch({required this.voice});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Language you speak',
      container: true,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: AppColors.sunken,
          borderRadius: AppRadius.fullAll,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final lang in VoiceLang.values)
              Semantics(
                inMutuallyExclusiveGroup: true,
                checked: voice.lang == lang,
                button: true,
                label: lang.label,
                excludeSemantics: true,
                child: InkWell(
                  onTap: () => voice.setLang(lang),
                  borderRadius: AppRadius.fullAll,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 32),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s12),
                    decoration: BoxDecoration(
                      color: voice.lang == lang
                          ? AppColors.surface
                          : Colors.transparent,
                      borderRadius: AppRadius.fullAll,
                      boxShadow: voice.lang == lang ? AppShadows.card : null,
                    ),
                    child: Text(
                      lang.label,
                      style: AppText.caption.copyWith(
                        fontWeight: FontWeight.w600,
                        color: voice.lang == lang
                            ? AppColors.brand950
                            : AppColors.muted,
                      ),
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
