import 'package:flutter/material.dart';

import '../theme/app_radius.dart';
import '../theme/card_scope.dart';

/// The app's card: dark green with white text in light mode, cream with dark
/// text in dark mode. Same parameters as [Card] for the ones the app uses.
class PranaCard extends StatelessWidget {
  const PranaCard({
    super.key,
    this.child,
    this.margin,
    this.clipBehavior,
    this.elevation,
    this.color,
    this.shape,
    this.scope,
  });

  final Widget? child;
  final EdgeInsetsGeometry? margin;
  final Clip? clipBehavior;
  final double? elevation;
  // Accepted so old call sites compile; the scope decides the colour.
  final Color? color;
  final ShapeBorder? shape;

  /// Force a look (Home inner cards are always green). Default: by theme.
  final CardScope? scope;

  @override
  Widget build(BuildContext context) {
    final s = scope ?? defaultCardScope(context);
    return CardScopeTheme(
      scope: s,
      child: Card(
        elevation: elevation ?? 0,
        margin: margin ?? EdgeInsets.zero,
        color: s.background,
        surfaceTintColor: Colors.transparent,
        clipBehavior: clipBehavior,
        shape: shape ??
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
        child: child,
      ),
    );
  }
}
