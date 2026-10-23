import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../providers/auth_store.dart';
import '../widgets/auth_shell.dart';
import '../widgets/auth_feedback.dart';
import '../widgets/auth_labeled_field.dart';
import 'login_page.dart';

class AuthFlowPage extends StatefulWidget {
  const AuthFlowPage({super.key, this.initialStep});
  final AuthStep? initialStep;
  @override
  State<AuthFlowPage> createState() => _AuthFlowPageState();
}

class _AuthFlowPageState extends State<AuthFlowPage> {
  @override
  void initState() {
    super.initState();
    if (widget.initialStep != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<AuthStore>().showStep(widget.initialStep!);
      });
    }
  }

  Future<void> _back() async {
    AppFeedback.clear(context);
    await context.read<AuthStore>().cancelFlow();
    if (mounted && Navigator.canPop(context)) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthStore>();
    return PopScope(
      canPop: auth.step == AuthStep.login,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_back());
      },
      child: switch (auth.step) {
        AuthStep.login || AuthStep.googleLink => const LoginPage(),
        _ => _AuthForm(
          key: ValueKey(auth.step),
          step: auth.step,
          onBack: _back,
        ),
      },
    );
  }
}

class _AuthForm extends StatefulWidget {
  const _AuthForm({super.key, required this.step, required this.onBack});
  final AuthStep step;
  final VoidCallback onBack;
  @override
  State<_AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<_AuthForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  final _code = TextEditingController();
  Timer? _timer;
  bool _showPassword = false;
  bool _showConfirmation = false;
  bool get _registration => widget.step == AuthStep.register;
  bool get _recovery => widget.step == AuthStep.resetPassword;
  bool get _hasCode => widget.step == AuthStep.confirmEmail || _recovery;
  @override
  void initState() {
    super.initState();
    if (_hasCode) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_email.text.isEmpty && widget.step == AuthStep.forgotPassword) {
      _email.text = context.read<AuthStore>().userEmail ?? '';
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in [_name, _email, _password, _confirmation, _code]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthStore>();
    if (auth.isLoading || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    switch (widget.step) {
      case AuthStep.register:
        await auth.register(
          name: _name.text,
          email: _email.text,
          password: _password.text,
        );
      case AuthStep.confirmEmail:
        await auth.confirmEmail(_code.text);
      case AuthStep.forgotPassword:
        await auth.forgotPassword(_email.text);
      case AuthStep.resetPassword:
        await auth.resetPassword(_code.text, _password.text);
      case AuthStep.googleName:
        await auth.completeGoogleName(_name.text);
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final auth = context.watch<AuthStore>();
    final pending = auth.challenge;
    final seconds =
        pending?.resendAt.difference(DateTime.now().toUtc()).inSeconds ?? 0;
    final expired =
        pending != null && !pending.expiresAt.isAfter(DateTime.now().toUtc());
    final (title, subtitle, action) = switch (widget.step) {
      AuthStep.register => (
        'Crie sua conta',
        'Seu primeiro passo para cuidar do seu ritmo.',
        'Criar conta',
      ),
      AuthStep.confirmEmail => (
        'Confirme seu e-mail',
        'Digite o código de seis dígitos enviado para ${pending?.maskedEmail ?? 'seu e-mail'}.',
        'Confirmar e entrar',
      ),
      AuthStep.forgotPassword => (
        'Recupere seu acesso',
        'Vamos enviar um código para você definir uma nova senha.',
        'Enviar código',
      ),
      AuthStep.resetPassword => (
        'Defina sua senha',
        'Use o código enviado para ${pending?.maskedEmail ?? 'seu e-mail'} e escolha sua senha.',
        'Salvar nova senha',
      ),
      _ => (
        'Como podemos chamar você?',
        'Só falta seu nome para criar sua conta com Google.',
        'Concluir cadastro',
      ),
    };
    return AuthShell(
      title: title,
      subtitle: subtitle,
      onBack: widget.onBack,
      child: AutofillGroup(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthFeedback(error: auth.errorMessage, notice: auth.notice),
              if (_registration || widget.step == AuthStep.googleName) ...[
                AuthLabeledField(
                  label: 'Nome completo',
                  child: TextFormField(
                    key: const Key('auth.name'),
                    controller: _name,
                    decoration: const InputDecoration(counterText: ''),
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    textInputAction: TextInputAction.next,
                    maxLength: 200,
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Informe seu nome completo.'
                        : null,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (_registration || widget.step == AuthStep.forgotPassword) ...[
                AuthLabeledField(
                  label: 'E-mail',
                  child: TextFormField(
                    key: const Key('auth.email'),
                    controller: _email,
                    decoration: const InputDecoration(
                      hintText: 'seu@email.com',
                      counterText: '',
                    ),
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    maxLength: 256,
                    validator: (v) =>
                        RegExp(
                          r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                        ).hasMatch(v?.trim() ?? '')
                        ? null
                        : 'Informe um e-mail válido.',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (_hasCode) ...[
                AuthLabeledField(
                  label: 'Código de seis dígitos',
                  child: TextFormField(
                    key: const Key('auth.code'),
                    controller: _code,
                    decoration: const InputDecoration(),
                    keyboardType: TextInputType.number,
                    textInputAction: _recovery
                        ? TextInputAction.next
                        : TextInputAction.done,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    validator: (v) => v?.length == 6
                        ? null
                        : 'Digite os seis dígitos do código.',
                    onFieldSubmitted: (_) {
                      if (!_recovery) _submit();
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  expired
                      ? 'Código expirado. Solicite outro para continuar.'
                      : 'O código é válido por cinco minutos.',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (_registration || _recovery) ...[
                AuthLabeledField(
                  label: 'Senha',
                  child: TextFormField(
                    key: const Key('auth.password'),
                    controller: _password,
                    obscureText: !_showPassword,
                    autofillHints: const [AutofillHints.newPassword],
                    textInputAction: TextInputAction.next,
                    validator: validateNewPassword,
                    decoration: InputDecoration(
                      suffixIcon: IconButton(
                        tooltip: _showPassword
                            ? 'Ocultar senha'
                            : 'Mostrar senha',
                        onPressed: () =>
                            setState(() => _showPassword = !_showPassword),
                        icon: Icon(
                          _showPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Use pelo menos 8 caracteres, com maiúscula, minúscula, número e símbolo.',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                AuthLabeledField(
                  label: 'Confirmar senha',
                  child: TextFormField(
                    key: const Key('auth.confirm_password'),
                    controller: _confirmation,
                    obscureText: !_showConfirmation,
                    autofillHints: const [AutofillHints.newPassword],
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    validator: (v) =>
                        v == _password.text && v?.isNotEmpty == true
                        ? null
                        : 'As senhas precisam ser iguais.',
                    decoration: InputDecoration(
                      suffixIcon: IconButton(
                        tooltip: _showConfirmation
                            ? 'Ocultar confirmação'
                            : 'Mostrar confirmação',
                        onPressed: () => setState(
                          () => _showConfirmation = !_showConfirmation,
                        ),
                        icon: Icon(
                          _showConfirmation
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              FilledButton(
                onPressed: auth.isLoading || (_hasCode && expired)
                    ? null
                    : _submit,
                child: Text(auth.isLoading ? 'Aguarde…' : action),
              ),
              if (_hasCode)
                TextButton(
                  onPressed: auth.isLoading || seconds > 0 ? null : auth.resend,
                  child: Text(
                    seconds > 0
                        ? 'Reenviar em ${seconds + 1}s'
                        : 'Reenviar código',
                  ),
                ),
              TextButton(
                onPressed: widget.onBack,
                child: const Text('Voltar para entrar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String? validateNewPassword(String? value) {
  final p = value ?? '';
  if (p.length < 8 ||
      p.length > 128 ||
      !RegExp(r'[A-Z]').hasMatch(p) ||
      !RegExp(r'[a-z]').hasMatch(p) ||
      !RegExp(r'[0-9]').hasMatch(p) ||
      !RegExp(r'[^a-zA-Z0-9]').hasMatch(p)) {
    return 'Use de 8 a 128 caracteres com maiúscula, minúscula, número e símbolo.';
  }
  return null;
}
