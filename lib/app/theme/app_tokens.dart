class AppSpacing {
  const AppSpacing._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
}

class AppRadii {
  const AppRadii._();
  static const double control = 16;
  static const double card = 20;
  static const double hero = 28;
}

class AppMotion {
  const AppMotion._();
  static const fast = Duration(milliseconds: 150);
  static const standard = Duration(milliseconds: 250);
}

/// Material das superfícies de domínio. A navegação usa parâmetros próprios.
class AppGlass {
  const AppGlass._();
  static const double blur = 6;
  static const double lightOpacity = 0.92;
  static const double darkOpacity = 0.88;
  static const double tintOpacity = 0.14;
  static const double borderOpacity = 0.42;
}

const double minimumTouchTarget = 48;

abstract final class AppGoalMetrics {
  static const double valueFontSize = 36;
  static const double compactValueFontSize = 22;
  static const double compactCardPadding = 12;
  static const double compactCardGap = 12;
  static const double compactNutritionValueFontSize = 18;
  static const double compactNutritionRing = 128;
}
