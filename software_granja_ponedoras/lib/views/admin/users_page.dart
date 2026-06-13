import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/users_controller.dart';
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
import '../../models/app_user.dart';

class UsersPage extends StatefulWidget {
  const UsersPage({super.key});

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  static const Map<String, String> _roleLabels = {
    AppConstants.roleAdmin: 'Superusuario',
    AppConstants.roleOperator: 'Operador',
    AppConstants.roleClient: 'Cliente',
  };

  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _searchController = TextEditingController();

  AppUser? _editingUser;
  String _selectedRole = AppConstants.roleClient;
  bool _isActiveUser = true;
  bool _obscurePassword = true;

  String _roleFilterValue = 'ALL';
  String _statusFilterValue = 'ALL';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<UsersController>().loadUsers();
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      rol: AppConstants.roleAdmin,
      selectedPath: '/admin/users',
      title: 'Usuarios',
      child: Consumer<UsersController>(
        builder: (context, usersController, _) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle(
                  title: 'Gestión de usuarios',
                  subtitle:
                      'Administra cuentas, roles y estado de acceso del sistema.',
                ),
                if (usersController.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  _ErrorBanner(
                    message: usersController.errorMessage!,
                    onRetry: usersController.refresh,
                    onClose: usersController.clearError,
                  ),
                ],
                const SizedBox(height: 24),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isDesktop = constraints.maxWidth >= 1040;

                    if (isDesktop) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 420,
                            child: _UserForm(
                              formKey: _formKey,
                              usernameController: _usernameController,
                              firstNameController: _firstNameController,
                              lastNameController: _lastNameController,
                              emailController: _emailController,
                              phoneController: _phoneController,
                              passwordController: _passwordController,
                              selectedRole: _selectedRole,
                              roleLabels: _roleLabels,
                              isActiveUser: _isActiveUser,
                              obscurePassword: _obscurePassword,
                              editingUser: _editingUser,
                              isSaving: usersController.isSaving,
                              onRoleChanged: _setRole,
                              onActiveChanged: _setIsActiveUser,
                              onTogglePasswordVisibility:
                                  _togglePasswordVisibility,
                              onSubmit: () => _submit(usersController),
                              onClear: _clearForm,
                              passwordValidator: _passwordValidator,
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: _UsersPanel(
                              users: usersController.users,
                              searchController: _searchController,
                              roleFilterValue: _roleFilterValue,
                              statusFilterValue: _statusFilterValue,
                              roleLabels: _roleLabels,
                              isLoading: usersController.isLoading,
                              isDesktop: true,
                              onRoleFilterChanged: _setRoleFilterValue,
                              onStatusFilterChanged: _setStatusFilterValue,
                              onApplyFilters: () =>
                                  _applyFilters(usersController),
                              onClearFilters: () =>
                                  _clearFilters(usersController),
                              onRefresh: usersController.refresh,
                              onShowDetail: _showUserDetails,
                              onEdit: _startEdit,
                              onDelete: (user) =>
                                  _deleteUser(usersController, user),
                            ),
                          ),
                        ],
                      );
                    }

                    return Column(
                      children: [
                        _UserForm(
                          formKey: _formKey,
                          usernameController: _usernameController,
                          firstNameController: _firstNameController,
                          lastNameController: _lastNameController,
                          emailController: _emailController,
                          phoneController: _phoneController,
                          passwordController: _passwordController,
                          selectedRole: _selectedRole,
                          roleLabels: _roleLabels,
                          isActiveUser: _isActiveUser,
                          obscurePassword: _obscurePassword,
                          editingUser: _editingUser,
                          isSaving: usersController.isSaving,
                          onRoleChanged: _setRole,
                          onActiveChanged: _setIsActiveUser,
                          onTogglePasswordVisibility: _togglePasswordVisibility,
                          onSubmit: () => _submit(usersController),
                          onClear: _clearForm,
                          passwordValidator: _passwordValidator,
                        ),
                        const SizedBox(height: 18),
                        _UsersPanel(
                          users: usersController.users,
                          searchController: _searchController,
                          roleFilterValue: _roleFilterValue,
                          statusFilterValue: _statusFilterValue,
                          roleLabels: _roleLabels,
                          isLoading: usersController.isLoading,
                          isDesktop: false,
                          onRoleFilterChanged: _setRoleFilterValue,
                          onStatusFilterChanged: _setStatusFilterValue,
                          onApplyFilters: () => _applyFilters(usersController),
                          onClearFilters: () => _clearFilters(usersController),
                          onRefresh: usersController.refresh,
                          onShowDetail: _showUserDetails,
                          onEdit: _startEdit,
                          onDelete: (user) =>
                              _deleteUser(usersController, user),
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

  Future<void> _submit(UsersController usersController) async {
    if (!_formKey.currentState!.validate()) return;

    final editingUser = _editingUser;
    final nombres = _firstNameController.text.trim();
    final apellidos = _lastNameController.text.trim();
    final nombreCompleto = [
      nombres,
      apellidos,
    ].where((value) => value.isNotEmpty).join(' ').trim();
    final contrasena = _passwordController.text.trim();

    final success = editingUser == null
        ? await usersController.createUser(
            usuario: _usernameController.text.trim(),
            correo: _emailController.text.trim(),
            nombres: nombres,
            apellidos: apellidos,
            telefono: _phoneController.text.trim(),
            rol: _selectedRole,
            activo: _isActiveUser,
            contrasena: contrasena,
          )
        : await usersController.updateUser(
            editingUser.copyWith(
              nombre: nombreCompleto.isEmpty ? editingUser.nombre : nombreCompleto,
              usuario: _usernameController.text.trim(),
              correo: _emailController.text.trim(),
              nombres: nombres,
              apellidos: apellidos,
              telefono: _phoneController.text.trim(),
              rol: _selectedRole,
              activo: _isActiveUser,
              estado: _isActiveUser ? 'ACTIVE' : 'INACTIVE',
            ),
            contrasena: contrasena.isEmpty ? null : contrasena,
          );

    if (!mounted) return;

    if (success) {
      _showMessage(
        editingUser == null
            ? 'Usuario registrado correctamente'
            : 'Usuario actualizado correctamente',
      );
      _clearForm();
      return;
    }

    _showMessage(
      usersController.errorMessage ?? 'No se pudo guardar el usuario',
      isError: true,
    );
  }

  void _startEdit(AppUser user) {
    setState(() {
      _editingUser = user;
      _usernameController.text = user.usuario;
      _firstNameController.text = user.nombres;
      _lastNameController.text = user.apellidos;
      _emailController.text = user.correo;
      _phoneController.text = user.telefono;
      _passwordController.clear();
      _selectedRole = user.rol;
      _isActiveUser = user.activo;
      _obscurePassword = true;
    });
  }

  Future<void> _deleteUser(
    UsersController usersController,
    AppUser user,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Eliminar usuario',
      message: 'Deseas eliminar al usuario ${user.usuario}?',
      confirmLabel: 'Eliminar',
    );

    if (!confirmed) return;

    final success = await usersController.deleteUser(user.id);
    if (!mounted) return;

    if (success) {
      if (_editingUser?.id == user.id) _clearForm();
      _showMessage('Usuario eliminado correctamente');
      return;
    }

    _showMessage(
      usersController.errorMessage ?? 'No se pudo eliminar el usuario',
      isError: true,
    );
  }

  Future<void> _applyFilters(UsersController usersController) {
    final rol = _roleFilterValue == 'ALL' ? '' : _roleFilterValue;
    final bool? activo = switch (_statusFilterValue) {
      'ACTIVE' => true,
      'INACTIVE' => false,
      _ => null,
    };

    return usersController.loadUsers(
      search: _searchController.text.trim(),
      rol: rol,
      activo: activo,
    );
  }

  Future<void> _clearFilters(UsersController usersController) {
    setState(() {
      _searchController.clear();
      _roleFilterValue = 'ALL';
      _statusFilterValue = 'ALL';
    });
    return usersController.loadUsers();
  }

  void _showUserDetails(AppUser user) {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Detalle de usuario'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DetailLine(label: 'Usuario', value: user.usuario),
              _DetailLine(label: 'Nombre', value: user.nombre),
              _DetailLine(label: 'Correo', value: user.correo),
              _DetailLine(label: 'Teléfono', value: user.telefono),
              _DetailLine(label: 'Rol', value: _roleLabel(user.rol)),
              _DetailLine(
                label: 'Estado',
                value: user.activo ? 'Activo' : 'Inactivo',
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

  void _setRole(String? rol) {
    if (rol == null) return;
    setState(() => _selectedRole = rol);
  }

  void _setIsActiveUser(bool value) {
    setState(() => _isActiveUser = value);
  }

  void _setRoleFilterValue(String? value) {
    if (value == null) return;
    setState(() => _roleFilterValue = value);
  }

  void _setStatusFilterValue(String? value) {
    if (value == null) return;
    setState(() => _statusFilterValue = value);
  }

  void _togglePasswordVisibility() {
    setState(() => _obscurePassword = !_obscurePassword);
  }

  void _clearForm() {
    setState(() {
      _editingUser = null;
      _selectedRole = AppConstants.roleClient;
      _isActiveUser = true;
      _obscurePassword = true;
      _usernameController.clear();
      _firstNameController.clear();
      _lastNameController.clear();
      _emailController.clear();
      _phoneController.clear();
      _passwordController.clear();
    });
  }

  String _roleLabel(String rol) {
    return _roleLabels[rol] ?? rol;
  }

  String? _passwordValidator(String? value) {
    if (_editingUser == null) {
      return Validators.contrasena(value);
    }
    if (value == null || value.trim().isEmpty) return null;
    if (value.trim().length < 8) {
      return 'La contraseña debe tener al menos 8 caracteres';
    }
    return null;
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

class _UserForm extends StatelessWidget {
  const _UserForm({
    required this.formKey,
    required this.usernameController,
    required this.firstNameController,
    required this.lastNameController,
    required this.emailController,
    required this.phoneController,
    required this.passwordController,
    required this.selectedRole,
    required this.roleLabels,
    required this.isActiveUser,
    required this.obscurePassword,
    required this.editingUser,
    required this.isSaving,
    required this.onRoleChanged,
    required this.onActiveChanged,
    required this.onTogglePasswordVisibility,
    required this.onSubmit,
    required this.onClear,
    required this.passwordValidator,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController usernameController;
  final TextEditingController firstNameController;
  final TextEditingController lastNameController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final TextEditingController passwordController;
  final String selectedRole;
  final Map<String, String> roleLabels;
  final bool isActiveUser;
  final bool obscurePassword;
  final AppUser? editingUser;
  final bool isSaving;
  final ValueChanged<String?> onRoleChanged;
  final ValueChanged<bool> onActiveChanged;
  final VoidCallback onTogglePasswordVisibility;
  final VoidCallback onSubmit;
  final VoidCallback onClear;
  final String? Function(String?) passwordValidator;

  @override
  Widget build(BuildContext context) {
    final isEditing = editingUser != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isEditing ? Icons.edit_rounded : Icons.person_add_alt_1,
                      color: AppTheme.primaryGreen,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    isEditing ? 'Editar usuario' : 'Registrar usuario',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppTheme.warmBrown,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Usuario',
                controller: usernameController,
                hintText: 'Ingrese el nombre de usuario',
                prefixIcon: Icons.person_outline_rounded,
                validator: Validators.usuario,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Nombres',
                controller: firstNameController,
                hintText: 'Ingrese los nombres',
                prefixIcon: Icons.badge_outlined,
                validator: (value) =>
                    Validators.required(value, fieldName: 'Nombres'),
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Apellidos',
                controller: lastNameController,
                hintText: 'Ingrese los apellidos',
                prefixIcon: Icons.badge_outlined,
                validator: (value) =>
                    Validators.required(value, fieldName: 'Apellidos'),
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Correo',
                controller: emailController,
                hintText: 'Ingrese el correo electrónico',
                keyboardType: TextInputType.emailAddress,
                prefixIcon: Icons.mail_outline_rounded,
                validator: Validators.correo,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Teléfono',
                controller: phoneController,
                hintText: 'Ingrese el teléfono',
                keyboardType: TextInputType.phone,
                prefixIcon: Icons.phone_outlined,
              ),
              const SizedBox(height: 14),
              CustomDropdown<String>(
                key: ValueKey(selectedRole),
                label: 'Rol',
                value: selectedRole,
                items: roleLabels.entries
                    .map(
                      (entry) => DropdownMenuItem<String>(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                    )
                    .toList(),
                onChanged: onRoleChanged,
                validator: (value) =>
                    value == null ? 'Rol es obligatorio' : null,
              ),
              const SizedBox(height: 12),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: isActiveUser,
                onChanged: onActiveChanged,
                activeTrackColor: AppTheme.primaryGreen,
                title: const Text('Usuario activo'),
              ),
              const SizedBox(height: 10),
              CustomTextField(
                label: isEditing
                    ? 'Nueva contraseña (opcional)'
                    : 'Contraseña temporal',
                controller: passwordController,
                obscureText: obscurePassword,
                prefixIcon: Icons.lock_outline_rounded,
                suffixIcon: IconButton(
                  onPressed: onTogglePasswordVisibility,
                  icon: Icon(
                    obscurePassword
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                  ),
                ),
                validator: passwordValidator,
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

class _UsersPanel extends StatelessWidget {
  const _UsersPanel({
    required this.users,
    required this.searchController,
    required this.roleFilterValue,
    required this.statusFilterValue,
    required this.roleLabels,
    required this.isLoading,
    required this.isDesktop,
    required this.onRoleFilterChanged,
    required this.onStatusFilterChanged,
    required this.onApplyFilters,
    required this.onClearFilters,
    required this.onRefresh,
    required this.onShowDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<AppUser> users;
  final TextEditingController searchController;
  final String roleFilterValue;
  final String statusFilterValue;
  final Map<String, String> roleLabels;
  final bool isLoading;
  final bool isDesktop;
  final ValueChanged<String?> onRoleFilterChanged;
  final ValueChanged<String?> onStatusFilterChanged;
  final VoidCallback onApplyFilters;
  final VoidCallback onClearFilters;
  final VoidCallback onRefresh;
  final ValueChanged<AppUser> onShowDetail;
  final ValueChanged<AppUser> onEdit;
  final ValueChanged<AppUser> onDelete;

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
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person_search_rounded,
                    color: AppTheme.primaryGreen,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Usuarios registrados',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppTheme.warmBrown,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: isLoading ? null : onRefresh,
                  tooltip: 'Recargar',
                  icon: const Icon(Icons.refresh_rounded),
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
              label: 'Buscar por usuario, nombre o correo',
              controller: searchController,
              prefixIcon: Icons.search_rounded,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                SizedBox(
                  width: 220,
                  child: CustomDropdown<String>(
                    key: ValueKey(roleFilterValue),
                    label: 'Rol',
                    value: roleFilterValue,
                    items: [
                      const DropdownMenuItem(
                        value: 'ALL',
                        child: Text('Todos'),
                      ),
                      ...roleLabels.entries.map(
                        (entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                      ),
                    ],
                    onChanged: onRoleFilterChanged,
                  ),
                ),
                SizedBox(
                  width: 220,
                  child: CustomDropdown<String>(
                    key: ValueKey(statusFilterValue),
                    label: 'Estado',
                    value: statusFilterValue,
                    items: const [
                      DropdownMenuItem(value: 'ALL', child: Text('Todos')),
                      DropdownMenuItem(value: 'ACTIVE', child: Text('Activo')),
                      DropdownMenuItem(
                        value: 'INACTIVE',
                        child: Text('Inactivo'),
                      ),
                    ],
                    onChanged: onStatusFilterChanged,
                  ),
                ),
                CustomButton(
                  label: 'Filtrar',
                  icon: Icons.filter_alt_rounded,
                  variant: CustomButtonVariant.primary,
                  onPressed: onApplyFilters,
                ),
                CustomButton(
                  label: 'Limpiar',
                  icon: Icons.clear_all_rounded,
                  variant: CustomButtonVariant.secondary,
                  onPressed: onClearFilters,
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (isLoading && users.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (users.isEmpty)
              const EmptyState(
                title: 'No hay usuarios para mostrar',
                message: 'Registra un usuario o ajusta los filtros.',
                icon: Icons.group_outlined,
              )
            else if (isDesktop)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _UsersTable(
                    users: users,
                    roleLabels: roleLabels,
                    onShowDetail: onShowDetail,
                    onEdit: onEdit,
                    onDelete: onDelete,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Mostrando 1 a ${users.length} de ${users.length} usuarios',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              )
            else
              _UsersCards(
                users: users,
                roleLabels: roleLabels,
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

class _UsersTable extends StatelessWidget {
  const _UsersTable({
    required this.users,
    required this.roleLabels,
    required this.onShowDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<AppUser> users;
  final Map<String, String> roleLabels;
  final ValueChanged<AppUser> onShowDetail;
  final ValueChanged<AppUser> onEdit;
  final ValueChanged<AppUser> onDelete;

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
        headingRowColor: WidgetStatePropertyAll(
          AppTheme.warmCream.withValues(alpha: 0.62),
        ),
        columns: const [
          DataColumn(label: Text('Usuario')),
          DataColumn(label: Text('Nombre')),
          DataColumn(label: Text('Correo')),
          DataColumn(label: Text('Rol')),
          DataColumn(label: Text('Estado')),
          DataColumn(label: Text('Acciones')),
        ],
        rows: users.map((user) {
          return DataRow(
            cells: [
              DataCell(Text(user.usuario)),
              DataCell(Text(user.nombre)),
              DataCell(Text(user.correo)),
              DataCell(Text(roleLabels[user.rol] ?? user.rol)),
              DataCell(_StatusPill(activo: user.activo)),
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
                        onPressed: () => onShowDetail(user),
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
                        onPressed: () => onEdit(user),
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
                        onPressed: () => onDelete(user),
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

class _UsersCards extends StatelessWidget {
  const _UsersCards({
    required this.users,
    required this.roleLabels,
    required this.onShowDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<AppUser> users;
  final Map<String, String> roleLabels;
  final ValueChanged<AppUser> onShowDetail;
  final ValueChanged<AppUser> onEdit;
  final ValueChanged<AppUser> onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: users.map((user) {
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
              Text(user.nombre, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text('Usuario: ${user.usuario}'),
              Text('Correo: ${user.correo}'),
              Text('Rol: ${roleLabels[user.rol] ?? user.rol}'),
              Text('Estado: ${user.activo ? 'Activo' : 'Inactivo'}'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  CustomButton(
                    label: 'Detalle',
                    icon: Icons.visibility_outlined,
                    variant: CustomButtonVariant.secondary,
                    onPressed: () => onShowDetail(user),
                  ),
                  CustomButton(
                    label: 'Editar',
                    icon: Icons.edit_rounded,
                    variant: CustomButtonVariant.secondary,
                    onPressed: () => onEdit(user),
                  ),
                  CustomButton(
                    label: 'Eliminar',
                    icon: Icons.delete_outline_rounded,
                    variant: CustomButtonVariant.danger,
                    onPressed: () => onDelete(user),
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

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.activo});

  final bool activo;

  @override
  Widget build(BuildContext context) {
    final color = activo ? const Color(0xFF2E7D32) : AppTheme.textMuted;
    final bg = activo
        ? const Color(0xFFE8F5E9)
        : AppTheme.border.withValues(alpha: 0.6);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        activo ? 'Activo' : 'Inactivo',
        style: TextStyle(
          color: color,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
        ),
      ),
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


