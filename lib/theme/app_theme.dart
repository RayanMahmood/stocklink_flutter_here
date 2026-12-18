import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

class AppTheme {
  // Brand Color Tokens
  static const Color navy = Color(0xFF102D46);
  static const Color blue = Color(0xFF006D69);
  static const Color blueDark = Color(0xFF10405B);
  static const Color teal = Color(0xFF00766F);
  static const Color cyan = Color(0xFF12877E);
  static const Color background = Color(0xFFF4F7FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceElevated = Color(0xFFE3F4F0);
  static const Color border = Color(0xFFD8E3E8);
  static const Color textMuted = Color(0xFF486170);
  static const Color success = Color(0xFF087554);
  static const Color warning = Color(0xFF9A5506);
  static const Color error = Color(0xFFBD3545);
  static const Color purple = Color(0xFF265575);

  // Elevation BoxShadow Helper
  static List<BoxShadow> get cardShadow => const [
        BoxShadow(
          color: Color(0x09102D46),
          blurRadius: 16,
          offset: Offset(0, 3),
        ),
      ];

  // Modern Card Decoration
  static BoxDecoration cardDecoration({
    Color color = surface,
    Color borderColor = border,
    double borderRadius = 16,
    List<BoxShadow>? shadows,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: borderColor, width: 1),
      boxShadow: shadows ?? cardShadow,
    );
  }

  // Modern Status Badge Decoration
  static BoxDecoration badgeDecoration(Color color) {
    return BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
    );
  }

  // Modern Linear Gradient Header
  static BoxDecoration headerGradientDecoration({
    List<Color>? colors,
    double borderRadius = 20,
  }) {
    return BoxDecoration(
      gradient: LinearGradient(
        colors: colors ?? [navy, teal],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(borderRadius),
      boxShadow: [
        BoxShadow(
          color: navy.withValues(alpha: 0.12),
          blurRadius: 16,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  // Input Field Decoration
  static InputDecoration inputDecoration({
    required String hintText,
    String? labelText,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      labelText: labelText,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      labelStyle: const TextStyle(
          color: textMuted, fontSize: 14, fontWeight: FontWeight.w500),
      hintStyle: const TextStyle(color: textMuted, fontSize: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: border, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: border, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: blue, width: 2),
      ),
    );
  }

  // Main MaterialApp Theme Data
  static ThemeData get themeData {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: background,
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final platform in TargetPlatform.values)
            platform: switch (platform) {
              TargetPlatform.iOS ||
              TargetPlatform.macOS =>
                const CupertinoPageTransitionsBuilder(),
              _ => const _DepthPageTransitionsBuilder(),
            },
        },
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shadowColor: Color(0x55102D46),
        elevation: 12,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      primaryColor: blue,
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: blue,
        linearTrackColor: surfaceElevated,
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: blue,
        textColor: navy,
        titleTextStyle:
            TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: navy),
        subtitleTextStyle:
            TextStyle(fontSize: 13, height: 1.45, color: textMuted),
        minVerticalPadding: 10,
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: blue,
        unselectedLabelColor: textMuted,
        indicatorColor: blue,
        dividerColor: border,
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        unselectedLabelStyle:
            TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
      ),
      visualDensity: VisualDensity.standard,
      colorScheme: ColorScheme.fromSeed(
        seedColor: blue,
        primary: blue,
        secondary: navy,
        primaryContainer: surfaceElevated,
        onPrimaryContainer: navy,
        secondaryContainer: const Color(0xFFC9EFE7),
        onSecondaryContainer: navy,
        outline: textMuted,
        outlineVariant: border,
        surface: surface,
        onSurface: navy,
        error: error,
      ),
      textTheme: Typography.material2021()
          .black
          .apply(
            bodyColor: navy,
            displayColor: navy,
          )
          .copyWith(
            headlineMedium: const TextStyle(
                fontSize: 26,
                height: 1.18,
                color: navy,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.65),
            titleLarge: const TextStyle(
                fontSize: 21,
                height: 1.25,
                color: navy,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.45),
            titleMedium: const TextStyle(
                fontSize: 17,
                height: 1.3,
                color: navy,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2),
            titleSmall: const TextStyle(
                fontSize: 14,
                height: 1.35,
                color: navy,
                fontWeight: FontWeight.w600),
            bodyMedium:
                const TextStyle(fontSize: 14, height: 1.45, color: navy),
            bodySmall:
                const TextStyle(fontSize: 12, height: 1.45, color: textMuted),
            labelLarge: const TextStyle(
                fontSize: 14, fontWeight: FontWeight.w600, color: navy),
          ),
      dividerTheme: const DividerThemeData(color: border, thickness: 1),
      chipTheme: ChipThemeData(
        selectedColor: surfaceElevated,
        labelStyle: const TextStyle(
            color: navy, fontSize: 13, fontWeight: FontWeight.w600),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        backgroundColor: surface,
        checkmarkColor: teal,
        side: const BorderSide(color: border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: border),
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme().copyWith(
        filled: true,
        fillColor: surface,
        prefixIconColor: blue,
        suffixIconColor: textMuted,
        hintStyle: const TextStyle(color: textMuted, fontSize: 14),
        labelStyle: const TextStyle(color: textMuted, fontSize: 14),
        floatingLabelStyle:
            const TextStyle(color: blue, fontWeight: FontWeight.w600),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: blue, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shadowColor: const Color(0x66102D46),
        elevation: 12,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: navy,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        height: 68,
        backgroundColor: surface,
        indicatorColor: surfaceElevated,
        iconTheme: WidgetStateProperty.fromMap({
          WidgetState.selected: IconThemeData(color: blue, size: 24),
          WidgetState.any: IconThemeData(color: textMuted, size: 24),
        }),
        labelTextStyle: WidgetStateProperty.fromMap({
          WidgetState.selected:
              TextStyle(color: blue, fontWeight: FontWeight.w700, fontSize: 12),
          WidgetState.any: TextStyle(
              color: textMuted, fontWeight: FontWeight.w500, fontSize: 12),
        }),
        elevation: 0,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        elevation: 0,
        centerTitle: false,
        titleSpacing: 12,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: blue),
        titleTextStyle: TextStyle(
          color: navy,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: blue,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 48),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: navy,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          side: const BorderSide(color: Color(0xffb5cbd0)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _DepthPageTransitionsBuilder extends PageTransitionsBuilder {
  const _DepthPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;

    final entrance = animation.drive(CurveTween(curve: Curves.easeOutCubic));
    return AnimatedBuilder(
      animation: entrance,
      child: child,
      builder: (context, child) {
        final progress = entrance.value;
        final depth = 1 - progress;
        return Opacity(
          opacity: progress,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..translateByDouble(0, 14 * depth, 0, 1)
              ..rotateX(-0.035 * depth),
            child: child,
          ),
        );
      },
    );
  }
}
