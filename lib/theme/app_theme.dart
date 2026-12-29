import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_text.dart';

/// Font family constants — loaded from assets/fonts/.
const kFontSerif = 'Gambetta';
const kFontSans = 'Satoshi';

class AppTheme {
  AppTheme._();

  // ── Light theme ─────────────────────────────────────────────────────────
  static ThemeData light() => _build(Brightness.light, AppColors.light);

  // ── Dark theme ──────────────────────────────────────────────────────────
  static ThemeData dark() => _build(Brightness.dark, AppColors.dark);

  // ── Builder ─────────────────────────────────────────────────────────────
  static ThemeData _build(Brightness brightness, AppColors c) {
    final isDark = brightness == Brightness.dark;
    final base = isDark ? ThemeData.dark(useMaterial3: true) : ThemeData.light(useMaterial3: true);

    final colorScheme = ColorScheme.fromSeed(
      seedColor: kAccent,
      brightness: brightness,
    ).copyWith(
      primary: c.accent,
      surface: c.bgSurface,
      onSurface: c.textPrimary,
      onPrimary: c.onCta,
      secondary: c.accent,
      onSecondary: c.onCta,
      error: c.low,
      onError: c.bgElevated,
      outline: c.borderStrong,
      outlineVariant: c.borderSubtle,
    );

    // Sizes are those of a wide screen; smaller shapes are set where they apply.
    TextStyle serif(double size, int weight, double height, double em) => appText(
          size, weight,
          serif: true, height: height, spacing: size * em, color: c.textPrimary,
        );
    TextStyle sans(double size, int weight, double height, [Color? color]) =>
        appText(size, weight, height: height, color: color ?? c.textPrimary);

    final textTheme = base.textTheme.copyWith(
      displayLarge: serif(88, 300, 1.05, -0.025), // wordmark
      displayMedium: serif(42, 300, 1.15, -0.02), // interview question
      displaySmall: serif(34, 400, 1.15, -0.015), // home title
      headlineLarge: serif(36, 400, 1.15, -0.015), // page title
      headlineMedium: serif(28, 400, 1.2, -0.015), // verdict
      headlineSmall: serif(24, 400, 1.15, -0.015), // section title
      titleLarge: serif(20, 400, 1.15, -0.015), // tutorial card title
      titleMedium: sans(16, 700, 1.35),
      titleSmall: sans(14, 600, 1.35), // field label
      bodyLarge: sans(16, 500, 1.55), // body and inputs
      bodyMedium: sans(15, 500, 1.55),
      bodySmall: sans(14, 500, 1.5, c.textSecondary),
      labelLarge: sans(15, 600, 1.2), // buttons, tabs, menu
      labelMedium: sans(13.5, 500, 1.4, c.textSecondary),
      labelSmall: sans(13, 500, 1.4, c.textSecondary), // chips, chart axis
    );

    final pillShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(kRadiusFull),
    );

