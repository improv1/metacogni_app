import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme.dart';

class LessonTtsControls extends StatefulWidget {
  final String text;
  final Color accentColor;

  const LessonTtsControls({
    super.key,
    required this.text,
    required this.accentColor,
  });

  @override
  State<LessonTtsControls> createState() => _LessonTtsControlsState();
}

class _LessonTtsControlsState extends State<LessonTtsControls> {
  final FlutterTts _tts = FlutterTts();
  bool _ready = false;
  bool _playing = false;
  double _rate = 0.5;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(_rate);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      _tts.setCompletionHandler(() {
        if (mounted) setState(() => _playing = false);
      });
      _tts.setCancelHandler(() {
        if (mounted) setState(() => _playing = false);
      });
      _tts.setErrorHandler((_) {
        if (mounted) setState(() => _playing = false);
      });
      if (mounted) setState(() => _ready = true);
    } catch (_) {
      if (mounted) setState(() => _ready = false);
    }
  }

  Future<void> _play() async {
    if (widget.text.trim().isEmpty) return;
    await _tts.stop();
    setState(() => _playing = true);
    await _tts.speak(widget.text);
  }

  Future<void> _stop() async {
    await _tts.stop();
    if (mounted) setState(() => _playing = false);
  }

  Future<void> _setRate(double r) async {
    setState(() => _rate = r);
    await _tts.setSpeechRate(r);
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: widget.accentColor.withValues(alpha: 0.4)),
        boxShadow: AppShadows.subtle,
      ),
      child: Row(
        children: [
          Icon(
            Icons.record_voice_over,
            color: widget.accentColor,
            size: 20,
          ),
          const SizedBox(width: 10),
          Text(
            'Read aloud',
            style: GoogleFonts.poppins(
              color: AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            icon: Icon(
              _playing ? Icons.stop_circle : Icons.play_circle_fill,
              color: widget.accentColor,
              size: 28,
            ),
            onPressed: _playing ? _stop : _play,
            tooltip: _playing ? 'Stop' : 'Read aloud',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 3,
                thumbShape: const RoundSliderThumbShape(
                  enabledThumbRadius: 6,
                ),
              ),
              child: Slider(
                value: _rate,
                min: 0.2,
                max: 0.9,
                activeColor: widget.accentColor,
                onChanged: _setRate,
              ),
            ),
          ),
          Text(
            '${(_rate * 2).toStringAsFixed(1)}x',
            style: TextStyle(
              color: widget.accentColor,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
