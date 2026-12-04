import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_3d_controller/flutter_3d_controller.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/avatar_loadout.dart';

class Avatar3DView extends StatefulWidget {
  final AvatarLoadout loadout;
  final double height;
  final AvatarActionState action;
  final bool showFrame;
  final bool thirdPerson;
  final double heading;

  const Avatar3DView({
    super.key,
    required this.loadout,
    this.height = 280,
    this.action = AvatarActionState.idle,
    this.showFrame = true,
    this.thirdPerson = false,
    this.heading = 0,
  });

  @override
  State<Avatar3DView> createState() => _Avatar3DViewState();
}

class _Avatar3DViewState extends State<Avatar3DView>
    with SingleTickerProviderStateMixin {
  late final Flutter3DController _controller;
  late final AnimationController _fallbackMotion;
  late Future<void> _modelAssetCheck;
  Timer? _viewerMountTimeout;
  List<String> _availableAnimations = [];
  double _viewerProgress = 0;
  double? _lastCameraHeading;
  bool _viewerLoaded = false;
  String? _loadoutMessage;
  String? _viewerMessage;

  @override
  void initState() {
    super.initState();
    _controller = Flutter3DController();
    _fallbackMotion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _modelAssetCheck = _checkModelAsset(widget.loadout.baseModelAsset);
    _startViewerMountTimeout();
  }

  void _startViewerMountTimeout() {
    _viewerMountTimeout?.cancel();
    _viewerMountTimeout = Timer(const Duration(seconds: 20), () {
      if (mounted && !_viewerLoaded) {
        setState(
          () => _viewerMessage = 'El visor 3D tarda demasiado. Comprueba el modelo y el tráfico local de WebView.',
        );
      }
    });
  }

  @override
  void didUpdateWidget(covariant Avatar3DView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loadout.baseModelAsset != widget.loadout.baseModelAsset) {
      _modelAssetCheck = _checkModelAsset(widget.loadout.baseModelAsset);
      _viewerLoaded = false;
      _viewerProgress = 0;
      _availableAnimations = [];
      _loadoutMessage = null;
      _viewerMessage = null;
      _startViewerMountTimeout();
    } else if (oldWidget.loadout.outfitId != widget.loadout.outfitId ||
        oldWidget.loadout.accessoryId != widget.loadout.accessoryId ||
        oldWidget.loadout.idleAnimation != widget.loadout.idleAnimation) {
      _syncLoadout();
    }
    if (oldWidget.action != widget.action) _syncAction();
    if (oldWidget.heading != widget.heading ||
        oldWidget.thirdPerson != widget.thirdPerson) {
      _syncCamera();
    }
  }

  Future<void> _checkModelAsset(String assetPath) async {
    try {
      final assets = await AssetManifest.loadFromAssetBundle(rootBundle);
      if (!assets.listAssets().contains(assetPath)) {
        throw FlutterError('El modelo "$assetPath" no está declarado.');
      }
    } on FlutterError catch (error) {
      _viewerMountTimeout?.cancel();
      throw FlutterError('No se pudo cargar el modelo 3D "$assetPath": $error');
    }
  }

  Future<void> _syncLoadout() async {
    if (!_controller.onModelLoaded.value) return;

    try {
      final availableTextures = await _controller.getAvailableTextures();
      final availableAnimations = await _controller.getAvailableAnimations();
      if (!mounted) return;

      final selectedTextures = [
        widget.loadout.outfitId,
        if (widget.loadout.accessoryId != 'none') widget.loadout.accessoryId,
      ];
      final missingTextures = selectedTextures
          .where((texture) => !availableTextures.contains(texture))
          .toList();

      for (final texture in selectedTextures) {
        if (availableTextures.contains(texture)) {
          _controller.setTexture(textureName: texture);
        }
      }

      final animationAvailable = availableAnimations.contains(
        widget.loadout.idleAnimation,
      );
      _availableAnimations = availableAnimations;
      final messages = <String>[
        if (missingTextures.isNotEmpty) 'El GLB no tiene materiales intercambiables; las prendas son previews.',
        if (availableAnimations.isEmpty) 'El GLB no incluye clips; los estados usan movimiento visual procedural.',
        if (availableAnimations.isNotEmpty && !animationAvailable)
          'Animación idle no incluida: ${widget.loadout.idleAnimation}',
      ];
      setState(() {
        _loadoutMessage = messages.isEmpty ? null : messages.join(' ');
      });
      _syncCamera();
      _syncAction();
    } catch (error) {
      if (mounted) {
        setState(
          () => _viewerMessage = 'No se pudieron aplicar opciones 3D: $error',
        );
      }
    }
  }

  Future<void> _syncAction() async {
    if (!_controller.onModelLoaded.value) return;
    try {
      final animation = _animationForAction();
      if (animation != null) {
        _fallbackMotion.stop();
        _controller.playAnimation(
          animationName: animation,
          loopCount: widget.action == AvatarActionState.running ? 0 : 1,
        );
        if (mounted) setState(() => _viewerMessage = _loadoutMessage);
        return;
      }

      _controller.stopAnimation();
      switch (widget.action) {
        case AvatarActionState.running:
          _fallbackMotion.stop();
          _fallbackMotion.duration = const Duration(milliseconds: 320);
          _fallbackMotion.repeat(reverse: true);
        case AvatarActionState.jumping:
          _fallbackMotion.stop();
          _fallbackMotion.duration = const Duration(milliseconds: 520);
          _fallbackMotion.forward(from: 0).then((_) {
            if (mounted) _fallbackMotion.reverse();
          });
        case AvatarActionState.firing:
          _fallbackMotion.stop();
          _fallbackMotion.duration = const Duration(milliseconds: 240);
          _fallbackMotion.forward(from: 0).then((_) {
            if (mounted) _fallbackMotion.reverse();
          });
        case AvatarActionState.idle:
          _fallbackMotion.stop();
          _fallbackMotion.duration = const Duration(milliseconds: 1300);
          _fallbackMotion.repeat(reverse: true);
        case AvatarActionState.crouching:
          _fallbackMotion.stop();
          _fallbackMotion.duration = const Duration(milliseconds: 1100);
          _fallbackMotion.repeat(reverse: true);
      }
      if (mounted) {
        setState(() {
          _viewerMessage =
              _loadoutMessage ??
              'Clip ${widget.action.name} ausente; fallback visual activo.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _viewerMessage = 'No se pudo aplicar estado 3D: $error');
      }
    }
  }

  void _syncCamera() {
    if (!widget.thirdPerson || !_controller.onModelLoaded.value) return;
    if (_lastCameraHeading != null &&
        (widget.heading - _lastCameraHeading!).abs() < 0.08) {
      return;
    }
    _controller.setCameraTarget(0, 0, 0);
    _controller.setCameraOrbit(
      (180 - widget.heading * 180 / math.pi) % 360,
      78,
      2.8,
    );
    _lastCameraHeading = widget.heading;
  }

  String? _animationForAction() {
    final candidates = switch (widget.action) {
      AvatarActionState.idle => [widget.loadout.idleAnimation, 'Idle', 'idle'],
      AvatarActionState.running => ['Run', 'Running', 'Walk', 'run'],
      AvatarActionState.jumping => ['Jump', 'Jumping', 'jump'],
      AvatarActionState.crouching => ['Crouch', 'Crouching', 'crouch'],
      AvatarActionState.firing => ['Shoot', 'Shooting', 'Attack', 'shoot'],
    };
    for (final candidate in candidates) {
      for (final animation in _availableAnimations) {
        if (animation.toLowerCase() == candidate.toLowerCase()) {
          return animation;
        }
      }
    }
    return null;
  }

  @override
  void dispose() {
    _viewerMountTimeout?.cancel();
    if (_controller.onModelLoaded.value) _controller.stopAnimation();
    _fallbackMotion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _fallbackMotion,
      builder: (context, child) {
        final phase = _fallbackMotion.value * math.pi * 2;
        final verticalOffset = switch (widget.action) {
          AvatarActionState.running => math.sin(phase) * 2.5,
          AvatarActionState.jumping =>
            -math.sin(_fallbackMotion.value * math.pi) * 24,
          AvatarActionState.firing =>
            -math.sin(_fallbackMotion.value * math.pi) * 2,
          AvatarActionState.crouching => 7 + math.sin(phase) * 0.8,
          AvatarActionState.idle => math.sin(phase) * 1.2,
        };
        final horizontalOffset = widget.action == AvatarActionState.running
            ? math.sin(phase) * 2.2
            : 0.0;
        final lean = widget.action == AvatarActionState.running
            ? math.sin(phase) * 0.035
            : widget.action == AvatarActionState.firing
            ? math.sin(phase) * 0.02
            : 0.0;
        return Transform.rotate(
          angle: lean,
          child: Transform.translate(
            offset: Offset(horizontalOffset, verticalOffset),
            child: Transform.scale(
              scaleX: widget.action == AvatarActionState.running
                  ? 1 + math.cos(phase) * 0.02
                  : 1,
              scaleY: widget.action == AvatarActionState.crouching
                  ? 0.78
                  : widget.action == AvatarActionState.idle
                  ? 1 + math.cos(phase) * 0.008
                  : 1,
              child: child,
            ),
          ),
        );
      },
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(
          color: widget.showFrame
              ? AppColors.surfaceElevated
              : Colors.transparent,
          borderRadius: widget.showFrame ? BorderRadius.circular(20) : null,
          border: widget.showFrame
              ? Border.all(color: AppColors.neonCyan.withValues(alpha: 0.35))
              : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: FutureBuilder<void>(
          future: _modelAssetCheck,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Modelo 3D no disponible.\n${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              );
            }
            if (!snapshot.hasData &&
                snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            return Stack(
              fit: StackFit.expand,
              children: [
                Flutter3DViewer(
                  controller: _controller,
                  src: widget.loadout.baseModelAsset,
                  progressBarColor: AppColors.neonCyan,
                  onProgress: (progress) {
                    if (mounted) {
                      setState(
                        () => _viewerProgress = progress
                            .clamp(0.0, 1.0)
                            .toDouble(),
                      );
                    }
                  },
                  onLoad: (_) {
                    _viewerMountTimeout?.cancel();
                    if (mounted) {
                      setState(() {
                        _viewerLoaded = true;
                        _viewerProgress = 1;
                        _viewerMessage = null;
                      });
                    }
                    unawaited(_syncLoadout());
                    _syncCamera();
                  },
                  onError: (error) {
                    _viewerMountTimeout?.cancel();
                    if (mounted) {
                      setState(() {
                        _viewerLoaded = false;
                        _viewerMessage =
                            'No se pudo renderizar el modelo: $error';
                      });
                    }
                  },
                ),
                if (!_viewerLoaded)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ColoredBox(
                        color: AppColors.background.withValues(alpha: 0.88),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_viewerMessage == null)
                                  CircularProgressIndicator(
                                    value: _viewerProgress > 0
                                        ? _viewerProgress
                                        : null,
                                    color: AppColors.neonCyan,
                                  )
                                else
                                  const Icon(
                                    Icons.view_in_ar,
                                    color: AppColors.neonMagenta,
                                    size: 28,
                                  ),
                                const SizedBox(height: 8),
                                Text(
                                  _viewerMessage ??
                                      'MONTANDO AVATAR 3D  ${(_viewerProgress * 100).round()}%',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (_viewerMessage != null && _viewerLoaded)
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: double.infinity,
                      color: AppColors.background.withValues(alpha: 0.85),
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        _viewerMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
