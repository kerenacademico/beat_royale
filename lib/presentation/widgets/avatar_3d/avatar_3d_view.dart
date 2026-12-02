import 'package:flutter/services.dart';
import 'package:flutter_3d_controller/flutter_3d_controller.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/avatar_loadout.dart';

class Avatar3DView extends StatefulWidget {
  final AvatarLoadout loadout;
  final double height;

  const Avatar3DView({super.key, required this.loadout, this.height = 280});

  @override
  State<Avatar3DView> createState() => _Avatar3DViewState();
}

class _Avatar3DViewState extends State<Avatar3DView> {
  late final Flutter3DController _controller;
  late Future<void> _modelAssetCheck;
  String? _viewerMessage;

  @override
  void initState() {
    super.initState();
    _controller = Flutter3DController();
    _modelAssetCheck = _checkModelAsset(widget.loadout.baseModelAsset);
  }

  @override
  void didUpdateWidget(covariant Avatar3DView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loadout.baseModelAsset != widget.loadout.baseModelAsset) {
      _modelAssetCheck = _checkModelAsset(widget.loadout.baseModelAsset);
      _viewerMessage = null;
    } else if (oldWidget.loadout.outfitId != widget.loadout.outfitId ||
        oldWidget.loadout.accessoryId != widget.loadout.accessoryId) {
      _applyLoadout();
    }

    if (oldWidget.loadout.idleAnimation != widget.loadout.idleAnimation &&
        _controller.onModelLoaded.value) {
      _playAnimation(widget.loadout.idleAnimation);
    }
  }

  Future<void> _checkModelAsset(String assetPath) async {
    try {
      await rootBundle.load(assetPath);
    } on FlutterError catch (error) {
      throw FlutterError('No se pudo cargar el modelo 3D "$assetPath": $error');
    }
  }

  Future<void> _applyLoadout() async {
    if (!_controller.onModelLoaded.value) return;

    try {
      final availableTextures = await _controller.getAvailableTextures();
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

      setState(() {
        _viewerMessage = missingTextures.isEmpty
            ? null
            : 'Texturas no incluidas en el modelo: ${missingTextures.join(', ')}';
      });
    } catch (error) {
      if (mounted) {
        setState(
          () => _viewerMessage = 'No se pudo aplicar el atuendo: $error',
        );
      }
    }
  }

  Future<void> _playAnimation(String animation) async {
    try {
      final availableAnimations = await _controller.getAvailableAnimations();
      if (!mounted) return;
      if (!availableAnimations.contains(animation)) {
        setState(() => _viewerMessage = 'Animación no incluida: $animation');
        return;
      }
      _controller.playAnimation(animationName: animation);
    } catch (error) {
      if (mounted) {
        setState(
          () => _viewerMessage = 'No se pudo iniciar la animación: $error',
        );
      }
    }
  }

  @override
  void dispose() {
    if (_controller.onModelLoaded.value) _controller.stopAnimation();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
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
                onLoad: (_) {
                  _applyLoadout();
                  _playAnimation(widget.loadout.idleAnimation);
                },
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
    );
  }
}
