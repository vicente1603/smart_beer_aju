import 'package:smart_beer_aju/src/core/routes/route_names.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppRoutes {
  static void goToRoot(BuildContext context) {
    context.goNamed(RouteNames.root);
  }

  static void goToLogin(BuildContext context, {bool replace = false}) {
    if (replace) {
      context.goNamed(RouteNames.login);
    } else {
      context.pushNamed(RouteNames.login);
    }
  }

  static void goToRegister(BuildContext context, {bool replace = false}) {
    if (replace) {
      context.goNamed(RouteNames.register);
    } else {
      context.pushNamed(RouteNames.register);
    }
  }

  static void goToForgotPassword(BuildContext context) {
    context.pushNamed(RouteNames.forgotPassword);
  }

  static void goToHome(BuildContext context) {
    context.pushNamed(RouteNames.home);
  }
}
