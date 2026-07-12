import 'package:flutter/material.dart';

import 'core/app_routes.dart';
import 'core/auth_store.dart';
import 'pages/home.dart';
import 'pages/login.dart';

class RouteGenerator {
  static final Set<String> _publicRoutes = {AppRoutes.login};

  static Route<dynamic> generateRoute(RouteSettings settings) {
    final routeName = settings.name ?? AppRoutes.home;
    final isPublic = _publicRoutes.contains(routeName);
    final isAuthed = AuthStore.instance.isAuthenticated;

    if (!isPublic && !isAuthed) {
      return MaterialPageRoute(builder: (_) => const LoginPage());
    }

    switch (routeName) {
      case AppRoutes.login:
        return MaterialPageRoute(builder: (_) => const LoginPage());
      case AppRoutes.home:
      default:
        return MaterialPageRoute(builder: (_) => const HomePage());
    }
  }
}
