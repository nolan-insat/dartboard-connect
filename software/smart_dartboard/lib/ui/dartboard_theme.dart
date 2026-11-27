import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const dartboardInk = Color(0xFF101416);
const dartboardYellow = Color(0xFFFFDF00);
const dartboardOrange = Color(0xFFFFA84F);
const dartboardRed = Color(0xFFFF766F);
const dartboardImpact = Color(0xFFFFEC45);

ThemeData buildDartboardTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final colors = ColorScheme.fromSeed(
    seedColor: dartboardYellow,
    brightness: brightness,
    primary: dark ? dartboardYellow : const Color(0xFF664B00),
    onPrimary: dark ? dartboardInk : Colors.white,
    primaryContainer: dartboardYellow,
    onPrimaryContainer: dartboardInk,
    secondary: dark ? const Color(0xFF8DE7C3) : const Color(0xFF046346),
    secondaryContainer: const Color(0xFF8DE7C3),
    onSecondaryContainer: dartboardInk,
    tertiary: dark ? const Color(0xFFA2D5FF) : const Color(0xFF185A91),
    surface: dark ? const Color(0xFF192126) : Colors.white,
    surfaceContainerLow: dark
        ? const Color(0xFF101619)
        : const Color(0xFFF1F4F5),
    surfaceContainerHighest: dark
        ? const Color(0xFF29363D)
        : const Color(0xFFDEE6EA),
    onSurface: dark ? const Color(0xFFF7FAFC) : const Color(0xFF11191F),
    onSurfaceVariant: dark ? const Color(0xFFC9D4D9) : const Color(0xFF374851),
    outline: dark ? const Color(0xFF83959F) : const Color(0xFF657781),
    outlineVariant: dark ? const Color(0xFF4D606B) : const Color(0xFFA9BAC4),
    error: dark ? const Color(0xFFFFA79F) : const Color(0xFF9D2728),
    errorContainer: dartboardRed,
    onErrorContainer: dartboardInk,
  );
  final theme = ThemeData(colorScheme: colors, useMaterial3: true);
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  );
  const buttonText = TextStyle(fontSize: 14, fontWeight: FontWeight.w700);

  return theme.copyWith(
    scaffoldBackgroundColor: colors.surfaceContainerLow,
    appBarTheme: AppBarTheme(
      backgroundColor: colors.surfaceContainerLow,
      foregroundColor: colors.onSurface,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: brightness,
        systemNavigationBarColor: colors.surfaceContainerLow,
        systemNavigationBarIconBrightness: dark
            ? Brightness.light
            : Brightness.dark,
      ),
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: 16,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.outlineVariant),
      ),
    ),
    dividerTheme: DividerThemeData(color: colors.outlineVariant, thickness: 1),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: colors.surfaceContainerLow,
      hintStyle: TextStyle(color: colors.onSurfaceVariant),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.outline),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style:
          ElevatedButton.styleFrom(
            elevation: 0,
            backgroundColor: colors.primaryContainer,
            foregroundColor: colors.onPrimaryContainer,
            disabledBackgroundColor: colors.surfaceContainerHighest,
            disabledForegroundColor: colors.onSurfaceVariant,
            shape: buttonShape,
            textStyle: buttonText,
          ).copyWith(
            side: WidgetStateBorderSide.resolveWith(
              (states) => BorderSide(
                color: states.contains(WidgetState.disabled)
                    ? colors.outlineVariant
                    : colors.primary,
              ),
            ),
          ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.onSurface,
        side: BorderSide(color: colors.outline),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
  );
}

ButtonStyle dialogConfirmStyle(
  BuildContext context, {
  bool destructive = false,
}) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return ElevatedButton.styleFrom(
    backgroundColor: destructive
        ? const Color(0xFF7D2024)
        : const Color(0xFF654900),
    foregroundColor: Colors.white,
    side: dark
        ? BorderSide(
            color: destructive
                ? const Color(0xFFE1857E)
                : const Color(0xFFCCA65C),
          )
        : BorderSide.none,
  );
}

class DartboardWordmark extends StatelessWidget {
  const DartboardWordmark({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: Image.asset(
            'lib/images/logo.jpeg',
            width: 32,
            height: 32,
            cacheWidth: (32 * MediaQuery.devicePixelRatioOf(context)).ceil(),
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
        ),
        const Flexible(
          child: Text(
            'Smart Dartboard',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
        ),
      ],
    );
  }
}
