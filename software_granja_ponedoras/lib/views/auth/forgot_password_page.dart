import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_text_field.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key, this.uid, this.token});

  final String? uid;
  final String? token;

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _requestFormKey = GlobalKey<FormState>();
  final _confirmFormKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  bool get _isConfirmMode =>
      (widget.uid ?? '').isNotEmpty && (widget.token ?? '').isNotEmpty;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submitResetRequest() async {
    if (!_requestFormKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    final message = await context.read<AuthController>().requestPasswordReset(
      _emailController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submitResetConfirm() async {
    if (!_confirmFormKey.currentState!.validate()) return;
    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Las contraseñas no coinciden')),
      );
      return;
    }

    setState(() => _isLoading = true);
    final message = await context.read<AuthController>().confirmPasswordReset(
      uid: widget.uid!,
      token: widget.token!,
      newPassword: _passwordController.text.trim(),
      confirmPassword: _confirmPasswordController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    if (message.toLowerCase().contains('actualizada')) {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isConfirmMode
              ? 'Restablecer contraseña'
              : 'Recuperar contraseña',
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(isWide ? 30 : 22),
                child: _isConfirmMode
                    ? _buildConfirmForm(context)
                    : _buildRequestForm(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRequestForm(BuildContext context) {
    return Form(
      key: _requestFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Recuperacion de acceso',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 10),
          Text(
            'Ingresa tu correo y te enviaremos instrucciones.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 22),
          CustomTextField(
            label: 'Correo registrado',
            controller: _emailController,
            prefixIcon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            validator: Validators.correo,
          ),
          const SizedBox(height: 18),
          CustomButton(
            label: 'Enviar enlace',
            icon: Icons.send_rounded,
            onPressed: _submitResetRequest,
            isLoading: _isLoading,
            fullWidth: true,
          ),
          const SizedBox(height: 12),
          CustomButton(
            label: 'Volver al login',
            variant: CustomButtonVariant.secondary,
            onPressed: () => context.go('/login'),
            fullWidth: true,
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmForm(BuildContext context) {
    return Form(
      key: _confirmFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Crear nueva contraseña',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 10),
          Text(
            'La contraseña debe tener al menos 8 caracteres.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 22),
          CustomTextField(
            label: 'Nueva contraseña',
            controller: _passwordController,
            prefixIcon: Icons.lock_outline_rounded,
            obscureText: _obscurePassword,
            suffixIcon: IconButton(
              onPressed: () {
                setState(() => _obscurePassword = !_obscurePassword);
              },
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
              ),
            ),
            validator: Validators.contrasena,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            label: 'Confirmar contraseña',
            controller: _confirmPasswordController,
            prefixIcon: Icons.lock_reset_rounded,
            obscureText: _obscureConfirmPassword,
            suffixIcon: IconButton(
              onPressed: () {
                setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword,
                );
              },
              icon: Icon(
                _obscureConfirmPassword
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
              ),
            ),
            validator: Validators.contrasena,
          ),
          const SizedBox(height: 18),
          CustomButton(
            label: 'Actualizar contraseña',
            icon: Icons.verified_user_rounded,
            onPressed: _submitResetConfirm,
            isLoading: _isLoading,
            fullWidth: true,
          ),
          const SizedBox(height: 12),
          CustomButton(
            label: 'Volver al login',
            variant: CustomButtonVariant.secondary,
            onPressed: () => context.go('/login'),
            fullWidth: true,
          ),
        ],
      ),
    );
  }
}

