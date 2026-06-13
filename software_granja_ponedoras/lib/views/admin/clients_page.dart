import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/clients_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_dropdown.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_title.dart';
import '../../models/client.dart';

class ClientsPage extends StatefulWidget {
  const ClientsPage({super.key});

  @override
  State<ClientsPage> createState() => _ClientsPageState();
}

class _ClientsPageState extends State<ClientsPage> {
  static const Map<String, String> _clientTypeLabels = {
    'DISTRIBUTOR': 'Distribuidor',
    'STORE': 'Tienda',
    'FINAL_CONSUMER': 'Consumidor final',
  };

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _searchController = TextEditingController();

  String _selectedClientType = 'FINAL_CONSUMER';
  String _clientTypeFilterValue = 'ALL';
  Client? _editingClient;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ClientsController>().loadClients();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      rol: AppConstants.roleAdmin,
      selectedPath: '/admin/clients',
      title: 'Clientes',
      child: Consumer<ClientsController>(
        builder: (context, clientsController, _) {
          final filteredClients = _filterClients(clientsController.clients);

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle(
                  title: 'Gestión de clientes',
                  subtitle:
                      'Clientes reales consumidos desde Django REST Framework.',
                ),
                if (clientsController.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  _ErrorBanner(
                    message: clientsController.errorMessage!,
                    onRetry: clientsController.loadClients,
                    onClose: clientsController.clearError,
                  ),
                ],
                const SizedBox(height: 24),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isDesktop = constraints.maxWidth >= 1000;

                    if (isDesktop) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 390,
                            child: _ClientForm(
                              formKey: _formKey,
                              nameController: _nameController,
                              phoneController: _phoneController,
                              emailController: _emailController,
                              addressController: _addressController,
                              selectedClientType: _selectedClientType,
                              clientTypeLabels: _clientTypeLabels,
                              editingClient: _editingClient,
                              isSaving: clientsController.isSaving,
                              onClientTypeChanged: _setClientType,
                              onSubmit: () => _submit(clientsController),
                              onClear: _clearForm,
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: _ClientsPanel(
                              clients: filteredClients,
                              searchController: _searchController,
                              clientTypeFilterValue: _clientTypeFilterValue,
                              clientTypeLabels: _clientTypeLabels,
                              isLoading: clientsController.isLoading,
                              isDesktop: true,
                              clientTypeLabel: _clientTypeLabel,
                              onClientTypeFilterChanged:
                                  _setClientTypeFilterValue,
                              onShowDetail: _showClientDetails,
                              onEdit: _startEdit,
                              onDelete: (client) =>
                                  _deleteClient(clientsController, client),
                            ),
                          ),
                        ],
                      );
                    }

                    return Column(
                      children: [
                        _ClientForm(
                          formKey: _formKey,
                          nameController: _nameController,
                          phoneController: _phoneController,
                          emailController: _emailController,
                          addressController: _addressController,
                          selectedClientType: _selectedClientType,
                          clientTypeLabels: _clientTypeLabels,
                          editingClient: _editingClient,
                          isSaving: clientsController.isSaving,
                          onClientTypeChanged: _setClientType,
                          onSubmit: () => _submit(clientsController),
                          onClear: _clearForm,
                        ),
                        const SizedBox(height: 18),
                        _ClientsPanel(
                          clients: filteredClients,
                          searchController: _searchController,
                          clientTypeFilterValue: _clientTypeFilterValue,
                          clientTypeLabels: _clientTypeLabels,
                          isLoading: clientsController.isLoading,
                          isDesktop: false,
                          clientTypeLabel: _clientTypeLabel,
                          onClientTypeFilterChanged: _setClientTypeFilterValue,
                          onShowDetail: _showClientDetails,
                          onEdit: _startEdit,
                          onDelete: (client) =>
                              _deleteClient(clientsController, client),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Client> _filterClients(List<Client> clients) {
    final query = _searchController.text.trim().toLowerCase();
    final selectedType = _clientTypeFilterValue == 'ALL'
        ? ''
        : _clientTypeFilterValue;

    return clients.where((client) {
      final matchesType =
          selectedType.isEmpty || client.tipoCliente == selectedType;
      final friendlyType = _clientTypeLabel(client.tipoCliente).toLowerCase();
      final matchesQuery =
          query.isEmpty ||
          client.nombre.toLowerCase().contains(query) ||
          client.telefono.toLowerCase().contains(query) ||
          client.tipoCliente.toLowerCase().contains(query) ||
          friendlyType.contains(query);
      return matchesType && matchesQuery;
    }).toList();
  }

  Future<void> _submit(ClientsController clientsController) async {
    if (!_formKey.currentState!.validate()) return;

    final editingClient = _editingClient;
    final success = editingClient == null
        ? await clientsController.createClient(
            nombre: _nameController.text.trim(),
            telefono: _phoneController.text.trim(),
            correo: _emailController.text.trim(),
            direccion: _addressController.text.trim(),
            tipoCliente: _selectedClientType,
          )
        : await clientsController.updateClient(
            editingClient.copyWith(
              nombre: _nameController.text.trim(),
              telefono: _phoneController.text.trim(),
              correo: _emailController.text.trim(),
              direccion: _addressController.text.trim(),
              tipoCliente: _selectedClientType,
            ),
          );

    if (!mounted) return;

    if (success) {
      _showMessage(
        editingClient == null
            ? 'Cliente registrado correctamente'
            : 'Cliente actualizado correctamente',
      );
      _clearForm();
      return;
    }

    _showMessage(
      clientsController.errorMessage ?? 'No se pudo guardar el cliente',
      isError: true,
    );
  }

  void _startEdit(Client client) {
    setState(() {
      _editingClient = client;
      _nameController.text = client.nombre;
      _phoneController.text = client.telefono;
      _emailController.text = client.correo;
      _addressController.text = client.direccion;
      _selectedClientType = client.tipoCliente;
    });
  }

  Future<void> _deleteClient(
    ClientsController clientsController,
    Client client,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Eliminar cliente',
      message: 'Deseas eliminar a ${client.nombre}?',
      confirmLabel: 'Eliminar',
    );

    if (!confirmed) return;

    final success = await clientsController.deleteClient(client.id);
    if (!mounted) return;

    if (success) {
      if (_editingClient?.id == client.id) _clearForm();
      _showMessage('Cliente eliminado correctamente');
      return;
    }

    _showMessage(
      clientsController.errorMessage ?? 'No se pudo eliminar el cliente',
      isError: true,
    );
  }

  void _setClientType(String? value) {
    if (value == null) return;
    setState(() => _selectedClientType = value);
  }

  void _setClientTypeFilterValue(String? value) {
    if (value == null) return;
    setState(() => _clientTypeFilterValue = value);
  }

  void _clearForm() {
    setState(() {
      _editingClient = null;
      _selectedClientType = 'FINAL_CONSUMER';
      _nameController.clear();
      _phoneController.clear();
      _emailController.clear();
      _addressController.clear();
    });
  }

  String _clientTypeLabel(String tipoCliente) {
    return _clientTypeLabels[tipoCliente] ?? tipoCliente;
  }

  void _showClientDetails(Client client) {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Detalle de cliente'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DetailLine(label: 'Nombre', value: client.nombre),
              _DetailLine(label: 'Teléfono', value: client.telefono),
              _DetailLine(
                label: 'Correo',
                value: client.correo.isEmpty ? '-' : client.correo,
              ),
              _DetailLine(label: 'Dirección', value: client.direccion),
              _DetailLine(
                label: 'Tipo',
                value: _clientTypeLabel(client.tipoCliente),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.danger : null,
      ),
    );
  }
}

