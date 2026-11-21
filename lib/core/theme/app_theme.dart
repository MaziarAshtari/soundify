import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  static const Color primaryDark = Color(0xFF10E896);
  static const Color primaryLight = Color(0xFF059669);
  static const Color secondaryDark = Color(0xFF8B5CF6);
  static const Color secondaryLight = Color(0xFF7C3AED);

  static const Color accentPink = Color(0xFFFF4D79);
  static const Color accentCyan = Color(0xFF06D6F2);

  static const Color darkBg = Color(0xFF06080F);
  static const Color darkSurface = Color(0xFF101524);
  static const Color darkSurfaceHigh = Color(0xFF171F34);
  static const Color darkBorder = Color(0xFF26324D);
  static const Color darkGlass = Color(0xB8101524);

  static const Color lightBg = Color(0xFFF6F8FC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceHigh = Color(0xFFEDF2F8);
  static const Color lightBorder = Color(0xFFD9E2EF);
  static const Color lightGlass = Color(0xD9FFFFFF);

  static const Color danger = Color(0xFFFF4D6D);
  static const Color warning = Color(0xFFF59E0B);
  static const Color success = Color(0xFF10E896);
}

class AppTheme {
  const AppTheme._();

  static const String fontFamily = 'Vazirmatn';

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primaryDark,
      brightness: Brightness.dark,
      primary: AppColors.primaryDark,
      onPrimary: const Color(0xFF031C13),
      secondary: AppColors.secondaryDark,
      onSecondary: Colors.white,
      tertiary: AppColors.accentCyan,
      onTertiary: const Color(0xFF021A20),
      surface: AppColors.darkSurface,
      onSurface: const Color(0xFFF3F6FC),
      error: AppColors.danger,
      onError: Colors.white,
      outline: AppColors.darkBorder,
      outlineVariant: const Color(0xFF1D2740),
    );
    return _buildTheme(
      scheme: scheme,
      scaffoldBg: AppColors.darkBg,
      cardColor: AppColors.darkSurface,
      elevatedSurface: AppColors.darkSurfaceHigh,
      inputFill: AppColors.darkSurfaceHigh.withValues(alpha: 0.78),
      borderColor: AppColors.darkBorder,
      mutedText: const Color(0xFF94A3B8),
    );
  }

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primaryLight,
      brightness: Brightness.light,
      primary: AppColors.primaryLight,
      onPrimary: Colors.white,
      secondary: AppColors.secondaryLight,
      onSecondary: Colors.white,
      tertiary: const Color(0xFF0891B2),
      onTertiary: Colors.white,
      surface: AppColors.lightSurface,
      onSurface: const Color(0xFF0F172A),
      error: const Color(0xFFE11D48),
      onError: Colors.white,
      outline: AppColors.lightBorder,
      outlineVariant: const Color(0xFFE6ECF5),
    );
    return _buildTheme(
      scheme: scheme,
      scaffoldBg: AppColors.lightBg,
      cardColor: AppColors.lightSurface,
      elevatedSurface: AppColors.lightSurfaceHigh,
      inputFill: Colors.white.withValues(alpha: 0.88),
      borderColor: AppColors.lightBorder,
      mutedText: const Color(0xFF64748B),
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme scheme,
    required Color scaffoldBg,
    required Color cardColor,
    required Color elevatedSurface,
    required Color inputFill,
    required Color borderColor,
    required Color mutedText,
  }) {
    final isDark = scheme.brightness == Brightness.dark;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.09)
        : borderColor.withValues(alpha: 0.9);

    final base = ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: scaffoldBg,
      splashFactory: InkSparkle.splashFactory,
    );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        elevation: isDark ? 0 : 1,
        shadowColor: isDark ? Colors.transparent : const Color(0x140F172A),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: hairline),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        hintStyle: TextStyle(color: mutedText, fontSize: 13.5),
        labelStyle: TextStyle(color: mutedText, fontSize: 13.5),
        prefixIconColor: mutedText,
        suffixIconColor: mutedText,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.error, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          side: BorderSide(color: isDark ? Colors.white.withValues(alpha: 0.14) : borderColor),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: elevatedSurface,
        selectedColor: scheme.primary.withValues(alpha: 0.18),
        side: BorderSide(color: hairline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          color: scheme.onSurface,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardColor,
        indicatorColor: scheme.primary.withValues(alpha: 0.16),
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.primary : mutedText,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(color: selected ? scheme.primary : mutedText, size: 24);
        }),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        inactiveTrackColor: isDark
            ? Colors.white.withValues(alpha: 0.12)
            : borderColor.withValues(alpha: 0.9),
        secondaryActiveTrackColor: scheme.primary.withValues(alpha: 0.32),
        thumbColor: isDark ? Colors.white : scheme.primary,
        overlayColor: scheme.primary.withValues(alpha: 0.2),
        trackHeight: 4,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return isDark ? const Color(0xFF031C13) : Colors.white;
          }
          return mutedText;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return scheme.primary;
          }
          return isDark ? Colors.white.withValues(alpha: 0.12) : borderColor;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: isDark ? const Color(0xFF151C2F) : Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 12,
        shadowColor: Colors.black.withValues(alpha: isDark ? 0.5 : 0.12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: hairline),
        ),
        textStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: scheme.onSurface,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? const Color(0xFF182238) : const Color(0xFF0F172A),
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(color: hairline),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: isDark
            ? Colors.white.withValues(alpha: 0.24)
            : borderColor,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: hairline,
        thickness: 1,
      ),
    );
  }
}
