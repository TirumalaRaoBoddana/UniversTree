import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../services/startup_resolver_service.dart';
import '../widgets/network_animation_painter.dart';
import '../widgets/splash_brand_content.dart';

class SplashScreen extends StatefulWidget {
  final StartupResolverService? startupResolver;

  const SplashScreen({
    super.key,
    this.startupResolver,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  StartupResolverService? _startupResolver;
  AnimationController? _timelineController;

  Animation<double>? _logoOpacity;
  Animation<double>? _logoScale;
  Animation<double>? _brandTextOpacity;
  Animation<double>? _brandTextSlide;

  StartupDestination? _resolvedDestination;
  bool _isAuthResolved = false;
  bool _isAnimationComplete = false;
  bool _hasNavigated = false;
  bool _hasError = false;
  bool _showWaitIndicator = false;
  int _activeRunId = 0;

  static const Duration _fullAnimationDuration = Duration(milliseconds: 3800);
  static const Duration _reducedMotionDuration = Duration(milliseconds: 650);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ensureInitialized();
    _startSplashSequence();
  }

  void _ensureInitialized() {
    _startupResolver ??= widget.startupResolver ?? StartupResolverService();
    if (_timelineController != null) return;

    final controller = AnimationController(
      vsync: this,
      duration: _fullAnimationDuration,
    );
    _timelineController = controller;

    _logoOpacity = CurvedAnimation(
      parent: controller,
      curve: const Interval(0.18, 0.38, curve: Curves.easeOutCubic),
    );

    _logoScale = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(
        parent: controller,
        curve: const Interval(0.18, 0.38, curve: Curves.easeOutCubic),
      ),
    );

    _brandTextOpacity = CurvedAnimation(
      parent: controller,
      curve: const Interval(0.54, 0.86, curve: Curves.easeOut),
    );

    _brandTextSlide = CurvedAnimation(
      parent: controller,
      curve: const Interval(0.54, 0.86, curve: Curves.easeOutCubic),
    );

    controller.addStatusListener(_onAnimationStatusChanged);
  }

  @override
  void reassemble() {
    super.reassemble();
    // Safely handles Flutter Hot Reload and re-applies updated intervals
    _ensureInitialized();
    final controller = _timelineController!;
    _brandTextOpacity = CurvedAnimation(
      parent: controller,
      curve: const Interval(0.54, 0.86, curve: Curves.easeOut),
    );
    _brandTextSlide = CurvedAnimation(
      parent: controller,
      curve: const Interval(0.54, 0.86, curve: Curves.easeOutCubic),
    );
    if (!_isAnimationComplete && !controller.isAnimating) {
      controller.forward();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ensureInitialized();
    final controller = _timelineController!;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion && controller.duration != _reducedMotionDuration) {
      controller.duration = _reducedMotionDuration;
      if (controller.isAnimating) {
        controller.forward(from: 0.54);
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_hasNavigated || !mounted) return;
    if (state == AppLifecycleState.resumed) {
      final controller = _timelineController;
      if (!_isAnimationComplete && controller != null && !controller.isAnimating) {
        controller.forward();
      }
      _tryCompleteAndNavigate();
    }
  }

  void _onAnimationStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      _isAnimationComplete = true;
      if (!_isAuthResolved && !_hasError) {
        setState(() => _showWaitIndicator = true);
      }
      _tryCompleteAndNavigate();
    }
  }

  Future<void> _startSplashSequence() async {
    _ensureInitialized();
    final runId = ++_activeRunId;
    setState(() {
      _hasError = false;
      _showWaitIndicator = false;
      _isAuthResolved = false;
    });

    if (!_isAnimationComplete) {
      _timelineController?.forward(from: 0.0);
    }

    try {
      final destination = await _startupResolver!.resolveStartupDestination();
      if (!mounted || runId != _activeRunId) return;

      if (destination == StartupDestination.error) {
        setState(() {
          _hasError = true;
          _showWaitIndicator = false;
        });
        return;
      }

      _resolvedDestination = destination;
      _isAuthResolved = true;
      _tryCompleteAndNavigate();
    } catch (_) {
      if (mounted && runId == _activeRunId) {
        setState(() {
          _hasError = true;
          _showWaitIndicator = false;
        });
      }
    }
  }

  void _tryCompleteAndNavigate() {
    if (!mounted || _hasNavigated || _hasError) return;
    if (_isAnimationComplete && _isAuthResolved && _resolvedDestination != null) {
      _hasNavigated = true;
      _timelineController?.stop();
      final route = StartupResolverService.routeForDestination(_resolvedDestination!);
      context.go(route);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timelineController?.removeStatusListener(_onAnimationStatusChanged);
    _timelineController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _ensureInitialized();
    final controller = _timelineController!;

    return Scaffold(
      backgroundColor: const Color(0xFF04061C),
      body: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          return Stack(
            fit: StackFit.expand,
            children: [
              // 1. Custom-Painted 3D Glassmorphic Emblem Layer
              ExcludeSemantics(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: NetworkAnimationPainter(
                      timelineValue: controller.value,
                      pulsePhase: controller.value,
                    ),
                  ),
                ),
              ),

              // 2. Foreground Brand Typography & Conditional Status Controls
              SplashBrandContent(
                logoOpacity: _logoOpacity?.value ?? 1.0,
                logoScale: _logoScale?.value ?? 1.0,
                brandTextOpacity: _brandTextOpacity?.value ?? 1.0,
                brandTextSlide: _brandTextSlide?.value ?? 1.0,
                showWaitIndicator: _showWaitIndicator,
                hasError: _hasError,
                onRetry: _startSplashSequence,
              ),
            ],
          );
        },
      ),
    );
  }
}