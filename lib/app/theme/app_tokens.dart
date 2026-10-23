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

/// Material discreto da Home e da navegação, sem alterar as paletas do app.
class AppGlass {
  const AppGlass._();
  static const double blur = 6;
  static const double lightOpacity = 0.92;
  static const double darkOpacity = 0.88;
  static const double tintOpacity = 0.045;
  static const double borderOpacity = 0.58;
}

const double minimumTouchTarget = 48;
