import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/app/app_images.dart';

void main() {
  test('brand assets follow the effective Flutter brightness', () {
    expect(
      AppImages.logoHorizontal(Brightness.dark),
      AppImages.logoHorizontalDark,
    );
    expect(
      AppImages.logoHorizontal(Brightness.light),
      AppImages.logoHorizontalLight,
    );
    expect(AppImages.logoStacked(Brightness.dark), AppImages.logoStackedDark);
    expect(AppImages.logoStacked(Brightness.light), AppImages.logoStackedLight);
    expect(AppImages.mark(Brightness.dark), AppImages.markDark);
    expect(AppImages.mark(Brightness.light), AppImages.markLight);
  });

  testWidgets('image paths resolve from the bundled asset directories', (
    tester,
  ) async {
    for (final path in [
      AppImages.loginHero,
      AppImages.drinkingWaterAlternate,
      AppImages.healthyFoodPrimary,
      AppImages.healthyFoodAlternate,
      AppImages.sleeping,
      AppImages.waterMolecule,
      AppImages.waterMoleculeFull,
      AppImages.logoHorizontalDark,
      AppImages.logoHorizontalLight,
      AppImages.logoStackedDark,
      AppImages.logoStackedLight,
      AppImages.markDark,
      AppImages.markLight,
    ]) {
      expect((await rootBundle.load(path)).lengthInBytes, greaterThan(0));
    }
  });
}
