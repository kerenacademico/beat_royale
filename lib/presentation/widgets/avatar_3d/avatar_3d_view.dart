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

  const Avatar3DView({
    super.key,
    required this.loadout,
    this.height = 280,
    this.action = AvatarActionState.idle,
  });

  @override
  State<Avatar3DView> createState() => _Avatar3DViewState();
}

class _Avatar3DViewState extends State<Avatar3DView>
    with SingleTickerProviderStateMixin {
  late final Flutter3DController _controller;
  late final AnimationController _fallbackMotion;
  late Future<void> _modelAssetCheck;
  List<String> _availableAnimations = [];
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
  }

  @override
  void didUpdateWidget(covariant Avatar3DView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loadout.baseModelAsset != widget.loadout.baseModelAsset) {
      _modelAssetCheck = _checkModelAsset(widget.loadout.baseModelAsset);
      _availableAnimations = [];
      _loadoutMessage = null;
      _viewerMessage = null;
    } else if (oldWidget.loadout.outfitId != widget.loadout.outfitId ||
        oldWidget.loadout.accessoryId != widget.loadout.accessoryId ||
        oldWidget.loadout.idleAnimation != widget.loadout.idleAnimation) {
      _syncLoadout();
    }
    if (oldWidget.action != widget.action) _syncAction();
  }

  Future<void> _checkModelAsset(String assetPath) async {
    try {
      await rootBundle.load(assetPath);
    } on FlutterError catch (error) {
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
          _fallbackMotion.repeat(reverse: true);
        case AvatarActionState.jumping:
        case AvatarActionState.firing:
          _fallbackMotion.forward(from: 0).then((_) {
            if (mounted) _fallbackMotion.reverse();
          });
        case AvatarActionState.idle:
        case AvatarActionState.crouching:
          _fallbackMotion.stop();
          _fallbackMotion.value = 0;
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
            -math.sin(_fallbackMotion.value * math.pi) * 9,
          AvatarActionState.firing =>
            -math.sin(_fallbackMotion.value * math.pi) * 2,
          AvatarActionState.crouching => 5.0,
          AvatarActionState.idle => 0.0,
        };
        return Transform.translate(
          offset: Offset(0, verticalOffset),
          child: Transform.scale(
            scaleY: widget.action == AvatarActionState.crouching ? 0.86 : 1,
            child: child,
          ),
        );
      },
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.neonCyan.withValues(alpha: 0.35)),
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
                  onLoad: (_) => _syncLoadout(),
                  onError: (error) {
                    if (mounted) {
                      setState(
                        () => _viewerMessage =
                            'No se pudo renderizar el modelo: $error',
                      );
                    }
                  },
                ),
                if (_viewerMessage != null)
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
