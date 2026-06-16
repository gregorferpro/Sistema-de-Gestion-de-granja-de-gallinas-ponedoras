import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/brand_logo.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/registration_location_picker.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({this.nextPath, super.key});

  final String? nextPath;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _referenceController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _showMapSelector = false;
  LatLng? _selectedMapLocation;

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _referenceController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final authController = context.read<AuthController>();
    final nombreCompleto = _nameController.text.trim();
    final split = nombreCompleto
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty);
    final parts = split.toList();
    final nombres = parts.isEmpty ? '' : parts.first;
    final apellidos = parts.length <= 1 ? '' : parts.sublist(1).join(' ');

    final success = await authController.registerClient(
      usuario: _usernameController.text.trim(),
      correo: _emailController.text.trim(),
      contrasena: _passwordController.text,
      nombres: nombres,
      apellidos: apellidos,
      telefono: _phoneController.text.trim(),
      direccion: _addressController.text.trim(),
      referencia: _referenceController.text.trim(),
      latitud: _roundCoordinate(_selectedMapLocation?.latitude),
      longitud: _roundCoordinate(_selectedMapLocation?.longitude),
    );

    if (!mounted) return;

    if (!success) {
      final message =
          authController.errorMessage ?? 'No se pudo completar el registro';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppTheme.danger),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Cuenta creada correctamente'),
        backgroundColor: AppTheme.primaryGreen,
      ),
    );

    final rol = (authController.currentUser?.rol ?? authController.userRole)
        ?.toUpperCase();
    if (rol == 'CLIENT' &&
        widget.nextPath != null &&
        widget.nextPath!.trim().isNotEmpty) {
      context.go(widget.nextPath!);
      return;
    }
    context.go(authController.homePath);
  }

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();

    return Scaffold(
      backgroundColor: _RegisterPalette.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 1080;

            if (isWide) {
              return Row(
                children: [
                  const Expanded(flex: 11, child: _RegisterShowcasePanel()),
                  Expanded(
                    flex: 9,
                    child: _RegisterFormStage(
                      child: _RegisterCard(
                        compact: false,
                        child: _buildFormBody(authController),
                      ),
                    ),
                  ),
                ],
              );
            }

            final horizontalPadding = constraints.maxWidth >= 760 ? 22.0 : 14.0;

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                18,
                horizontalPadding,
                22,
              ),
              child: Column(
                children: [
                  const _RegisterMobileBrandCard(),
                  const SizedBox(height: 14),
                  _RegisterCard(
                    compact: true,
                    child: _buildFormBody(authController),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFormBody(AuthController authController) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Crear cuenta',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: _RegisterPalette.text,
              fontWeight: FontWeight.w900,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Regístrate para comprar en la tienda avícola.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: _RegisterPalette.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final useTwoColumns = constraints.maxWidth >= 560;
              final fieldWidth = useTwoColumns
                  ? (constraints.maxWidth - 12) / 2
                  : constraints.maxWidth;

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: fieldWidth,
                    child: CustomTextField(
                      label: 'Nombre completo',
                      controller: _nameController,
                      prefixIcon: Icons.person_outline_rounded,
                      validator: (value) => Validators.required(
                        value,
                        fieldName: 'Nombre completo',
                      ),
                    ),
                  ),
                  SizedBox(
                    width: fieldWidth,
                    child: CustomTextField(
                      label: 'Nombre de usuario',
                      controller: _usernameController,
                      prefixIcon: Icons.alternate_email_rounded,
                      validator: (value) => Validators.required(
                        value,
                        fieldName: 'Nombre de usuario',
                      ),
                    ),
                  ),
                  SizedBox(
                    width: fieldWidth,
                    child: CustomTextField(
                      label: 'Correo electrónico',
                      controller: _emailController,
                      prefixIcon: Icons.mail_outline_rounded,
                      validator: Validators.correo,
                    ),
                  ),
                  SizedBox(
                    width: fieldWidth,
                    child: CustomTextField(
                      label: 'Teléfono',
                      controller: _phoneController,
                      prefixIcon: Icons.phone_outlined,
                    ),
                  ),
                  SizedBox(
                    width: constraints.maxWidth,
                    child: RegistrationLocationPicker(
                      addressController: _addressController,
                      referenceController: _referenceController,
                      showMapSelector: _showMapSelector,
                      selectedMapLocation: _selectedMapLocation,
                      onToggleMapSelector: () {
                        setState(() => _showMapSelector = !_showMapSelector);
                      },
                      onMapTap: (point) {
                        setState(() => _selectedMapLocation = point);
                      },
                    ),
                  ),
                  SizedBox(
                    width: fieldWidth,
                    child: CustomTextField(
                      label: 'Contraseña',
                      controller: _passwordController,
                      prefixIcon: Icons.lock_outline_rounded,
                      obscureText: _obscurePassword,
                      suffixIcon: IconButton(
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                        ),
                      ),
                      validator: Validators.contrasena,
                    ),
                  ),
                  SizedBox(
                    width: fieldWidth,
                    child: CustomTextField(
                      label: 'Confirmar contraseña',
                      controller: _confirmPasswordController,
                      prefixIcon: Icons.lock_outline_rounded,
                      obscureText: _obscureConfirmPassword,
                      suffixIcon: IconButton(
                        onPressed: () => setState(
                          () => _obscureConfirmPassword =
                              !_obscureConfirmPassword,
                        ),
                        icon: Icon(
                          _obscureConfirmPassword
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                        ),
                      ),
                      validator: (value) {
                        final requiredError = Validators.required(
                          value,
                          fieldName: 'Confirmación',
                        );
                        if (requiredError != null) return requiredError;
                        if (value != _passwordController.text) {
                          return 'Las contraseñas no coinciden';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: authController.isLoading ? null : _submit,
              icon: authController.isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.3,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.person_add_alt_1_rounded),
              label: Text(
                authController.isLoading ? 'Creando cuenta...' : 'Registrarme',
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () {
              final uri = Uri(
                path: '/login',
                queryParameters: {
                  if (widget.nextPath != null &&
                      widget.nextPath!.trim().isNotEmpty)
                    'next': widget.nextPath,
                },
              );
              context.go(uri.toString());
            },
            child: const Text('Ya tengo cuenta, iniciar sesión'),
          ),
        ],
      ),
    );
  }

  double? _roundCoordinate(double? value) {
    if (value == null) return null;
    return double.parse(value.toStringAsFixed(6));
  }
}

