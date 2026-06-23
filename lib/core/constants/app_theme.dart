import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  AppTheme._();

  // ── Quick Solar Brand Colors (Hamari app ke main colors) ──────────────────────────────────────────
  static const Color solarBlue = Color(0xFF0A2540);       // App ka main theme color (Deep trust blue)
  static const Color solarBlueMid = Color(0xFF1B4F72);    // Darmiyana neela rang
  static const Color solarBlueLight = Color(0xFF2E86C1);  // Halka neela (buttons aur highlights ke liye)
  static const Color energyOrange = Color(0xFFE8590C);    // Tez narangi rang (Calls to action yani khaas buttons ke liye)
  static const Color goldenYellow = Color(0xFFF5A623);    // Suraj jesa peela rang (Garmi aur tawanai ko dikhane ke liye)
  static const Color sunGlow = Color(0xFFFFBE0B);         // Chamakdar peela rang
  static const Color leafGreen = Color(0xFF099268);       // Hara rang (Saaf tawanai ya success dikhane ke liye)
  static const Color errorRed = Color(0xFFE03131);        // Lal rang (Error ya masla dikhane ke liye)

  // ── Neutral Palette (Aam rang jo background ya text mein use hote hain) ─────────────────────────────────────────────────
  static const Color white = Color(0xFFFFFFFF);           // Safaid
  static const Color surfaceLight = Color(0xFFFFFFFF);    // Cards aur surface ka background
  static const Color backgroundLight = Color(0xFFF4F6F9); // App ka main light background
  static const Color cardLight = Color(0xFFFFFFFF);       // Cards ka light rang
  static const Color dividerLight = Color(0xFFE8ECF1);    // Do cheezon ke darmiyan line ka rang
  static const Color textPrimary = Color(0xFF0A2540);     // Sabse ahem text ka rang (Dark)
  static const Color textSecondary = Color(0xFF6B7B8D);   // Thora halka text (secondary info ke liye)
  static const Color textTertiary = Color(0xFF9CA8B7);    // Sabse halka text (placeholders ke liye)
  static const Color iconSubtle = Color(0xFFB0BEC5);      // Halke icons ka rang

  // ── Dark Palette (Dark mode ke colors) ────────────────────────────────────────────────────
  static const Color backgroundDark = Color(0xFF0D1B2A);  // Dark mode ka main background
  static const Color surfaceDark = Color(0xFF152238);     // Dark mode mein surface ka rang
  static const Color cardDark = Color(0xFF1B2D45);        // Dark mode mein cards ka rang

  // ── Semantic Colors (Makhsoos matalab walay rang) ─────────────────────────────────────────────────
  static const Color success = leafGreen;                 // Kamyabi (Success) dikhane ke liye hara rang
  static const Color warning = goldenYellow;              // Khabardar (Warning) karne ke liye peela rang
  static const Color info = solarBlueLight;               // Maloomat (Info) dene ke liye neela rang

  // ── Premium Shadows ─────────────────────────────────────────────────
  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: solarBlue.withValues(alpha: 0.06),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
    BoxShadow(
      color: solarBlue.withValues(alpha: 0.03),
      blurRadius: 6,
      offset: const Offset(0, 1),
    ),
  ];

  static List<BoxShadow> get elevatedShadow => [
    BoxShadow(
      color: solarBlue.withValues(alpha: 0.10),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: solarBlue.withValues(alpha: 0.04),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> get glowShadow => [
    BoxShadow(
      color: energyOrange.withValues(alpha: 0.25),
      blurRadius: 20,
      offset: const Offset(0, 4),
    ),
  ];

  // ── Gradients ───────────────────────────────────────────────────────
  static const LinearGradient solarGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [solarBlue, Color(0xFF0F3460), solarBlueMid],
  );

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0A2540), Color(0xFF133B5C), Color(0xFF1B4F72)],
  );

  static const LinearGradient orangeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [energyOrange, Color(0xFFF76707)],
  );

  static const LinearGradient sunGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [goldenYellow, sunGlow],
  );

  // ── Border Radius ───────────────────────────────────────────────────
  static const double radiusSm = 10.0;
  static const double radiusMd = 14.0;
  static const double radiusLg = 20.0;
  static const double radiusXl = 28.0;

  // ── Light Theme ─────────────────────────────────────────────────────
  static ThemeData get lightTheme {
    final base = GoogleFonts.interTextTheme(ThemeData.light().textTheme);

    final colorScheme = ColorScheme.fromSeed(
      seedColor: solarBlue,
      brightness: Brightness.light,
      primary: solarBlue,
      secondary: energyOrange,
      tertiary: goldenYellow,
      error: errorRed,
      surface: surfaceLight,
      onPrimary: white,
      onSecondary: white,
      onSurface: textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: Colors.transparent,
      textTheme: base.copyWith(
        displayLarge: base.displayLarge?.copyWith(
            fontSize: 34, fontWeight: FontWeight.w800, color: textPrimary, letterSpacing: -0.5),
        displayMedium: base.displayMedium?.copyWith(
            fontSize: 28, fontWeight: FontWeight.w700, color: textPrimary, letterSpacing: -0.3),
        headlineLarge: base.headlineLarge?.copyWith(
            fontSize: 24, fontWeight: FontWeight.w700, color: textPrimary),
        headlineMedium: base.headlineMedium?.copyWith(
            fontSize: 20, fontWeight: FontWeight.w600, color: textPrimary),
        headlineSmall: base.headlineSmall?.copyWith(
            fontSize: 18, fontWeight: FontWeight.w600, color: textPrimary),
        titleLarge: base.titleLarge?.copyWith(
            fontSize: 17, fontWeight: FontWeight.w600, color: textPrimary),
        titleMedium: base.titleMedium?.copyWith(
            fontSize: 15, fontWeight: FontWeight.w500, color: textPrimary),
        bodyLarge: base.bodyLarge?.copyWith(fontSize: 16, color: textPrimary, height: 1.5),
        bodyMedium: base.bodyMedium?.copyWith(fontSize: 14, color: textPrimary, height: 1.5),
        bodySmall: base.bodySmall?.copyWith(fontSize: 12, color: textSecondary, height: 1.4),
        labelLarge: base.labelLarge?.copyWith(
            fontSize: 15, fontWeight: FontWeight.w600, color: white, letterSpacing: 0.3),
        labelMedium: base.labelMedium?.copyWith(
            fontSize: 12, fontWeight: FontWeight.w500, color: textSecondary),
      ),

      // ── App Bar ───────────────────────────────────────────────────
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: textPrimary,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        titleTextStyle: GoogleFonts.inter(
            fontSize: 18, fontWeight: FontWeight.w600, color: textPrimary),
      ),

      // ── Cards ─────────────────────────────────────────────────────
      cardTheme: CardThemeData(
        elevation: 0,
        color: cardLight,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          side: BorderSide(color: dividerLight.withValues(alpha: 0.6)),
        ),
        margin: EdgeInsets.zero,
      ),

      // ── Elevated Button ───────────────────────────────────────────
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: solarBlue,
          foregroundColor: white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSm)),
          textStyle: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: 0.2),
        ),
      ),

      // ── Outlined Button ───────────────────────────────────────────
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: solarBlue,
          side: BorderSide(color: solarBlue.withValues(alpha: 0.3), width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSm)),
          textStyle: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),

      // ── Text Button ───────────────────────────────────────────────
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: solarBlueLight,
          textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),

      // ── Input Fields ──────────────────────────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: backgroundLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSm),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSm),
          borderSide: BorderSide(color: dividerLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSm),
          borderSide: const BorderSide(color: solarBlueLight, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSm),
          borderSide: const BorderSide(color: errorRed),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSm),
          borderSide: const BorderSide(color: errorRed, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        labelStyle: GoogleFonts.inter(fontSize: 14, color: textSecondary),
        hintStyle: GoogleFonts.inter(fontSize: 14, color: textTertiary),
        prefixIconColor: textSecondary,
        suffixIconColor: textSecondary,
      ),

      // ── Tab Bar ───────────────────────────────────────────────────
      tabBarTheme: TabBarThemeData(
        labelColor: solarBlue,
        unselectedLabelColor: textSecondary,
        indicatorColor: energyOrange,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
        unselectedLabelStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w400),
        dividerColor: dividerLight,
      ),

      // ── Chips ─────────────────────────────────────────────────────
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        side: BorderSide(color: dividerLight),
        backgroundColor: white,
        selectedColor: solarBlue.withValues(alpha: 0.08),
      ),

      // ── Divider ───────────────────────────────────────────────────
      dividerTheme: const DividerThemeData(color: dividerLight, thickness: 1, space: 0),

      // ── Bottom Navigation ─────────────────────────────────────────
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: white,
        selectedItemColor: solarBlue,
        unselectedItemColor: textTertiary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600),
        unselectedLabelStyle: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w400),
      ),

      // ── Floating Action Button ────────────────────────────────────
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: energyOrange,
        foregroundColor: white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMd)),
      ),

      // ── SnackBar ──────────────────────────────────────────────────
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSm)),
        elevation: 6,
      ),

      // ── Dialog ────────────────────────────────────────────────────
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusLg)),
        surfaceTintColor: Colors.transparent,
      ),

      // ── Bottom Sheet ──────────────────────────────────────────────
      bottomSheetTheme: const BottomSheetThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        showDragHandle: true,
      ),

      // ── Progress Indicator ────────────────────────────────────────
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: solarBlueLight,
      ),
    );
  }

  // ── Dark Theme ──────────────────────────────────────────────────────
  static ThemeData get darkTheme {
    final base = GoogleFonts.interTextTheme(ThemeData.dark().textTheme);

    final colorScheme = ColorScheme.fromSeed(
      seedColor: solarBlue,
      brightness: Brightness.dark,
      primary: solarBlueLight,
      secondary: energyOrange,
      tertiary: goldenYellow,
      error: errorRed,
      surface: surfaceDark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: Colors.transparent,
      textTheme: base,
      cardTheme: CardThemeData(
        color: cardDark,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
        ),
      ),
    );
  }

  // ── Convenience: Legacy compat aliases ──────────────────────────────
  static const Color primaryColor = solarBlue;
  static const Color secondaryColor = leafGreen;
  static const Color accentColor = solarBlueLight;
  static const Color errorColor = errorRed;
}
