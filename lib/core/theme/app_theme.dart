import 'package:material_ui/material_ui.dart';

class AppColors {
  static const background = Color(0xFF090B10);
  static const surface = Color(0xFF121622);
  static const surfaceElevated = Color(0xFF1A2030);
  static const neonCyan = Color(0xFF00F5D4);
  static const neonMagenta = Color(0xFFFF2A85);
  static const neonAmber = Color(0xFFFFB703);
  static const textPrimary = Color(0xFFF5F7FF);
  static const textSecondary = Color(0xFF9AA3C7);
}

class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.neonCyan,
        secondary: AppColors.neonMagenta,
        tertiary: AppColors.neonAmber,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.neonCyan.withValues(alpha: 0.2)),
        ),
      ),
    );
  }
}
