import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  static const _sections = [
    (
      'Conta e acompanhamento',
      'Usamos seu nome e e-mail para manter sua conta. Os dados de saúde, '
          'as metas e os registros de água, sono e alimentação que você informa '
          'servem para mostrar seu histórico, sua evolução e sugestões de hábitos. '
          'As rotinas de medicamentos que você cadastra organizam sua agenda '
          'e ajudam a enviar os lembretes que você ativar.',
    ),
    (
      'Fotos de refeições',
      'Ao confirmar o envio, o MoveMind usa a IA do Google Gemini para identificar '
          'os alimentos e sugerir porções. A foto fica em armazenamento privado '
          'no Supabase. Se você registrar a refeição, poderá consultar a imagem '
          'no histórico. Se a análise expirar sem confirmação ou você excluir '
          'a refeição, a foto será encaminhada para exclusão em segundo plano.',
    ),
    (
      'Login e notificações',
      'Se você entrar com o Google, usamos as informações necessárias para '
          'identificar sua conta. Quando os avisos estiverem habilitados, '
          'usamos o Firebase Cloud Messaging para entregá-los ao seu aparelho.',
    ),
    (
      'Seus dados e seus direitos',
      'Você pode atualizar seus dados no perfil e gerenciar seus registros '
          'no histórico. Você também pode solicitar acesso, correção, '
          'portabilidade ou exclusão de dados, conforme o caso. O responsável '
          'pelo tratamento e o e-mail de contato serão informados antes da publicação.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    return AppScaffold(
      title: 'Política de Privacidade',
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: [
              Text(
                'Versão de teste · 1.0',
                style: textTheme.labelLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              for (final (title, body) in _sections) ...[
                const SizedBox(height: AppSpacing.xl),
                Semantics(
                  header: true,
                  child: Text(title, style: textTheme.titleMedium),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(body, style: textTheme.bodyLarge),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
