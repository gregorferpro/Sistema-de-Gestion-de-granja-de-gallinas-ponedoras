import 'package:flutter/material.dart';
import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../core/constants/api_constants.dart';
import '../../core/responsive/responsive_layout.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/brand_logo.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/google_sign_in_button.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({this.nextPath, this.autoGoogleSignIn = false, super.key});

  final String? nextPath;
  final bool autoGoogleSignIn;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _registerFormKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _registerFullNameController = TextEditingController();
  final _registerUsernameController = TextEditingController();
  final _registerPhoneController = TextEditingController();
  final _registerAddressController = TextEditingController();
  final _registerEmailController = TextEditingController();
  final _registerPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureRegisterPassword = true;
  bool _showManualRegister = false;
  bool _autoGoogleTriggered = false;
  bool _handlingGoogleAccount = false;
  StreamSubscription<GoogleSignInAccount?>? _googleAccountSubscription;

  String get _configuredGoogleClientId => ApiConstants.googleWebClientId.trim();

  bool get _isGoogleClientConfigured {
    final configuredClientId = _configuredGoogleClientId;
    if (configuredClientId.isEmpty ||
        !configuredClientId.contains('.apps.googleusercontent.com')) {
      return false;
    }

    final normalized = configuredClientId.toUpperCase();
    return !normalized.contains('YOUR_') &&
        !normalized.contains('TU_') &&
        !normalized.contains('CLIENT_ID') &&
        !normalized.contains('GOOGLE_WEB_CLIENT_ID') &&
        !normalized.contains('CHANGE_ME');
  }

  late final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: _isGoogleClientConfigured ? _configuredGoogleClientId : null,
    scopes: const ['email', 'profile'],
  );

  @override
  void initState() {
    super.initState();
    _googleAccountSubscription = _googleSignIn.onCurrentUserChanged.listen((
      account,
    ) {
      if (account == null) return;
      unawaited(_handleGoogleAccount(account));
    });
  }

  @override
  void dispose() {
    _googleAccountSubscription?.cancel();
    _usernameController.dispose();
    _passwordController.dispose();
    _registerFullNameController.dispose();
    _registerUsernameController.dispose();
    _registerPhoneController.dispose();
    _registerAddressController.dispose();
    _registerEmailController.dispose();
    _registerPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final authController = context.read<AuthController>();
    final success = await authController.login(
      usernameOrEmail: _usernameController.text.trim(),
      contrasena: _passwordController.text,
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesión iniciada correctamente')),
      );
      _goAfterLogin(authController);
    }
  }

  Future<void> _submitGoogle() async {
    if (!_isGoogleClientConfigured) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Google no está configurado. Ejecuta Flutter con --dart-define=GOOGLE_WEB_CLIENT_ID=tu_client_id_web.apps.googleusercontent.com',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (kIsWeb) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'En web usa el botón oficial de Google que aparece en el formulario.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      await _googleSignIn.signOut();
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return;

      await _handleGoogleAccount(googleUser);
    } catch (error) {
      final errorText = error.toString().toLowerCase();
      final isInvalidClient =
          errorText.contains('invalid_client') ||
          errorText.contains('oauth client') ||
          errorText.contains('client was not found');
      final isPopupBlocked =
          errorText.contains('popup') ||
          errorText.contains('closed_by_user') ||
          errorText.contains('access_denied');
      final isPeopleApiDisabled =
          errorText.contains('people api') &&
          (errorText.contains('disabled') ||
              errorText.contains('permission_denied'));
      final rawError = error.toString();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isInvalidClient
                ? 'Google OAuth no está configurado correctamente. Verifica GOOGLE_WEB_CLIENT_ID, GOOGLE_CLIENT_ID y agrega http://localhost:55005 y http://127.0.0.1:55005 en Authorized JavaScript origins.'
                : isPeopleApiDisabled
                ? 'Debes habilitar People API en tu proyecto de Google Cloud y esperar unos minutos para que propague el cambio.'
                : isPopupBlocked
                ? 'Google fue cancelado o el popup fue bloqueado por el navegador. Habilita popups para localhost y vuelve a intentar.'
                : 'No se pudo iniciar sesión con Google: $rawError',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _handleGoogleAccount(GoogleSignInAccount googleUser) async {
    if (_handlingGoogleAccount) return;
    _handlingGoogleAccount = true;
    final authController = context.read<AuthController>();

    try {
      final googleAuth = await googleUser.authentication;
      final idToken = googleAuth.idToken;

      if (idToken == null || idToken.trim().isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Google no entregó el token de identidad. Recarga la página y usa el botón oficial de Google.',
            ),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final success = await authController.googleLogin(idToken: idToken);

      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sesión iniciada con Google')),
        );
        _goAfterLogin(authController);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(authController.errorMessage ?? 'Error desconocido'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo iniciar sesión con Google: $error'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      _handlingGoogleAccount = false;
    }
  }

  void _togglePasswordVisibility() {
    setState(() => _obscurePassword = !_obscurePassword);
  }

  void _toggleManualRegister() {
    setState(() => _showManualRegister = !_showManualRegister);
  }

  void _toggleRegisterPasswordVisibility() {
    setState(() => _obscureRegisterPassword = !_obscureRegisterPassword);
  }

  Future<void> _submitManualRegister() async {
    if (!_registerFormKey.currentState!.validate()) return;

    final authController = context.read<AuthController>();
    final nombreCompleto = _registerFullNameController.text.trim();
    final split = nombreCompleto
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    final nombres = split.isEmpty ? '' : split.first;
    final apellidos = split.length <= 1 ? '' : split.sublist(1).join(' ');

    final success = await authController.registerClient(
      usuario: _registerUsernameController.text.trim(),
      correo: _registerEmailController.text.trim(),
      contrasena: _registerPasswordController.text,
      nombres: nombres,
      apellidos: apellidos,
      telefono: _registerPhoneController.text.trim(),
      direccion: _registerAddressController.text.trim(),
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cuenta creada correctamente')),
      );
      _goAfterLogin(authController);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(authController.errorMessage ?? 'No se pudo registrar'),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _goAfterLogin(AuthController authController) {
    final rol = (authController.currentUser?.rol ?? authController.userRole)
        ?.toUpperCase();
    final next = widget.nextPath?.trim();

    if (rol == 'CLIENT' && next != null && next.isNotEmpty) {
      context.go(next);
      return;
    }

    context.go(authController.homePath);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.autoGoogleSignIn || _autoGoogleTriggered) return;
    _autoGoogleTriggered = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _submitGoogle();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ResponsiveLayout(
        mobile: _MobileLoginLayout(
          formKey: _formKey,
          registerFormKey: _registerFormKey,
          usernameController: _usernameController,
          passwordController: _passwordController,
          registerFullNameController: _registerFullNameController,
          registerUsernameController: _registerUsernameController,
          registerPhoneController: _registerPhoneController,
          registerAddressController: _registerAddressController,
          registerEmailController: _registerEmailController,
          registerPasswordController: _registerPasswordController,
          obscurePassword: _obscurePassword,
          obscureRegisterPassword: _obscureRegisterPassword,
          showManualRegister: _showManualRegister,
          onTogglePasswordVisibility: _togglePasswordVisibility,
          onToggleRegisterPasswordVisibility: _toggleRegisterPasswordVisibility,
          onToggleManualRegister: _toggleManualRegister,
          onSubmit: _submit,
          onSubmitManualRegister: _submitManualRegister,
          onSubmitGoogle: _submitGoogle,
        ),
        tablet: _SplitLoginLayout(
          formKey: _formKey,
          registerFormKey: _registerFormKey,
          usernameController: _usernameController,
          passwordController: _passwordController,
          registerFullNameController: _registerFullNameController,
          registerUsernameController: _registerUsernameController,
          registerPhoneController: _registerPhoneController,
          registerAddressController: _registerAddressController,
          registerEmailController: _registerEmailController,
          registerPasswordController: _registerPasswordController,
          obscurePassword: _obscurePassword,
          obscureRegisterPassword: _obscureRegisterPassword,
          showManualRegister: _showManualRegister,
          onTogglePasswordVisibility: _togglePasswordVisibility,
          onToggleRegisterPasswordVisibility: _toggleRegisterPasswordVisibility,
          onToggleManualRegister: _toggleManualRegister,
          onSubmit: _submit,
          onSubmitManualRegister: _submitManualRegister,
          onSubmitGoogle: _submitGoogle,
          compact: true,
          leftFlex: 11,
          rightFlex: 9,
        ),
        desktop: _SplitLoginLayout(
          formKey: _formKey,
          registerFormKey: _registerFormKey,
          usernameController: _usernameController,
          passwordController: _passwordController,
          registerFullNameController: _registerFullNameController,
          registerUsernameController: _registerUsernameController,
          registerPhoneController: _registerPhoneController,
          registerAddressController: _registerAddressController,
          registerEmailController: _registerEmailController,
          registerPasswordController: _registerPasswordController,
          obscurePassword: _obscurePassword,
          obscureRegisterPassword: _obscureRegisterPassword,
          showManualRegister: _showManualRegister,
          onTogglePasswordVisibility: _togglePasswordVisibility,
          onToggleRegisterPasswordVisibility: _toggleRegisterPasswordVisibility,
          onToggleManualRegister: _toggleManualRegister,
          onSubmit: _submit,
          onSubmitManualRegister: _submitManualRegister,
          onSubmitGoogle: _submitGoogle,
          leftFlex: 12,
          rightFlex: 10,
        ),
      ),
    );
  }
}

