import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/assets/game_assets.dart';
import '../../../core/theme/app_theme.dart';
import '../../widgets/tactical_ui.dart';

class BootScreen extends StatefulWidget {
  const BootScreen({super.key});

  @override
  State<BootScreen> createState() => _BootScreenState();
}

class _BootScreenState extends State<BootScreen> {
  int _loadedAssets = 0;
  Object? _loadError;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAssets());
  }

  Future<void> _loadAssets() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _loadError = null;
      _loadedAssets = 0;
    });

    try {
      final assets = await AssetManifest.loadFromAssetBundle(rootBundle);
      for (final asset in GameAssets.bootAssets) {
        if (!assets.listAssets().contains(asset)) {
          throw FlutterError('El recurso "$asset" no está declarado.');
        }
        if (!mounted) return;
        setState(() => _loadedAssets++);
      }

      await Future<void>.delayed(const Duration(milliseconds: 450));
      if (mounted) context.go('/');
    } catch (error) {
      if (mounted) setState(() => _loadError = error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = _loadedAssets / GameAssets.bootAssets.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: TacticalBackdrop(
        assetPath: GameAssets.lobby,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: TacticalPanel(
                  accent: AppColors.neonMagenta,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 30,
                    vertical: 24,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.graphic_eq,
                        color: AppColors.neonCyan,
                        size: 38,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'BEAT FIRE',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 4,
                          height: 1,
                        ),
                      ),
                      const Text(
                        'ROYALE',
                        style: TextStyle(
                          color: AppColors.neonAmber,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 7,
                        ),
                      ),
                      const SizedBox(height: 18),
                      LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        color: AppColors.neonCyan,
                        backgroundColor: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _loadError == null
                            ? 'VERIFICANDO RECURSOS  ${_loadedAssets.toString().padLeft(2, '0')}/${GameAssets.bootAssets.length}'
                            : 'NO SE PUDIERON CARGAR LOS RECURSOS',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                      if (_loadError case final error?) ...[
                        const SizedBox(height: 8),
                        Text(
                          '$error',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.neonMagenta,
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TacticalButton(
                          label: 'Reintentar',
                          icon: Icons.refresh,
                          accent: AppColors.neonMagenta,
                          compact: true,
                          onPressed: _isLoading ? null : _loadAssets,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
