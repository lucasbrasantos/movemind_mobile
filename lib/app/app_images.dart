import 'package:flutter/material.dart';

/// Paths dos assets visuais usados pelo aplicativo.
abstract final class AppImages {
  const AppImages._();

  static const logoHorizontalDark = 'assets/brand/logo-horizontal-dark.png';
  static const logoHorizontalLight = 'assets/brand/logo-horizontal-light.png';
  static const logoStackedDark = 'assets/brand/logo-stacked-dark.png';
  static const logoStackedLight = 'assets/brand/logo-stacked-light.png';
  static const markDark = 'assets/brand/mark-dark.png';
  static const markLight = 'assets/brand/mark-light.png';

  static const loginHero = 'assets/images/drinking-water-1.png';
  static const googleIconLight = 'assets/brand/google-icon-light.png';
  static const googleIconDark = 'assets/brand/google-icon-dark.png';
  static const homeHero = loginHero;
  static const drinkingWaterAlternate = 'assets/images/drinking-water-2.png';
  static const healthyFoodPrimary = 'assets/images/healthy-food-1.jpg';
  static const healthyFoodAlternate = 'assets/images/healthy-food-2.jpg';
  static const sleeping = 'assets/images/sleeping-1.jpg';
  static const waterMolecule = 'assets/images/water-molecule.png';
  static const waterMoleculeFull = 'assets/images/water-molecule-full.png';
  static const waterEditorial = 'assets/images/water-editorial.png';
  static const insightsWater = 'assets/images/insights-water.svg';
  static const insightsSleep = 'assets/images/insights-sleep.png';
  static const insightsFood = 'assets/images/insights-food.png';

  static String logoHorizontal(Brightness brightness) =>
      brightness == Brightness.dark ? logoHorizontalDark : logoHorizontalLight;

  static String logoStacked(Brightness brightness) =>
      brightness == Brightness.dark ? logoStackedDark : logoStackedLight;

  static String mark(Brightness brightness) =>
      brightness == Brightness.dark ? markDark : markLight;
}
