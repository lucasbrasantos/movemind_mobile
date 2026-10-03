import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';

Future<void> showHomeUnavailable(
  BuildContext context,
  String feature,
) => showDialog<void>(
  context: context,
  builder: (dialogContext) => AlertDialog(
    title: const Text('Ainda não implementado'),
    content: Text(
      '$feature: esta funcionalidade ainda não foi implementada. Por enquanto, você pode consultar seus resumos na Home.',
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(dialogContext).pop(),
        child: const Text('Entendi'),
      ),
    ],
  ),
);

// A Home é o único destino real nesta entrega. Não há um shell compartilhado
// nem seleção fictícia de abas. Perfil abre o modal temporário da sessão;
// os destinos pendentes explicam sua indisponibilidade.
class HomeNavigation extends StatelessWidget {
  const HomeNavigation({
    required this.onHome,
    required this.onProfile,
    required this.onUnavailable,
    super.key,
  });
  final VoidCallback onHome;
  final VoidCallback onProfile;
  final ValueChanged<String> onUnavailable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    const labels = ['Hoje', 'Registros', 'Registrar', 'Insights', 'Perfil'];
    const icons = [
      Icons.calendar_today_rounded,
      Icons.history_rounded,
      Icons.add_rounded,
      Icons.insights_outlined,
      Icons.person_outline_rounded,
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadii.hero),
        ),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.sm,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var index = 0; index < labels.length; index++)
                        SizedBox(
                          width: constraints.maxWidth / labels.length,
                          child: Semantics(
                            label: index == 0 || index == 4
                                ? labels[index]
                                : '${labels[index]}, em breve',
                            selected: index == 0,
                            button: true,
                            onTap: index == 0
                                ? onHome
                                : index == 4
                                ? onProfile
                                : () => onUnavailable(labels[index]),
                            child: ExcludeSemantics(
                              child: Tooltip(
                                message: index == 0 || index == 4
                                    ? labels[index]
                                    : '${labels[index]} (em breve)',
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    key: Key('home.nav.${labels[index]}'),
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.control,
                                    ),
                                    onTap: index == 0
                                        ? onHome
                                        : index == 4
                                        ? onProfile
                                        : () => onUnavailable(labels[index]),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.xs,
                                        vertical: AppSpacing.sm,
                                      ),
                                      child: Column(
                                        children: [
                                          Container(
                                            width: minimumTouchTarget,
                                            height: minimumTouchTarget,
                                            decoration: BoxDecoration(
                                              color: index == 2
                                                  ? scheme.primary
                                                  : index == 0
                                                  ? scheme.primary.withValues(
                                                      alpha: 0.12,
                                                    )
                                                  : Colors.transparent,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    index == 2
                                                        ? minimumTouchTarget
                                                        : AppRadii.control,
                                                  ),
                                            ),
                                            child: Icon(
                                              icons[index],
                                              color: index == 2
                                                  ? scheme.onPrimary
                                                  : index == 0
                                                  ? scheme.primary
                                                  : scheme.onSurfaceVariant,
                                            ),
                                          ),
                                          if (!largeText) ...[
                                            const SizedBox(
                                              height: AppSpacing.xs,
                                            ),
                                            Text(
                                              labels[index],
                                              textAlign: TextAlign.center,
                                              style: textTheme.labelLarge
                                                  ?.copyWith(
                                                    fontSize: 14,
                                                    color: index == 0
                                                        ? scheme.primary
                                                        : scheme
                                                              .onSurfaceVariant,
                                                  ),
                                            ),
                                            if (index != 0 && index != 4)
                                              Text(
                                                'Em breve',
                                                textAlign: TextAlign.center,
                                                style: textTheme.bodySmall,
                                              ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (largeText)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      child: Text(
                        'Hoje · outras opções em breve',
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
