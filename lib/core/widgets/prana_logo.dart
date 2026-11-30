import 'package:flutter/material.dart';

/// The PRĀNA BY DIMPLE logo (heart + wordmark). The wordmark is dark for the
/// light theme and white for the dark theme. [compact] is the small stacked
/// lockup for the app bar (heart, PRĀNA, BY DIMPLE), drawn from the heart
/// picture plus text so it stays sharp at that size.
class PranaLogo extends StatelessWidget {
  const PranaLogo({super.key, this.compact = false, this.height});

  /// Heart only (app bar). Ignored when [height] is given.
  final bool compact;
  final double? height;

  static const _darkAsset = 'assets/images/prana_logo.png';
  static const _lightAsset = 'assets/images/prana_logo_light.png';
  static const _heartAsset = 'assets/images/prana_heart.png';

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final heartOnly = compact && height == null;
    if (heartOnly) {
      final color = dark ? Colors.white : const Color(0xFF242C2D);
      return Semantics(
        label: 'PRANA by Dimple',
        image: true,
        child: ExcludeSemantics(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(_heartAsset, height: 30, fit: BoxFit.contain),
              const SizedBox(height: 3),
              Text(
                'PR\u0100NA',
                maxLines: 1,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  height: 1,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 3.2,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'BY DIMPLE',
                maxLines: 1,
                style: TextStyle(
                  color: color,
                  fontSize: 5.5,
                  height: 1,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 2.4,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Semantics(
      label: 'PRANA by Dimple',
      image: true,
      child: Image.asset(
        dark ? _darkAsset : _lightAsset,
        height: height ?? 140,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      ),
    );
  }
}