class _RegisterFormStage extends StatelessWidget {
  const _RegisterFormStage({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_RegisterPalette.bg, Color(0xFFFFF4E9)],
        ),
      ),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 30),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _RegisterCard extends StatelessWidget {
  const _RegisterCard({required this.child, required this.compact});

  final Widget child;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 20 : 30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _RegisterPalette.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _RegisterShowcasePanel extends StatelessWidget {
  const _RegisterShowcasePanel();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _RegisterPalette.wine,
            _RegisterPalette.red,
            _RegisterPalette.softRed,
            _RegisterPalette.warm,
          ],
          stops: [0, 0.48, 0.86, 1],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -130,
            left: -120,
            child: _SoftCircle(size: 300, opacity: 0.11),
          ),
          Positioned(
            right: -90,
            bottom: -120,
            child: _SoftCircle(size: 260, opacity: 0.10),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(42, 52, 42, 52),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Container(
                      width: 84,
                      height: 84,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFECCEBF)),
                      ),
                      child: const BrandLogo.icon(fit: BoxFit.contain),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Avícola Santiaguito',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0,
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Text(
                  'Tu cuenta cliente en menos de un minuto',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                    height: 1.02,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Regístrate para comprar por categoría, guardar tu carrito y confirmar pedidos de forma segura.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 22),
                const Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _InfoChip(
                      icon: Icons.verified_user_rounded,
                      text: 'Compra segura',
                    ),
                    _InfoChip(
                      icon: Icons.shopping_cart_checkout_rounded,
                      text: 'Carrito persistente',
                    ),
                    _InfoChip(
                      icon: Icons.local_shipping_rounded,
                      text: 'Entrega rápida',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RegisterMobileBrandCard extends StatelessWidget {
  const _RegisterMobileBrandCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_RegisterPalette.red, _RegisterPalette.wine],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const BrandLogo.icon(fit: BoxFit.contain),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Avícola Santiaguito\nRegistro de clientes',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                height: 1.15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.26)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: Colors.white),
            const SizedBox(width: 7),
            Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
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

class _RegisterPalette {
  static const Color bg = Color(0xFFF8F3ED);
  static const Color text = Color(0xFF291B17);
  static const Color muted = Color(0xFF6F625C);
  static const Color border = Color(0xFFEBD8CD);
  static const Color wine = Color(0xFF5B0C0C);
  static const Color red = Color(0xFFAA1111);
  static const Color softRed = Color(0xFFD9472A);
  static const Color warm = Color(0xFFF08B2E);
}