class _ClientForm extends StatelessWidget {
  const _ClientForm({
    required this.formKey,
    required this.nameController,
    required this.phoneController,
    required this.emailController,
    required this.addressController,
    required this.selectedClientType,
    required this.clientTypeLabels,
    required this.editingClient,
    required this.isSaving,
    required this.onClientTypeChanged,
    required this.onSubmit,
    required this.onClear,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final TextEditingController emailController;
  final TextEditingController addressController;
  final String selectedClientType;
  final Map<String, String> clientTypeLabels;
  final Client? editingClient;
  final bool isSaving;
  final ValueChanged<String?> onClientTypeChanged;
  final VoidCallback onSubmit;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final isEditing = editingClient != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isEditing ? 'Editar cliente' : 'Registrar cliente',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Nombre',
                controller: nameController,
                prefixIcon: Icons.person_outline_rounded,
                validator: (value) =>
                    Validators.required(value, fieldName: 'Nombre'),
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Teléfono',
                controller: phoneController,
                keyboardType: TextInputType.phone,
                prefixIcon: Icons.phone_outlined,
                validator: Validators.telefono,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Correo',
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                prefixIcon: Icons.mail_outline_rounded,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Dirección',
                controller: addressController,
                prefixIcon: Icons.location_on_outlined,
                maxLines: 2,
                validator: (value) =>
                    Validators.required(value, fieldName: 'Dirección'),
              ),
              const SizedBox(height: 14),
              CustomDropdown<String>(
                key: ValueKey(selectedClientType),
                label: 'Tipo de cliente',
                value: selectedClientType,
                items: clientTypeLabels.entries
                    .map(
                      (entry) => DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                    )
                    .toList(),
                onChanged: onClientTypeChanged,
                validator: (value) =>
                    value == null ? 'Tipo de cliente es obligatorio' : null,
              ),
              const SizedBox(height: 20),
              CustomButton(
                label: isEditing ? 'Editar' : 'Registrar',
                icon: isEditing ? Icons.save_rounded : Icons.add_rounded,
                onPressed: onSubmit,
                isLoading: isSaving,
                fullWidth: true,
              ),
              const SizedBox(height: 10),
              CustomButton(
                label: 'Limpiar',
                icon: Icons.cleaning_services_rounded,
                variant: CustomButtonVariant.secondary,
                onPressed: onClear,
                fullWidth: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    required this.message,
    required this.onRetry,
    required this.onClose,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.danger.withValues(alpha: 0.1),
        border: Border.all(color: AppTheme.danger.withValues(alpha: 0.25)),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppTheme.danger),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
          TextButton(onPressed: onRetry, child: const Text('Reintentar')),
          IconButton(
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded),
            tooltip: 'Cerrar',
          ),
        ],
      ),
    );
  }
}

