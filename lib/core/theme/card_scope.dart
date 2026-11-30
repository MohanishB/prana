import 'package:flutter/material.dart';

import 'app_colors.dart';

/// The two looks a card can have, and the colours of everything inside it.
///
/// * [green]  - dark green card with white text and ochre buttons / icons.
///   Used for all cards in light mode, and for the inner cards on Home.
/// * [cream]  - cream card with dark text and dark-green buttons.
///   Used for all cards in dark mode.
enum CardScope { green, cream }

extension CardScopeColors on CardScope {
  Color get background =>
      this == CardScope.green ? AppColors.forest : AppColors.cream;
  Color get text =>
      this == CardScope.green ? AppColors.white : AppColors.onCream;
  Color get mutedText =>
      this == CardScope.green ? AppColors.whiteSoft : AppColors.onCreamMuted;
  Color get accent =>
      this == CardScope.green ? AppColors.ochre : AppColors.forest;
  Color get onAccent =>
      this == CardScope.green ? AppColors.greenDeepest : AppColors.ochre;
  Color get line => this == CardScope.green
      ? const Color(0x2EFFFFFF)
      : const Color(0xFFD9D2BC);
  Color get badge =>
      this == CardScope.green ? AppColors.greenDeepest : AppColors.forest;
}

/// The scope a normal list card uses: green in light mode, cream in dark mode.
CardScope defaultCardScope(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? CardScope.cream
        : CardScope.green;

/// Re-colours everything below it (text, icons, buttons, lists, switches,
/// progress bars, dividers) for a card of the given [scope].
class CardScopeTheme extends StatelessWidget {
  const CardScopeTheme({required this.scope, required this.child, super.key});

  final CardScope scope;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final green = scope == CardScope.green;
    final scheme = scopedColorScheme(base.colorScheme, scope);
    final text = scopedTextTheme(base.textTheme, scope);
    final filledStyle = FilledButton.styleFrom(
      backgroundColor: green ? AppColors.ochre : AppColors.forest,
      foregroundColor: green ? AppColors.greenDeepest : AppColors.ochre,
      disabledBackgroundColor: scope.line,
      disabledForegroundColor: scope.mutedText,
    );
    return Theme(
      data: base.copyWith(
        colorScheme: scheme,
        textTheme: text,
        primaryTextTheme: text,
        iconTheme: IconThemeData(color: scope.text),
        dividerColor: scope.line,
        dividerTheme: DividerThemeData(color: scope.line, space: 0),
        listTileTheme: ListTileThemeData(
          textColor: scope.text,
          iconColor: scope.text,
          subtitleTextStyle: text.bodySmall?.copyWith(color: scope.mutedText),
        ),
        expansionTileTheme: ExpansionTileThemeData(
          textColor: scope.text,
          collapsedTextColor: scope.text,
          iconColor: scope.text,
          collapsedIconColor: scope.text,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: base.filledButtonTheme.style?.merge(filledStyle) ??
              filledStyle,
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: green ? AppColors.ochre : AppColors.forest,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: base.outlinedButtonTheme.style?.merge(
                OutlinedButton.styleFrom(
                  foregroundColor: scope.text,
                  side: BorderSide(color: scope.mutedText),
                ),
              ) ??
              OutlinedButton.styleFrom(foregroundColor: scope.text),
        ),
        progressIndicatorTheme: ProgressIndicatorThemeData(
          color: green ? AppColors.ochre : AppColors.forest,
          linearTrackColor: green ? const Color(0x33FFFFFF) : scope.line,
          circularTrackColor: green ? const Color(0x33FFFFFF) : scope.line,
        ),
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? (green ? AppColors.greenDeepest : AppColors.ochre)
                : scope.mutedText,
          ),
          trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? (green ? AppColors.ochre : AppColors.forest)
                : scope.line,
          ),
          trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
        ),
        inputDecorationTheme: base.inputDecorationTheme.copyWith(
          fillColor: green ? AppColors.greenDeepest : AppColors.white,
          hintStyle: TextStyle(color: scope.mutedText),
        ),
      ),
      child: IconTheme(
        data: IconThemeData(color: scope.text),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: scope.text),
          child: child,
        ),
      ),
    );
  }
}

/// Colours for text/icons placed inside a [PranaCard] but read from the
/// screen's own build method (outside the card's re-coloured theme).
Color cardAccent(BuildContext context) => defaultCardScope(context).accent;
Color cardMuted(BuildContext context) => defaultCardScope(context).mutedText;
Color cardText(BuildContext context) => defaultCardScope(context).text;
Color cardError(BuildContext context) =>
    defaultCardScope(context) == CardScope.green
        ? AppColors.darkError
        : AppColors.brick;

ColorScheme scopedColorScheme(ColorScheme base, CardScope scope) {
  final green = scope == CardScope.green;
  return base.copyWith(
    surface: scope.background,
    onSurface: scope.text,
    onSurfaceVariant: scope.mutedText,
    primary: green ? AppColors.ochre : AppColors.forest,
    onPrimary: green ? AppColors.greenDeepest : AppColors.ochre,
    secondary: green ? AppColors.ochre : AppColors.ochreDeep,
    tertiary: green ? AppColors.ochre : AppColors.ochreDeep,
    primaryContainer: scope.badge,
    onPrimaryContainer: AppColors.ochre,
    secondaryContainer: scope.badge,
    onSecondaryContainer: AppColors.ochre,
    surfaceContainerLowest: scope.background,
    surfaceContainerLow: scope.background,
    surfaceContainer: scope.background,
    surfaceContainerHigh: scope.badge,
    surfaceContainerHighest: scope.badge,
    outline: scope.mutedText,
    outlineVariant: scope.line,
    error: green ? AppColors.darkError : AppColors.brick,
  );
}

TextTheme scopedTextTheme(TextTheme base, CardScope scope) =>
    base.apply(bodyColor: scope.text, displayColor: scope.text);

/// The theme as seen from inside a card of the default look. Use it in the
/// build method of a widget that returns a [PranaCard], in place of
/// `Theme.of(context)` (that call is made *outside* the card's own theme).
ThemeData cardThemeOf(BuildContext context) =>
    scopedThemeOf(context, defaultCardScope(context));

/// Like [cardThemeOf] for a fixed look (Home inner cards are always green).
ThemeData scopedThemeOf(BuildContext context, CardScope scope) {
  final base = Theme.of(context);
  return base.copyWith(
    colorScheme: scopedColorScheme(base.colorScheme, scope),
    textTheme: scopedTextTheme(base.textTheme, scope),
  );
}

Color cardSuccess(BuildContext context) =>
    defaultCardScope(context) == CardScope.green
        ? const Color(0xFF7FD1A0)
        : AppColors.success;
