import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_shell.dart';
import '../../models/client.dart';
import '../../services/api/api_client.dart';
import '../../services/api/clients_api_service.dart';
import 'widgets/client_visuals.dart';

class ClientProfilePage extends StatefulWidget {
  const ClientProfilePage({super.key});

  @override
  State<ClientProfilePage> createState() => _ClientProfilePageState();
}

class _ClientProfilePageState extends State<ClientProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();

  Client? _profile;
  bool _loading = false;
  bool _saving = false;
  bool _editing = false;
  String _tipoCliente = 'FINAL_CONSUMER';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProfile();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() => _loading = true);
    try {
      final profile = await context.read<ClientsApiService>().getMyClientProfile();
      if (!mounted) return;
      _applyProfile(profile);
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      _showMessage('No se pudo cargar el perfil.', isError: true);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _applyProfile(Client profile) {
    setState(() {
      _profile = profile;
      _tipoCliente = profile.tipoCliente.isEmpty ? 'FINAL_CONSUMER' : profile.tipoCliente;
      _nameController.text = profile.nombre;
      _phoneController.text = profile.telefono;
      _emailController.text = profile.correo;
      _addressController.text = profile.direccion;
    });
  }

  Future<void> _saveProfile() async {
    if (_profile == null) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final updated = await context.read<ClientsApiService>().updateMyClientProfile(
            Client(
              id: _profile!.id,
              nombre: _nameController.text.trim(),
              telefono: _phoneController.text.trim(),
              correo: _emailController.text.trim(),
              direccion: _addressController.text.trim(),
              tipoCliente: _tipoCliente,
            ),
          );
      if (!mounted) return;
      _applyProfile(updated);
      setState(() => _editing = false);
      _showMessage('Perfil actualizado correctamente.');
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      _showMessage('No se pudo actualizar el perfil.', isError: true);
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      rol: AppConstants.roleClient,
      selectedPath: '/client/profile',
      title: 'Mi perfil',
      child: SingleChildScrollView(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: ClientVisuals.borderSoft),
          ),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _profile == null
              ? _buildMissingProfile()
              : _buildProfileForm(),
        ),
      ),
    );
  }

  Widget _buildMissingProfile() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.person_off_outlined, size: 44),
        const SizedBox(height: 8),
        const Text('No se encontró perfil de cliente.'),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _loadProfile,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Reintentar'),
        ),
      ],
    );
  }

  Widget _buildProfileForm() {
    final readOnly = !_editing;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Perfil del cliente',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: ClientVisuals.textDark,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (!_editing)
                FilledButton.icon(
                  onPressed: () => setState(() => _editing = true),
                  icon: const Icon(Icons.edit_rounded),
                  label: const Text('Editar'),
                )
              else
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: () {
                        if (_profile != null) {
                          _applyProfile(_profile!);
                        }
                        setState(() => _editing = false);
                      },
                      child: const Text('Cancelar'),
                    ),
                    FilledButton.icon(
                      onPressed: _saving ? null : _saveProfile,
                      icon: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_rounded),
                      label: Text(_saving ? 'Guardando...' : 'Guardar'),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _nameController,
            readOnly: readOnly,
            decoration: const InputDecoration(labelText: 'Nombre'),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Ingresa el nombre';
              }
              return null;
            },
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _phoneController,
            readOnly: readOnly,
            decoration: const InputDecoration(labelText: 'Teléfono'),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _emailController,
            readOnly: readOnly,
            decoration: const InputDecoration(labelText: 'Correo'),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _addressController,
            readOnly: readOnly,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Dirección'),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _tipoCliente,
            decoration: const InputDecoration(labelText: 'Tipo cliente'),
            items: const [
              DropdownMenuItem(
                value: 'FINAL_CONSUMER',
                child: Text('Consumidor final'),
              ),
              DropdownMenuItem(value: 'STORE', child: Text('Tienda')),
              DropdownMenuItem(value: 'DISTRIBUTOR', child: Text('Distribuidor')),
            ],
            onChanged: readOnly
                ? null
                : (value) {
                    if (value == null) return;
                    setState(() => _tipoCliente = value);
                  },
          ),
        ],
      ),
    );
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.danger : AppTheme.primaryGreen,
      ),
    );
  }
}
