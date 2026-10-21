import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import '../core/theme.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onFinished;

  const SplashScreen({
    super.key,
    required this.onFinished,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late final VideoPlayerController _controller;
  Timer? _fallbackTimer;
  bool _initialized = false;
  bool _finished = false;

  @override
  void initState() {
    super.initState();

    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: const [],
    );

    _controller = VideoPlayerController.asset(
      'assets/video/splash_monaco.mp4',
    );

    _controller.addListener(_handleVideoProgress);
    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    try {
      await _controller.initialize();
      await _controller.setLooping(false);
      await _controller.setVolume(0);

      if (!mounted) return;

      setState(() => _initialized = true);
      await _controller.play();

      // Safety fallback slightly after the real Figma timeline duration.
      _fallbackTimer = Timer(
        const Duration(seconds: 9),
        _finish,
      );
    } catch (_) {
      // If the device cannot decode the video, avoid trapping the user
      // on the splash forever.
      _fallbackTimer = Timer(
        const Duration(milliseconds: 900),
        _finish,
      );
    }
  }

  void _handleVideoProgress() {
    if (!_controller.value.isInitialized || _finished) return;

    final duration = _controller.value.duration;
    final position = _controller.value.position;

    if (duration > Duration.zero &&
        position >= duration - const Duration(milliseconds: 80)) {
      _finish();
    }
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    _fallbackTimer?.cancel();

    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );

    widget.onFinished();
  }

  @override
  void dispose() {
    _fallbackTimer?.cancel();
    _controller.removeListener(_handleVideoProgress);
    _controller.dispose();

    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SizedBox.expand(
        child: _initialized
            ? FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: _controller.value.size.width,
                  height: _controller.value.size.height,
                  child: VideoPlayer(_controller),
                ),
              )
            : const ColoredBox(
                color: AppColors.bg,
              ),
      ),
    );
  }
}