class _SplitLoginLayout extends StatelessWidget {
  const _SplitLoginLayout({
    required this.formKey,
    required this.registerFormKey,
    required this.usernameController,
    required this.passwordController,
    required this.registerFullNameController,
    required this.registerUsernameController,
    required this.registerPhoneController,
    required this.registerAddressController,
    required this.registerEmailController,
    required this.registerPasswordController,
    required this.obscurePassword,
    required this.obscureRegisterPassword,
    required this.showManualRegister,
    required this.onTogglePasswordVisibility,
    required this.onToggleRegisterPasswordVisibility,
    required this.onToggleManualRegister,
    required this.onSubmit,
    required this.onSubmitManualRegister,
    required this.onSubmitGoogle,
    required this.leftFlex,
    required this.rightFlex,
    this.compact = false,
  });

  final GlobalKey<FormState> formKey;
  final GlobalKey<FormState> registerFormKey;
  final TextEditingController usernameController;
  final TextEditingController passwordController;
  final TextEditingController registerFullNameController;
  final TextEditingController registerUsernameController;
  final TextEditingController registerPhoneController;
  final TextEditingController registerAddressController;
  final TextEditingController registerEmailController;
  final TextEditingController registerPasswordController;
  final bool obscurePassword;
  final bool obscureRegisterPassword;
  final bool showManualRegister;
  final VoidCallback onTogglePasswordVisibility;
  final VoidCallback onToggleRegisterPasswordVisibility;
  final VoidCallback onToggleManualRegister;
  final VoidCallback onSubmit;
  final Future<void> Function() onSubmitManualRegister;
  final VoidCallback onSubmitGoogle;
  final int leftFlex;
  final int rightFlex;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: leftFlex,
          child: _InstitutionalPanel(compact: compact),
        ),
        Expanded(
          flex: rightFlex,
          child: _FormStage(
            horizontalPadding: compact ? 30 : 52,
            child: _LoginCard(
              formKey: formKey,
              registerFormKey: registerFormKey,
              usernameController: usernameController,
              passwordController: passwordController,
              registerFullNameController: registerFullNameController,
              registerUsernameController: registerUsernameController,
              registerPhoneController: registerPhoneController,
              registerAddressController: registerAddressController,
              registerEmailController: registerEmailController,
              registerPasswordController: registerPasswordController,
              obscurePassword: obscurePassword,
              obscureRegisterPassword: obscureRegisterPassword,
              showManualRegister: showManualRegister,
              onTogglePasswordVisibility: onTogglePasswordVisibility,
              onToggleRegisterPasswordVisibility:
                  onToggleRegisterPasswordVisibility,
              onToggleManualRegister: onToggleManualRegister,
              onSubmit: onSubmit,
              onSubmitManualRegister: onSubmitManualRegister,
              onSubmitGoogle: onSubmitGoogle,
              compact: compact,
            ),
          ),
        ),
      ],
    );
  }
}