class _ClientsPanel extends StatelessWidget {
  const _ClientsPanel({
    required this.clients,
    required this.searchController,
    required this.clientTypeFilterValue,
    required this.clientTypeLabels,
    required this.isLoading,
    required this.isDesktop,
    required this.clientTypeLabel,
    required this.onClientTypeFilterChanged,
    required this.onShowDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Client> clients;
  final TextEditingController searchController;
  final String clientTypeFilterValue;
  final Map<String, String> clientTypeLabels;
  final bool isLoading;
  final bool isDesktop;
  final String Function(String tipoCliente) clientTypeLabel;
  final ValueChanged<String?> onClientTypeFilterChanged;
  final ValueChanged<Client> onShowDetail;
  final ValueChanged<Client> onEdit;
  final ValueChanged<Client> onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Clientes registrados',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (isLoading)
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            CustomTextField(
              label: 'Buscar por nombre, teléfono o tipo',
              controller: searchController,
              prefixIcon: Icons.search_rounded,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: 260,
              child: CustomDropdown<String>(
                key: ValueKey(clientTypeFilterValue),
                label: 'Filtrar por tipo',
                value: clientTypeFilterValue,
                items: [
                  const DropdownMenuItem(value: 'ALL', child: Text('Todos')),
                  ...clientTypeLabels.entries.map(
                    (entry) => DropdownMenuItem(
                      value: entry.key,
                      child: Text(entry.value),
                    ),
                  ),
                ],
                onChanged: onClientTypeFilterChanged,
              ),
            ),
            const SizedBox(height: 18),
            if (isLoading && clients.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (clients.isEmpty)
              const EmptyState(
                title: 'No hay clientes para mostrar',
                message: 'Registra un cliente o ajusta la busqueda.',
                icon: Icons.badge_outlined,
              )
            else if (isDesktop)
              _ClientsTable(
                clients: clients,
                clientTypeLabel: clientTypeLabel,
                onShowDetail: onShowDetail,
                onEdit: onEdit,
                onDelete: onDelete,
              )
            else
              _ClientsCards(
                clients: clients,
                clientTypeLabel: clientTypeLabel,
                onShowDetail: onShowDetail,
                onEdit: onEdit,
                onDelete: onDelete,
              ),
          ],
        ),
      ),
    );
  }
}