    final buttonText = appText(15, 600, height: 1.2);
    final ctaBackground = WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) {
        return c.cta.withValues(alpha: kDisabledOpacity);
      }
      return states.contains(WidgetState.hovered) ? c.ctaHover : c.cta;
    });

    final ctaForeground = WidgetStateProperty.resolveWith((states) {
      return states.contains(WidgetState.disabled)
          ? c.onCta.withValues(alpha: 0.5)
          : c.onCta;
    });

    OutlineInputBorder fieldBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(kRadiusMd),
          borderSide: BorderSide(color: color, width: width),
        );

    return base.copyWith(
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: c.bgBase,
      // DropdownButton takes the colour of its list from here
      canvasColor: c.bgElevated,
      extensions: [c],

      appBarTheme: AppBarTheme(
        backgroundColor: c.bgBase,
        foregroundColor: c.textPrimary,
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: appText(17, 600, color: c.textPrimary),
        iconTheme: IconThemeData(color: c.textPrimary),
        actionsIconTheme: IconThemeData(color: c.textSecondary),
        shape: Border(
          bottom: BorderSide(color: c.borderSubtle),
        ),
      ),

      drawerTheme: DrawerThemeData(
        backgroundColor: c.bgSurface,
        scrimColor: Colors.transparent,
      ),

      cardTheme: CardThemeData(
        color: c.bgSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadiusMd),
          side: BorderSide(color: c.borderSubtle),
        ),
        margin: EdgeInsets.zero,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          minimumSize: const Size(double.infinity, kButtonHeight),
          shape: pillShape,
          textStyle: buttonText,
        ).copyWith(
          backgroundColor: ctaBackground,
          foregroundColor: ctaForeground,
          // Without this the icon takes the accent colour
          iconColor: ctaForeground,
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          foregroundColor: c.onCta,
          elevation: 0,
          minimumSize: const Size(double.infinity, kButtonHeight),
          shape: pillShape,
          textStyle: buttonText,
        ).copyWith(backgroundColor: ctaBackground),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textPrimary,
          iconColor: c.textPrimary,
          backgroundColor: c.glassBg,
          side: BorderSide(color: c.borderStrong),
          minimumSize: const Size(double.infinity, kButtonHeight),
          shape: pillShape,
          textStyle: buttonText,
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.accent,
          textStyle: buttonText,
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.bgElevated,
        hoverColor: Colors.transparent,
        hintStyle: appText(16, 500, color: c.textSecondary),
        labelStyle: appText(14, 600, color: c.textPrimary),
        errorStyle: appText(14, 500, color: c.low),
        // One border for every state; setting enabledBorder and the others
        // would switch the hover colour off.
        border: MaterialStateOutlineInputBorder.resolveWith((states) {
          if (states.contains(WidgetState.error)) return fieldBorder(c.low, 2);
          if (states.contains(WidgetState.disabled)) {
            return fieldBorder(c.borderSubtle);
          }
          return fieldBorder(
            states.contains(WidgetState.hovered) ? c.textPrimary : c.borderStrong,
          );
        }),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),

      textSelectionTheme: TextSelectionThemeData(
        // Selected text keeps its colour, so dark mode needs a faint background
        selectionColor: isDark ? kSelection.withValues(alpha: 0.3) : kSelection,
        cursorColor: c.accent,
        selectionHandleColor: c.accent,
      ),

      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected) ? c.accent : Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(c.bgElevated),
        side: BorderSide(color: c.borderStrong),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadius4)),
      ),

      dividerTheme: DividerThemeData(
        color: c.borderSubtle,
        thickness: 1,
        space: 1,
      ),

      listTileTheme: ListTileThemeData(
        tileColor: Colors.transparent,
        iconColor: c.textSecondary,
        textColor: c.textPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadiusMd),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.textPrimary,
        contentTextStyle: appText(14, 500, color: c.bgBase),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadiusMd),
        ),
        behavior: SnackBarBehavior.floating,
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.mark,
        linearTrackColor: c.track,
      ),

      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.all(c.track),
      ),

      iconTheme: IconThemeData(
        color: c.textSecondary,
        size: kIconSize,
      ),

      tooltipTheme: TooltipThemeData(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: kS6),
        decoration: BoxDecoration(
          color: c.textPrimary,
          borderRadius: BorderRadius.circular(kRadiusSm),
        ),
        textStyle: appText(13, 500, color: c.bgBase),
      ),

      // MenuAnchor: the panel and its MenuItemButtons
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(c.bgElevated),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shadowColor: WidgetStatePropertyAll(c.shadowRaised),
          elevation: const WidgetStatePropertyAll(8),
          padding: const WidgetStatePropertyAll(EdgeInsets.all(kS6)),
          minimumSize: const WidgetStatePropertyAll(Size(216, 0)),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(kRadiusLg),
            side: BorderSide(color: c.borderSubtle),
          )),
        ),
      ),

      // showMenu and PopupMenuButton
      popupMenuTheme: PopupMenuThemeData(
        color: c.bgElevated,
        elevation: 8,
        shadowColor: c.shadowRaised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadiusLg),
          side: BorderSide(color: c.borderSubtle),
        ),
      ),

      menuButtonTheme: MenuButtonThemeData(
        style: MenuItemButton.styleFrom(
          foregroundColor: c.textPrimary,
          iconColor: c.textSecondary,
          minimumSize: const Size(0, kTapTarget),
          padding: const EdgeInsets.symmetric(horizontal: kS12),
          textStyle: appText(15, 500, height: 1.2),
          // The desktop's compact density would take the entries below 44 px.
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(kRadius10),
          ),
        ).copyWith(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.hovered) ? c.bgSurface : Colors.transparent,
          ),
          // No tint of Material's own: the fill is for the mouse, the line for the keyboard.
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          side: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.focused)
                ? BorderSide(color: c.accent, width: kFocusWidth)
                : BorderSide.none,
          ),
        ),
      ),
    );
  }
}
