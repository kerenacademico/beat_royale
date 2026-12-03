import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

class TacticalBackdrop extends StatelessWidget {
  final String assetPath;
  final Widget child;

  const TacticalBackdrop({
    super.key,
    required this.assetPath,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        GameAssetImage(
          assetPath: assetPath,
          fit: BoxFit.cover,
          cacheWidth: 2048,
          fallbackIcon: Icons.graphic_eq,
          fallbackLabel: 'ESCENA NO DISPONIBLE',
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xE6090B10), Color(0x99090B10), Color(0xCC090B10)],
              stops: [0, 0.54, 1],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class TacticalPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color accent;

  const TacticalPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.accent = AppColors.neonCyan,
  });

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: const _CutCornerClipper(cut: 14),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.surface.withValues(alpha: 0.96),
              AppColors.background.withValues(alpha: 0.94),
            ],
          ),
          border: Border.all(color: accent.withValues(alpha: 0.48)),
        ),
        child: child,
      ),
    );
  }
}

class TacticalButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color accent;
  final bool compact;

  const TacticalButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.accent = AppColors.neonAmber,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final shape = BeveledRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: accent.withValues(alpha: 0.9), width: 1.4),
    );

    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                accent.withValues(alpha: onPressed == null ? 0.4 : 0.96),
                accent.withValues(alpha: onPressed == null ? 0.24 : 0.68),
                AppColors.surface,
              ],
            ),
          ),
          child: InkWell(
            onTap: onPressed,
            customBorder: shape,
            child: Container(
              constraints: BoxConstraints(minHeight: compact ? 44 : 58),
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 12 : 22,
                vertical: compact ? 8 : 14,
              ),
              decoration: ShapeDecoration(shape: shape),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: AppColors.textPrimary, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GameAssetImage extends StatelessWidget {
  final String assetPath;
  final BoxFit fit;
  final int? cacheWidth;
  final IconData fallbackIcon;
  final String fallbackLabel;

  const GameAssetImage({
    super.key,
    required this.assetPath,
    this.fit = BoxFit.cover,
    this.cacheWidth,
    this.fallbackIcon = Icons.broken_image_outlined,
    this.fallbackLabel = 'ASSET NO DISPONIBLE',
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetPath,
      fit: fit,
      cacheWidth: cacheWidth,
      errorBuilder: (context, error, stackTrace) {
        return ColoredBox(
          color: AppColors.surface,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(fallbackIcon, color: AppColors.neonCyan, size: 30),
                  const SizedBox(height: 4),
                  Text(
                    fallbackLabel,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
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

class _CutCornerClipper extends CustomClipper<Path> {
  final double cut;

  const _CutCornerClipper({required this.cut});

  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(cut, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height - cut)
      ..lineTo(size.width - cut, size.height)
      ..lineTo(0, size.height)
      ..lineTo(0, cut)
      ..close();
  }

  @override
  bool shouldReclip(covariant _CutCornerClipper oldClipper) =>
      oldClipper.cut != cut;
}
