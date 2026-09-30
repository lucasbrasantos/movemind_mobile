import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_images.dart';
import '../../../app/theme/app_tokens.dart';
import '../providers/auth_store.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // Controla a sobreposicao da foto ao inicio do formulario.
  static const _formOverlap = 4.0;
  static const _photoFadeIntoForm = 84.0;
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _passwordVisible = false;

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

    final isDark = theme.brightness == Brightness.dark;
    final scrimAlphas = isDark
        ? const [0.48, 0.60, 1.0]
        : const [0.72, 0.80, 1.0];
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1);
            final minimumHeroHeight = 260.0 + (textScale - 1).clamp(0, 2) * 300;
            final heroHeight = (constraints.maxHeight * 0.42).clamp(
              minimumHeroHeight,
              minimumHeroHeight > 360 ? minimumHeroHeight : 360.0,
            );
            final formOverlap = (heroHeight - minimumHeroHeight).clamp(
              0.0,
              _formOverlap,
            );
            return SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Stack(
                        children: [
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            height: heroHeight + _photoFadeIntoForm,
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: Image.asset(
                                    AppImages.loginHero,
                                    key: const Key('login.hero'),
                                    fit: BoxFit.cover,
                                    alignment: Alignment.topCenter,
                                    excludeFromSemantics: true,
                                  ),
                                ),
                                Positioned.fill(
                                  child: DecoratedBox(
                                    key: const Key('login.scrim'),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          theme.scaffoldBackgroundColor
                                              .withValues(
                                                alpha: scrimAlphas[0],
                                              ),
                                          theme.scaffoldBackgroundColor
                                              .withValues(
                                                alpha: scrimAlphas[1],
                                              ),
                                          theme.scaffoldBackgroundColor
                                              .withValues(
                                                alpha: scrimAlphas[2],
                                              ),
                                        ],
                                        // Ajuste o ponto intermediario para antecipar ou atrasar o fade.
                                        stops: const [0, 0.55, 1],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            children: [
                              SizedBox(
                                height: heroHeight - formOverlap,
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    AppSpacing.xl,
                                    AppSpacing.xl,
                                    AppSpacing.xl,
                                    AppSpacing.lg,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Align(
                                        alignment: Alignment.topCenter,
                                        child: Image.asset(
                                          AppImages.logoHorizontal(
                                            theme.brightness,
                                          ),
                                          key: const Key('login.logo'),
                                          width: 200,
                                          fit: BoxFit.contain,
                                          semanticLabel: 'MoveMind',
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        'Bem-vindo de volta',
                                        style: theme.textTheme.headlineMedium,
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                      Text(
                                        'Entre para continuar seu ritmo.',
                                        style: theme.textTheme.bodyLarge
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Container(
                                key: const Key('login.form'),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.xl,
                                ),
                                padding: const EdgeInsets.all(AppSpacing.xl),
                                decoration: BoxDecoration(
                                  color: scheme.surface.withValues(alpha: 0.96),
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.card,
                                  ),
                                  border: Border.all(
                                    color: scheme.outlineVariant,
                                  ),
                                ),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Text(
                                        'E-mail',
                                        style: theme.textTheme.labelLarge,
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                      Semantics(
                                        label: 'E-mail',
                                        child: TextFormField(
                                          controller: _emailController,
                                          keyboardType:
                                              TextInputType.emailAddress,
                                          textInputAction: TextInputAction.next,
                                          autofillHints: const [
                                            AutofillHints.email,
                                          ],
                                          autovalidateMode:
                                              AutovalidateMode.onUnfocus,
                                          decoration: const InputDecoration(
                                            hintText: 'seu@email.com',
                                            prefixIcon: Icon(
                                              Icons.mail_outline,
                                            ),
                                          ),
                                          validator: (value) {
                                            final email = value?.trim() ?? '';
                                            if (email.isEmpty) {
                                              return 'Informe o e-mail.';
                                            }
                                            if (!RegExp(
                                              r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                                            ).hasMatch(email)) {
                                              return 'Informe um e-mail válido.';
                                            }
                                            return null;
                                          },
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.xl),
                                      Text(
                                        'Senha',
                                        style: theme.textTheme.labelLarge,
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                      Semantics(
                                        label: 'Senha',
                                        child: TextFormField(
                                          controller: _passwordController,
                                          obscureText: !_passwordVisible,
                                          textInputAction: TextInputAction.done,
                                          autofillHints: const [
                                            AutofillHints.password,
                                          ],
                                          autovalidateMode:
                                              AutovalidateMode.onUnfocus,
                                          onFieldSubmitted: (_) =>
                                              _handleLogin(),
                                          decoration: InputDecoration(
                                            hintText: 'Digite sua senha',
                                            prefixIcon: const Icon(
                                              Icons.lock_outline,
                                            ),
                                            suffixIcon: IconButton(
                                              tooltip: _passwordVisible
                                                  ? 'Ocultar senha'
                                                  : 'Mostrar senha',
                                              onPressed: () => setState(() {
                                                _passwordVisible =
                                                    !_passwordVisible;
                                              }),
                                              icon: Icon(
                                                _passwordVisible
                                                    ? Icons
                                                          .visibility_off_outlined
                                                    : Icons.visibility_outlined,
                                              ),
                                            ),
                                          ),
                                          validator: (value) =>
                                              value == null || value.isEmpty
                                              ? 'Informe a senha.'
                                              : null,
                                        ),
                                      ),
                                      if (auth.errorMessage != null) ...[
                                        const SizedBox(height: AppSpacing.lg),
                                        Semantics(
                                          liveRegion: true,
                                          child: Container(
                                            padding: const EdgeInsets.all(
                                              AppSpacing.md,
                                            ),
                                            decoration: BoxDecoration(
                                              color: scheme.errorContainer,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppRadii.control,
                                                  ),
                                            ),
                                            child: Text(
                                              auth.errorMessage!,
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                    color:
                                                        scheme.onErrorContainer,
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: AppSpacing.xl),
                                      ElevatedButton(
                                        onPressed: auth.isLoading
                                            ? null
                                            : _handleLogin,
                                        style: ElevatedButton.styleFrom(
                                          shape: const StadiumBorder(),
                                        ),
                                        child:
                                            auth.status ==
                                                AuthStatus.authenticating
                                            ? Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  SizedBox(
                                                    width: 18,
                                                    height: 18,
                                                    child:
                                                        CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                          color: scheme.primary,
                                                        ),
                                                  ),
                                                  const SizedBox(
                                                    width: AppSpacing.sm,
                                                  ),
                                                  Text(
                                                    'Entrando…',
                                                    style: theme
                                                        .textTheme
                                                        .labelLarge
                                                        ?.copyWith(
                                                          color:
                                                              scheme.onSurface,
                                                        ),
                                                  ),
                                                ],
                                              )
                                            : const Text('Entrar'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.xl,
                          AppSpacing.xxl,
                          AppSpacing.xl,
                          AppSpacing.xl,
                        ),
                        child: Text(
                          'Seus dados permanecem protegidos.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
