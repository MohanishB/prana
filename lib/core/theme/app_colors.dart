import 'package:flutter/material.dart';

abstract final class AppColors {
  // Palette of the new Home design (2026-11).
  static const forest = Color(0xFF1D4A33); // deep green: primary, headers
  static const forest2 = Color(0xFF2E6345); // green 2: gradients, accents
  static const sage = Color(0xFF9FB197);
  static const brick = Color(0xFF9E1B1B); // errors stay red
  static const terra = Color(0xFFB85C3A);
  static const ink = Color(0xFF10291C); // main text
  static const slate = Color(0xFF3F5448); // muted text
  static const paper = Color(0xFFFFFFFF); // page background
  static const card = Color(0xFFE8EDEB);
  static const card2 = Color(0xFFDCE5E0);
  static const gold = Color(0xFFD1AF53);
  static const line = Color(0xFFC6D2CC);
  static const success = Color(0xFF2E7D52);
  static const amber = Color(0xFFB4762A);

  static const black = Color(0xFF000000);
  static const white = Color(0xFFFFFFFF);
  static const whiteMuted = Color(0xB3FFFFFF);
  static const whiteOverlay = Color(0x33FFFFFF);
  static const successContainer = Color(0xFFE3EDE2);
  static const errorContainer = Color(0xFFFBECEC);

  static const darkBackground = Color(0xFF163826);
  static const darkSurface = Color(0xFF10291C);
  static const darkSurface2 = Color(0xFF1D4A33);
  static const darkText = Color(0xFFFAF6EB);
  static const darkPrimary = Color(0xFFD1AF53);
  static const darkError = Color(0xFFFFB4AB);

  // Brand palette (2026-11 colour change).
  static const ochre = Color(0xFFD1AF53); // buttons, icons on dark green
  static const ochreDeep = Color(0xFF73602E); // ochre text on light / cream
  static const cream = Color(0xFFFAF6EB); // dark-mode cards
  static const onCream = Color(0xFF10291C);
  static const onCreamMuted = Color(0xFF3F5448);
  static const greenDeepest = Color(0xFF10291C); // text on ochre, nav (dark)
  static const whiteSoft = Color(0xC7FFFFFF); // secondary text on green
}
