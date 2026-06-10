import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:smart_beer_aju/src/core/logging/logger_provider.dart';
import 'package:smart_beer_aju/src/core/result/failure.dart';
import 'package:smart_beer_aju/src/core/routes/app_routes.dart';
import 'package:smart_beer_aju/src/core/validators.dart';

import 'package:smart_beer_aju/src/features/auth/di/auth_providers.dart';
import 'package:smart_beer_aju/src/features/auth/domain/entities/login_entity.dart';

import 'package:smart_beer_aju/src/shared/widgets/buttons/buttons.dart';
import 'package:smart_beer_aju/src/shared/widgets/forms/form_field_label_widget.dart';
import 'package:smart_beer_aju/src/shared/widgets/inputs/input_widget.dart';
import 'package:smart_beer_aju/src/shared/widgets/inputs/password_input_widget.dart';
import 'package:smart_beer_aju/src/shared/widgets/states/loading_state_widget.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  late final _logger = ref.read(loggerProvider);

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  Future<void> _onLoginPressed() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final auth = ref.read(authNotifierProvider.notifier);

    _logger.info('Login attempt: ${_emailController.text.trim()}');

    await auth.signIn(
      LoginEntity(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authNotifierProvider, (previous, next) {
      next.whenOrNull(
        data: (user) {
          if (!mounted) return;

          if (user != null) {
            _logger.info('Login success: ${_emailController.text.trim()}');

            Fluttertoast.showToast(msg: 'Login realizado com sucesso');

            AppRoutes.goToRoot(context);
          } else {
            Fluttertoast.showToast(msg: 'Usuário não encontrado');
          }
        },
        error: (err, _) {
          if (!mounted) return;

          final message = err is Failure ? err.message : err.toString();

          _logger.error('Login error', error: err);

          Fluttertoast.showToast(msg: message);
        },
      );
    });

    final authState = ref.watch(authNotifierProvider);
    final colorScheme = Theme.of(context).colorScheme;

    if (authState.isLoading) {
      return const Scaffold(body: LoadingStateWidget(message: "Entrando..."));
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SizedBox(height: 64.0),
                Center(
                  child: Column(
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.all(16.0),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withAlpha(20),
                          borderRadius: BorderRadius.circular(24.0),
                        ),
                        child: Icon(
                          Icons.local_drink_sharp,
                          color: colorScheme.primary,
                          size: 40.0,
                        ),
                      ),
                      const SizedBox(height: 24.0),
                      Text(
                        "Smart Beer Aju",
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 28.0,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 48.0),
                const Padding(
                  padding: EdgeInsets.only(bottom: 8.0, left: 4.0),
                  child: FormFieldLabelWidget(label: "E-MAIL", fontSize: 11.0),
                ),
                InputWidget(
                  controller: _emailController,
                  hint: "seu@email.com",
                  validator: Validators.multiple([
                    Validators.required,
                    Validators.email,
                  ]),
                  prefixIcon: Icon(
                    Icons.email_outlined,
                    color: colorScheme.primary,
                    size: 20.0,
                  ),
                ),
                const SizedBox(height: 24.0),
                const Padding(
                  padding: EdgeInsets.only(bottom: 8.0, left: 4.0),
                  child: FormFieldLabelWidget(label: "SENHA", fontSize: 11.0),
                ),
                PasswordInputWidget(
                  controller: _passwordController,
                  validator: (value) {
                    return Validators.required(
                      value,
                      message: "A senha é obrigatória",
                    );
                  },
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButtonWidget(
                    onTap: () => AppRoutes.goToForgotPassword(context),
                    text: 'Esqueceu sua senha?',
                  ),
                ),
                const SizedBox(height: 16.0),
                ButtonWidget(
                  onPressed: _onLoginPressed,
                  label: "Entrar",
                  isFullWidth: true,
                ),        
                const SizedBox(height: 48.0),
                Align(
                  alignment: Alignment.center,
                  child: Column(
                    children: <Widget>[
                      Text(
                        "Não tem uma conta?",
                        style: GoogleFonts.plusJakartaSans(
                          color: colorScheme.onSurface.withAlpha(150),
                          fontSize: 14.0,
                        ),
                      ),
                      TextButtonWidget(
                        onTap: () {
                          AppRoutes.goToRegister(context, replace: true);
                        },
                        text: 'Cadastre-se',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

}
