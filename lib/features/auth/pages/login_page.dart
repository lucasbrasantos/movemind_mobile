import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../widgets/auth_shell.dart';
import '../widgets/google_auth_button.dart';
import '../widgets/auth_feedback.dart';
import '../../../app/theme/app_tokens.dart';
import '../providers/auth_store.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _passwordVisible = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.read<AuthStore>();
    if (auth.step == AuthStep.googleLink &&
        auth.linkEmail != null &&
        _emailController.text != auth.linkEmail) {
      _emailController.text = auth.linkEmail!;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (context.read<AuthStore>().isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    await context.read<AuthStore>().login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final auth = context.watch<AuthStore>();
    final linking = auth.step == AuthStep.googleLink;
    return AuthShell(
      keyPrefix: 'login',
      title: linking ? 'Conecte seus acessos' : 'Bem-vindo de volta',
      subtitle: linking
          ? 'Entre na conta existente para conectar o Google e manter seu histórico.'
          : 'Entre para continuar seu ritmo.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthFeedback(notice: auth.notice),
            Text('E-mail', style: theme.textTheme.labelLarge),
            const SizedBox(height: AppSpacing.sm),
            Semantics(
              label: 'E-mail',
              child: TextFormField(
                controller: _emailController,
                readOnly: linking && auth.linkEmail != null,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                autovalidateMode: AutovalidateMode.onUnfocus,
                decoration: const InputDecoration(
                  hintText: 'seu@email.com',
                  prefixIcon: Icon(Icons.mail_outline),
                ),
                validator: (value) {
                  final email = value?.trim() ?? '';
                  if (email.isEmpty) {
                    return 'Informe o e-mail.';
                  }
                  if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
                    return 'Informe um e-mail válido.';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('Senha', style: theme.textTheme.labelLarge),
            const SizedBox(height: AppSpacing.sm),
            Semantics(
              label: 'Senha',
              child: TextFormField(
                controller: _passwordController,
                obscureText: !_passwordVisible,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                autovalidateMode: AutovalidateMode.onUnfocus,
                onFieldSubmitted: (_) => _handleLogin(),
                decoration: InputDecoration(
                  hintText: 'Digite sua senha',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    tooltip: _passwordVisible
                        ? 'Ocultar senha'
                        : 'Mostrar senha',
                    onPressed: () => setState(() {
                      _passwordVisible = !_passwordVisible;
                    }),
                    icon: Icon(
                      _passwordVisible
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                ),
                validator: (value) =>
                    value == null || value.isEmpty ? 'Informe a senha.' : null,
              ),
            ),
            if (auth.errorMessage != null) ...[
              const SizedBox(height: AppSpacing.lg),
              Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: scheme.errorContainer,
                    borderRadius: BorderRadius.circular(AppRadii.control),
                  ),
                  child: Text(
                    auth.errorMessage!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onErrorContainer,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            ElevatedButton(
              onPressed: auth.isLoading ? null : _handleLogin,
              style: ElevatedButton.styleFrom(shape: const StadiumBorder()),
              child: auth.status == AuthStatus.authenticating
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: scheme.primary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          'Entrando…',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: scheme.onSurface,
                          ),
                        ),
                      ],
                    )
                  : Text(
                      linking ? 'Entrar e conectar Google' : 'Entrar',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: scheme.onPrimary,
                      ),
                    ),
            ),
            TextButton(
              onPressed: auth.isLoading
                  ? null
                  : () => auth.showStep(AuthStep.forgotPassword),
              child: const Text('Esqueci minha senha'),
            ),
            if (!linking) ...[
              const SizedBox(height: AppSpacing.md),
              GoogleAuthButton(
                onPressed: auth.isLoading
                    ? null
                    : () => auth.signInWithGoogle(),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: auth.isLoading
                    ? null
                    : () => auth.showStep(AuthStep.register),
                child: const Text('Criar conta'),
              ),
            ] else
              TextButton(
                onPressed: () => auth.cancelFlow(),
                child: const Text('Cancelar vínculo'),
              ),
          ],
        ),
      ),
    );
  }
}
