import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../app/app_images.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';

/// Conteúdo editorial local, sem personalização, autoplay ou ações externas.
class HomeInspiration extends StatefulWidget {
  const HomeInspiration({super.key});
  @override
  State<HomeInspiration> createState() => _HomeInspirationState();
}

class _HomeInspirationState extends State<HomeInspiration> {
  final _pages = PageController();
  int _index = 0;
  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppFeatureColors>()!;
    final items = [
      (
        AppImages.waterEditorial,
        'Pequenos cuidados, todos os dias',
        'Encontre espaço para cuidar de você, no seu ritmo.',
        colors.water,
      ),
      (
        AppImages.sleeping,
        'Uma pausa também faz parte',
        'Seu momento de desacelerar merece espaço na rotina.',
        colors.sleep,
      ),
      (
        AppImages.healthyFoodPrimary,
        'À mesa, com tranquilidade',
        'Cores e momentos que fazem parte do seu dia.',
        colors.meal,
      ),
    ];
    return Column(
      key: const Key('home.inspiration'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Um pouco de inspiração', style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            double height(String text, TextStyle style) {
              final painter =
                  TextPainter(
                    text: TextSpan(
                      text: text,
                      style: MediaQuery.boldTextOf(context)
                          ? style.copyWith(fontWeight: FontWeight.bold)
                          : style,
                    ),
                    textDirection: Directionality.of(context),
                    textScaler: MediaQuery.textScalerOf(context),
                  )..layout(
                    maxWidth: math.max(
                      1,
                      constraints.maxWidth - AppSpacing.lg * 2,
                    ),
                  );
              final h = painter.height;
              painter.dispose();
              return h;
            }

            final photoHeight = (constraints.maxWidth * .55).clamp(
              136.0,
              220.0,
            );
            final textHeight = items
                .map(
                  (item) =>
                      height(item.$2, theme.textTheme.titleMedium!) +
                      height(item.$3, theme.textTheme.bodyMedium!),
                )
                .reduce(math.max);
            return SizedBox(
              height:
                  photoHeight +
                  textHeight +
                  AppSpacing.lg * 2 +
                  AppSpacing.sm +
                  4,
              child: PageView.builder(
                controller: _pages,
                itemCount: items.length,
                onPageChanged: (value) => setState(() => _index = value),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return Semantics(
                    label: 'Imagem ${index + 1} de ${items.length}',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.card),
                      child: ColoredBox(
                        color: item.$4.withValues(alpha: .1),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Image.asset(
                              item.$1,
                              height: photoHeight,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              excludeFromSemantics: true,
                              cacheWidth: 1000,
                            ),
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.$2,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  Text(
                                    item.$3,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
        Row(
          children: [
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  '${_index + 1} de ${items.length}',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ),
            for (var i = 0; i < items.length; i++)
              Semantics(
                selected: _index == i,
                child: IconButton(
                  tooltip: 'Ver imagem ${i + 1} de ${items.length}',
                  onPressed: () {
                    if (MediaQuery.disableAnimationsOf(context)) {
                      _pages.jumpToPage(i);
                    } else {
                      _pages.animateToPage(
                        i,
                        duration: AppMotion.standard,
                        curve: Curves.easeOutCubic,
                      );
                    }
                  },
                  icon: Container(
                    width: _index == i ? 20 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _index == i
                          ? scheme.primary
                          : scheme.outlineVariant,
                      borderRadius: BorderRadius.circular(AppRadii.control),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
