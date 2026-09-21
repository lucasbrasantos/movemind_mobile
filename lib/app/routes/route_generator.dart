import 'package:flutter/material.dart';

import '../../features/auth/pages/login_page.dart';
import '../../features/home/pages/home_page.dart';
import 'app_routes.dart';

class RouteGenerator {
  static final Set<String> _publicRoutes = {AppRoutes.login};

  static Route<dynamic> generateRoute(
    RouteSettings settings, {
    required bool isAuthenticated,
  }) {
    final routeName = settings.name ?? AppRoutes.home;
    final isPublic = _publicRoutes.contains(routeName);
    if (routeName == AppRoutes.login && isAuthenticated) {
      return MaterialPageRoute(builder: (_) => const HomePage());
    }
    if (!isPublic && !isAuthenticated) {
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
