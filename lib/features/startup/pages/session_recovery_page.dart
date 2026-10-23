import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../auth/providers/auth_store.dart';
import 'session_loading_page.dart';

class SessionRecoveryPage extends StatelessWidget {
  const SessionRecoveryPage({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthStore>();
    return SessionLoadingPage(
      error: auth.errorMessage,
      onRetry: auth.initialize,
      onSignOut: auth.logout,
    );
  }
}
