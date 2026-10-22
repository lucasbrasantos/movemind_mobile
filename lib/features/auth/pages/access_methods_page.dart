import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/app_tokens.dart';
import '../providers/auth_store.dart';
import '../widgets/auth_feedback.dart';
import '../widgets/google_auth_button.dart';
import 'auth_flow_page.dart';

class AccessMethodsPage extends StatefulWidget {
  const AccessMethodsPage({super.key});
  @override
  State<AccessMethodsPage> createState() => _AccessMethodsPageState();
}

class _AccessMethodsPageState extends State<AccessMethodsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthStore>().loadAccessMethods();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final auth = context.watch<AuthStore>();
    final methods = auth.methods;
    if (auth.step != AuthStep.login) return const AuthFlowPage();
    return Scaffold(
      appBar: AppBar(title: const Text('Métodos de acesso')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(auth.userEmail ?? '', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'Seus métodos de acesso compartilham a mesma conta e o mesmo histórico.',
              ),
              const SizedBox(height: AppSpacing.lg),
              AuthFeedback(error: auth.errorMessage, notice: auth.notice),
              if (auth.isLoading) const LinearProgressIndicator(),
              if (methods == null && !auth.isLoading)
                OutlinedButton(
                  onPressed: auth.loadAccessMethods,
                  child: const Text('Tentar novamente'),
                ),
              if (methods != null) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.password_rounded),
                  title: const Text('E-mail e senha'),
                  subtitle: Text(
                    methods.hasPassword
                        ? 'Senha definida'
                        : 'Senha ainda não definida',
                  ),
                ),
                if (!methods.hasPassword) ...[
                  const Text(
                    'Enviaremos um código ao seu e-mail para definir a primeira senha. Ao concluir, suas sessões serão encerradas.',
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton(
                    onPressed: auth.isLoading
                        ? null
                        : () => auth.showStep(AuthStep.forgotPassword),
                    child: const Text('Definir senha'),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.account_circle_outlined),
                  title: const Text('Google'),
                  subtitle: Text(
                    methods.googleLinked
                        ? 'Conectado à sua conta'
                        : 'Ainda não conectado',
                  ),
                ),
                if (!methods.googleLinked)
                  GoogleAuthButton(
                    label: 'Conectar Google',
                    onPressed: auth.isLoading
                        ? null
                        : () => auth.signInWithGoogle(connect: true),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