class _ClientsTable extends StatelessWidget {
  const _ClientsTable({
    required this.clients,
    required this.clientTypeLabel,
    required this.onShowDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Client> clients;
  final String Function(String tipoCliente) clientTypeLabel;
  final ValueChanged<Client> onShowDetail;
  final ValueChanged<Client> onEdit;
  final ValueChanged<Client> onDelete;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 28,
        horizontalMargin: 16,
        dataRowMinHeight: 58,
        dataRowMaxHeight: 62,
        headingRowHeight: 54,
        columns: const [
          DataColumn(label: Text('Nombre')),
          DataColumn(label: Text('Teléfono')),
          DataColumn(label: Text('Correo')),
          DataColumn(label: Text('Tipo')),
          DataColumn(label: Text('Acciones')),
        ],
        rows: clients.map((client) {
          return DataRow(
            cells: [
              DataCell(Text(client.nombre)),
              DataCell(Text(client.telefono)),
              DataCell(Text(client.correo.isEmpty ? '-' : client.correo)),
              DataCell(Text(clientTypeLabel(client.tipoCliente))),
              DataCell(
                SizedBox(
                  width: 124,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        tooltip: 'Ver detalle',
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints.tightFor(
                          width: 36,
                          height: 36,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: () => onShowDetail(client),
                        icon: const Icon(Icons.visibility_outlined, size: 20),
                      ),
                      IconButton(
                        tooltip: 'Editar',
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints.tightFor(
                          width: 36,
                          height: 36,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: () => onEdit(client),
                        icon: const Icon(Icons.edit_rounded, size: 20),
                      ),
                      IconButton(
                        tooltip: 'Eliminar',
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints.tightFor(
                          width: 36,
                          height: 36,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: () => onDelete(client),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                        ),
                        color: AppTheme.danger,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _ClientsCards extends StatelessWidget {
  const _ClientsCards({
    required this.clients,
    required this.clientTypeLabel,
    required this.onShowDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Client> clients;
  final String Function(String tipoCliente) clientTypeLabel;
  final ValueChanged<Client> onShowDetail;
  final ValueChanged<Client> onEdit;
  final ValueChanged<Client> onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: clients.map((client) {
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            border: Border.all(color: AppTheme.border),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(client.nombre, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text('Teléfono: ${client.telefono}'),
              if (client.correo.isNotEmpty) Text('Correo: ${client.correo}'),
              Text('Dirección: ${client.direccion}'),
              Text('Tipo: ${clientTypeLabel(client.tipoCliente)}'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  CustomButton(
                    label: 'Detalle',
                    icon: Icons.visibility_outlined,
                    variant: CustomButtonVariant.secondary,
                    onPressed: () => onShowDetail(client),
                  ),
                  CustomButton(
                    label: 'Editar',
                    icon: Icons.edit_rounded,
                    variant: CustomButtonVariant.secondary,
                    onPressed: () => onEdit(client),
                  ),
                  CustomButton(
                    label: 'Eliminar',
                    icon: Icons.delete_outline_rounded,
                    variant: CustomButtonVariant.danger,
                    onPressed: () => onDelete(client),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: RichText(
        text: TextSpan(
          style: Theme.of(context).textTheme.bodyMedium,
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: value.isEmpty ? '-' : value),
          ],
        ),
      ),
    );
  }
}