class _MobileLoginLayout extends StatelessWidget {
  const _MobileLoginLayout({
    required this.formKey,
    required this.registerFormKey,
    required this.usernameController,
    required this.passwordController,
    required this.registerFullNameController,
    required this.registerUsernameController,
    required this.registerPhoneController,
    required this.registerAddressController,
    required this.registerEmailController,
    required this.registerPasswordController,
    required this.obscurePassword,
    required this.obscureRegisterPassword,
    required this.showManualRegister,
    required this.onTogglePasswordVisibility,
    required this.onToggleRegisterPasswordVisibility,
    required this.onToggleManualRegister,
    required this.onSubmit,
    required this.onSubmitManualRegister,
    required this.onSubmitGoogle,
  });

  final GlobalKey<FormState> formKey;
  final GlobalKey<FormState> registerFormKey;
  final TextEditingController usernameController;
  final TextEditingController passwordController;
  final TextEditingController registerFullNameController;
  final TextEditingController registerUsernameController;
  final TextEditingController registerPhoneController;
  final TextEditingController registerAddressController;
  final TextEditingController registerEmailController;
  final TextEditingController registerPasswordController;
  final bool obscurePassword;
  final bool obscureRegisterPassword;
  final bool showManualRegister;
  final VoidCallback onTogglePasswordVisibility;
  final VoidCallback onToggleRegisterPasswordVisibility;
  final VoidCallback onToggleManualRegister;
  final VoidCallback onSubmit;
  final Future<void> Function() onSubmitManualRegister;
  final VoidCallback onSubmitGoogle;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: _LoginPalette.cream),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              const _MobileHeroPanel(),
              Transform.translate(
                offset: const Offset(0, -24),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _LoginCard(
                    formKey: formKey,
                    registerFormKey: registerFormKey,
                    usernameController: usernameController,
                    passwordController: passwordController,
                    registerFullNameController: registerFullNameController,
                    registerUsernameController: registerUsernameController,
                    registerPhoneController: registerPhoneController,
                    registerAddressController: registerAddressController,
                    registerEmailController: registerEmailController,
                    registerPasswordController: registerPasswordController,
                    obscurePassword: obscurePassword,
                    obscureRegisterPassword: obscureRegisterPassword,
                    showManualRegister: showManualRegister,
                    onTogglePasswordVisibility: onTogglePasswordVisibility,
                    onToggleRegisterPasswordVisibility:
                        onToggleRegisterPasswordVisibility,
                    onToggleManualRegister: onToggleManualRegister,
                    onSubmit: onSubmit,
                    onSubmitManualRegister: onSubmitManualRegister,
                    onSubmitGoogle: onSubmitGoogle,
                    compact: true,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileHeroPanel extends StatelessWidget {
  const _MobileHeroPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 44),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _LoginPalette.wine,
            _LoginPalette.red,
            _LoginPalette.softRed,
          ],
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            top: -44,
            right: -54,
            child: _SoftCircle(size: 150, opacity: 0.13),
          ),
          const Positioned(
            bottom: -72,
            left: -42,
            child: _SoftCircle(size: 165, opacity: 0.09),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Align(
                alignment: Alignment.center,
                child: _BrandLogo(targetWidth: 176, compact: true),
              ),
              const SizedBox(height: 16),
              Text(
                'Bienvenido a Avicola Santiaguito.\nCalidad, frescura y confianza en cada pedido.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.88),
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              const Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _MetricChip(icon: Icons.eco_rounded, label: 'Frescura'),
                  _MetricChip(icon: Icons.star_rounded, label: 'Calidad'),
                  _MetricChip(
                    icon: Icons.verified_user_rounded,
                    label: 'Confianza',
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InstitutionalPanel extends StatelessWidget {
  const _InstitutionalPanel({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final side = compact ? 28.0 : 44.0;
    final top = compact ? 30.0 : 50.0;

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _LoginPalette.wine,
            _LoginPalette.red,
            _LoginPalette.softRed,
            _LoginPalette.warmOrange,
          ],
          stops: [0, 0.45, 0.84, 1],
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            left: -110,
            top: -90,
            child: _SoftCircle(size: 255, opacity: 0.12),
          ),
          const Positioned(
            right: -95,
            top: 200,
            child: _SoftCircle(size: 210, opacity: 0.08),
          ),
          const Positioned(
            right: -120,
            bottom: -120,
            child: _SoftCircle(size: 280, opacity: 0.11),
          ),
          const Positioned(right: 90, top: 54, child: _DotPattern()),
          LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(side, top, side, 46),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _BrandLogo(
                        targetWidth: compact ? 420 : 640,
                        compact: compact,
                      ),
                      const SizedBox(height: 30),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: compact ? 520 : 620,
                        ),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.18),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.14),
                                blurRadius: 24,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          child: Padding(
                            padding: EdgeInsets.all(compact ? 24 : 34),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Bienvenido a Avicola Santiaguito',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineLarge
                                      ?.copyWith(
                                        color: Colors.white,
                                        fontSize: compact ? 58 : 66,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0,
                                        height: 1.02,
                                      ),
                                ),
                                const SizedBox(height: 16),
                                Container(
                                  width: 72,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: _LoginPalette.warmOrange,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  'Bienvenido a Avicola Santiaguito.\nCalidad, frescura y confianza en cada pedido.',
                                  style: Theme.of(context).textTheme.bodyLarge
                                      ?.copyWith(
                                        color: Colors.white.withValues(
                                          alpha: 0.86,
                                        ),
                                        fontWeight: FontWeight.w600,
                                        fontSize: compact ? 16 : 18,
                                        height: 1.42,
                                      ),
                                ),
                                const SizedBox(height: 24),
                                const Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  children: [
                                    _MetricChip(
                                      icon: Icons.eco_rounded,
                                      label: 'Frescura',
                                    ),
                                    _MetricChip(
                                      icon: Icons.star_rounded,
                                      label: 'Calidad',
                                    ),
                                    _MetricChip(
                                      icon: Icons.verified_user_rounded,
                                      label: 'Confianza',
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DotPattern extends StatelessWidget {
  const _DotPattern();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 86,
      height: 58,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: List.generate(
          18,
          (_) => Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.34),
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}

class _FormStage extends StatelessWidget {
  const _FormStage({required this.child, required this.horizontalPadding});

  final Widget child;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_LoginPalette.cream, Color(0xFFFFF3E8)],
        ),
      ),
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: 36,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _LoginCard extends StatelessWidget {
  const _LoginCard({
    required this.formKey,
    required this.registerFormKey,
    required this.usernameController,
    required this.passwordController,
    required this.registerFullNameController,
    required this.registerUsernameController,
    required this.registerPhoneController,
    required this.registerAddressController,
    required this.registerEmailController,
    required this.registerPasswordController,
    required this.obscurePassword,
    required this.obscureRegisterPassword,
    required this.showManualRegister,
    required this.onTogglePasswordVisibility,
    required this.onToggleRegisterPasswordVisibility,
    required this.onToggleManualRegister,
    required this.onSubmit,
    required this.onSubmitManualRegister,
    required this.onSubmitGoogle,
    this.compact = false,
  });

  final GlobalKey<FormState> formKey;
  final GlobalKey<FormState> registerFormKey;
  final TextEditingController usernameController;
  final TextEditingController passwordController;
  final TextEditingController registerFullNameController;
  final TextEditingController registerUsernameController;
  final TextEditingController registerPhoneController;
  final TextEditingController registerAddressController;
  final TextEditingController registerEmailController;
  final TextEditingController registerPasswordController;
  final bool obscurePassword;
  final bool obscureRegisterPassword;
  final bool showManualRegister;
  final VoidCallback onTogglePasswordVisibility;
  final VoidCallback onToggleRegisterPasswordVisibility;
  final VoidCallback onToggleManualRegister;
  final VoidCallback onSubmit;
  final Future<void> Function() onSubmitManualRegister;
  final VoidCallback onSubmitGoogle;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();
    final errorMessage = authController.errorMessage;

    return Theme(
      data: Theme.of(context).copyWith(
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFFFFCF9),
          labelStyle: const TextStyle(color: _LoginPalette.muted),
          prefixIconColor: _LoginPalette.red,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _LoginPalette.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _LoginPalette.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _LoginPalette.red, width: 1.6),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _LoginPalette.softRed),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(
              color: _LoginPalette.softRed,
              width: 1.4,
            ),
          ),
        ),
      ),
      child: Container(
        padding: EdgeInsets.all(compact ? 24 : 34),
        decoration: BoxDecoration(
          color: _LoginPalette.card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _LoginPalette.border),
          boxShadow: [
            BoxShadow(
              color: _LoginPalette.wine.withValues(alpha: 0.08),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Iniciar sesión',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: _LoginPalette.wine,
                fontWeight: FontWeight.w900,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Accede con tu cuenta para continuar',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: _LoginPalette.muted,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 26),
            Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CustomTextField(
                    label: 'Usuario o correo',
                    controller: usernameController,
                    prefixIcon: Icons.person_outline_rounded,
                    validator: Validators.usuario,
                  ),
                  const SizedBox(height: 14),
                  CustomTextField(
                    label: 'Contraseña',
                    controller: passwordController,
                    prefixIcon: Icons.lock_outline_rounded,
                    obscureText: obscurePassword,
                    suffixIcon: IconButton(
                      onPressed: onTogglePasswordVisibility,
                      icon: Icon(
                        obscurePassword
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                        color: _LoginPalette.muted,
                        size: 22,
                      ),
                    ),
                    validator: Validators.contrasena,
                  ),
                  if (errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: _InlineError(message: errorMessage),
                    )
                  else
                    const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: authController.isLoading
                          ? null
                          : () => context.go('/forgot-contrasena'),
                      style: TextButton.styleFrom(
                        foregroundColor: _LoginPalette.red,
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      child: const Text('Recuperar contraseña'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: authController.isLoading ? null : onSubmit,
                      icon: authController.isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.3,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.login_rounded, size: 20),
                      label: Text(
                        authController.isLoading
                            ? 'Validando acceso'
                            : 'Iniciar sesión',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _LoginPalette.red,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: _LoginPalette.red.withValues(
                          alpha: 0.72,
                        ),
                        disabledForegroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(child: Divider(color: _LoginPalette.border)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'O continua con',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: _LoginPalette.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Expanded(child: Divider(color: _LoginPalette.border)),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 50,
              child: kIsWeb
                  ? buildGoogleSignInButton()
                  : OutlinedButton.icon(
                      onPressed: authController.isLoading
                          ? null
                          : onSubmitGoogle,
                      icon: const Icon(
                        Icons.g_mobiledata_rounded,
                        size: 26,
                        color: _LoginPalette.red,
                      ),
                      label: const Text('Continuar con Google'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _LoginPalette.red,
                        side: const BorderSide(color: _LoginPalette.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: authController.isLoading
                  ? null
                  : onToggleManualRegister,
              icon: Icon(
                showManualRegister
                    ? Icons.expand_less_rounded
                    : Icons.person_add_alt_1_rounded,
              ),
              label: Text(
                showManualRegister
                    ? 'Ocultar registro manual'
                    : 'Registrarme manualmente',
              ),
              style: TextButton.styleFrom(
                foregroundColor: _LoginPalette.red,
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            AnimatedCrossFade(
              crossFadeState: showManualRegister
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 220),
              firstChild: const SizedBox.shrink(),
              secondChild: Form(
                key: registerFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 4),
                    CustomTextField(
                      label: 'Nombre completo',
                      controller: registerFullNameController,
                      prefixIcon: Icons.badge_outlined,
                      validator: (value) => Validators.required(
                        value,
                        fieldName: 'Nombre completo',
                      ),
                    ),
                    const SizedBox(height: 10),
                    CustomTextField(
                      label: 'Nombre de usuario',
                      controller: registerUsernameController,
                      prefixIcon: Icons.alternate_email_rounded,
                      validator: Validators.usuario,
                    ),
                    const SizedBox(height: 10),
                    CustomTextField(
                      label: 'Número de celular',
                      controller: registerPhoneController,
                      prefixIcon: Icons.phone_outlined,
                      validator: Validators.telefono,
                    ),
                    const SizedBox(height: 10),
                    CustomTextField(
                      label: 'Dirección de entrega',
                      controller: registerAddressController,
                      prefixIcon: Icons.location_on_outlined,
                    ),
                    const SizedBox(height: 10),
                    CustomTextField(
                      label: 'Correo electrónico',
                      controller: registerEmailController,
                      prefixIcon: Icons.mail_outline_rounded,
                      validator: Validators.correo,
                    ),
                    const SizedBox(height: 10),
                    CustomTextField(
                      label: 'Contraseña',
                      controller: registerPasswordController,
                      prefixIcon: Icons.lock_outline_rounded,
                      obscureText: obscureRegisterPassword,
                      suffixIcon: IconButton(
                        onPressed: onToggleRegisterPasswordVisibility,
                        icon: Icon(
                          obscureRegisterPassword
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                          color: _LoginPalette.muted,
                          size: 22,
                        ),
                      ),
                      validator: Validators.contrasena,
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: authController.isLoading
                            ? null
                            : () => onSubmitManualRegister(),
                        icon: authController.isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.3,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.person_add_alt_1_rounded,
                                size: 20,
                              ),
                        label: const Text('Crear cuenta manual'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _LoginPalette.red,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandLogo extends StatelessWidget {
  const _BrandLogo({required this.targetWidth, this.compact = false});

  final double targetWidth;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final iconSize = compact ? 72.0 : 84.0;

    return _BrandLogoWrapper(
      compact: compact,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: targetWidth + (compact ? 60 : 90),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stacked = constraints.maxWidth < 250;
            final icon = Container(
              width: iconSize + 10,
              height: iconSize + 10,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBF7),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE6CFC0)),
              ),
              child: const BrandLogo.icon(
                fit: BoxFit.contain,
                fallback: _LogoTextFallback(),
              ),
            );

            final textBlock = _BrandIdentityText(compact: compact);

            if (stacked) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [icon, const SizedBox(height: 12), textBlock],
              );
            }

            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                icon,
                const SizedBox(width: 12),
                Flexible(child: textBlock),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BrandLogoWrapper extends StatelessWidget {
  const _BrandLogoWrapper({required this.compact, required this.child});

  final bool compact;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 16,
        vertical: compact ? 10 : 12,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF9F4),
        borderRadius: BorderRadius.circular(compact ? 18 : 24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(child: child),
    );
  }
}

class _BrandIdentityText extends StatelessWidget {
  const _BrandIdentityText({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final titleSize = compact ? 25.0 : 30.0;
    final subtitleSize = compact ? 12.0 : 13.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Av\u00edcola Santiaguito',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: const Color(0xFF6F0D0D),
            fontWeight: FontWeight.w900,
            fontSize: titleSize,
            letterSpacing: 0,
            height: 1.03,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Calidad que se nota, frescura que confias.',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: const Color(0xFF7D6B5F),
            fontWeight: FontWeight.w700,
            fontSize: subtitleSize,
            letterSpacing: 0,
          ),
        ),
      ],
    );
  }
}

class _LogoTextFallback extends StatelessWidget {
  const _LogoTextFallback();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'AS',
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 17),
            const SizedBox(width: 7),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: _LoginPalette.softRed.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _LoginPalette.softRed.withValues(alpha: 0.30),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: _LoginPalette.red,
              size: 19,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: _LoginPalette.text,
                  fontSize: 13.2,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SoftCircle extends StatelessWidget {
  const _SoftCircle({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: opacity),
      ),
    );
  }
}

class _LoginPalette {
  static const Color wine = Color(0xFF4A0D08);
  static const Color red = Color(0xFFB51F17);
  static const Color softRed = Color(0xFFD94A38);
  static const Color warmOrange = Color(0xFFF28C28);
  static const Color cream = Color(0xFFFFF8F1);
  static const Color card = Color(0xFFFFFDFB);
  static const Color text = Color(0xFF1F1A17);
  static const Color muted = Color(0xFF6F625C);
  static const Color border = Color(0xFFEBD8CD);
}
