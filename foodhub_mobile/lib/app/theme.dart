import 'package:material_ui/material_ui.dart';

/// Bảng màu FoodHub.
class AppColors {
  const AppColors._();

  static const Color primary = Color(0xFFF4592D);
  static const Color primaryDark = Color(0xFFA8310F);
  static const Color primarySoft = Color(0xFFFBDBD1);
  static const Color background = Color(0xFFFCF9F8);
  static const Color surface = Colors.white;
  static const Color field = Color(0xFFF6F3F2);
  static const Color muted = Color(0xFFF0EDED);
  static const Color mutedDark = Color(0xFFEAE7E7);
  static const Color divider = Color(0xFFF0ECEB);
  static const Color text = Color(0xFF1C1B1B);
  static const Color textSecondary = Color(0xFF5B5350);
  static const Color hint = Color(0xFF9C938F);
  static const Color success = Color(0xFFA8F398);
  static const Color onSuccess = Color(0xFF14532D);
  static const Color amberSoft = Color(0xFFFFDDB5);
  static const Color onAmber = Color(0xFF7A4A00);
  static const Color error = Color(0xFFD32F2F);
  static const Color errorSoft = Color(0xFFFDEAEA);
}

class AppTheme {
  const AppTheme._();

  static const double radius = 12;

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(seedColor: AppColors.primary)
        .copyWith(
          primary: AppColors.primary,
          onPrimary: Colors.white,
          surface: AppColors.background,
          onSurface: AppColors.text,
          error: AppColors.error,
        );
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide(color: color),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'BeVietnamPro',
      colorScheme: colorScheme,
      textTheme: const TextTheme(
        bodyLarge: TextStyle(letterSpacing: 0),
        bodyMedium: TextStyle(letterSpacing: 0),
        labelLarge: TextStyle(letterSpacing: 0),
      ),
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.text,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        shape: Border(bottom: BorderSide(color: AppColors.divider)),
        titleTextStyle: TextStyle(
          fontFamily: 'BeVietnamPro',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.text,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.field,
        hintStyle: const TextStyle(color: AppColors.hint, fontSize: 15),
        prefixIconColor: AppColors.textSecondary,
        suffixIconColor: AppColors.textSecondary,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        enabledBorder: border(Colors.transparent),
        focusedBorder: border(AppColors.primary),
        errorBorder: border(AppColors.error),
        focusedErrorBorder: border(AppColors.error),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          elevation: 3,
          shadowColor: AppColors.primary.withValues(alpha: 0.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
          textStyle: const TextStyle(
            fontFamily: 'BeVietnamPro',
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
