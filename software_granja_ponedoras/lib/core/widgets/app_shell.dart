import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/notifications_controller.dart';
import '../responsive/responsive_layout.dart';
import 'app_sidebar.dart';

class AppShell extends StatelessWidget {
  const AppShell({
    required this.rol,
    required this.selectedPath,
    required this.title,
    required this.child,
    super.key,
  });

  final String rol;
  final String selectedPath;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ResponsiveLayout(
      mobile: Scaffold(
        appBar: AppBar(title: Text(title)),
        drawer: Drawer(
          child: AppSidebar(
            rol: rol,
            selectedPath: selectedPath,
            compact: true,
          ),
        ),
        body: _buildContent(showTopBar: false),
      ),
      tablet: Scaffold(
        body: Row(
          children: [
            AppSidebar(rol: rol, selectedPath: selectedPath, compact: true),
            Expanded(child: _buildContent(showTopBar: true)),
          ],
        ),
      ),
      desktop: Scaffold(
        body: Row(
          children: [
            AppSidebar(rol: rol, selectedPath: selectedPath),
            Expanded(child: _buildContent(showTopBar: true)),
          ],
        ),
      ),
    );
  }

  Widget _buildContent({required bool showTopBar}) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: showTopBar
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _ShellTopBar(),
                  const SizedBox(height: 16),
                  Expanded(child: child),
                ],
              )
            : child,
      ),
    );
  }
}

class _ShellTopBar extends StatefulWidget {
  const _ShellTopBar();

  @override
  State<_ShellTopBar> createState() => _ShellTopBarState();
}

class _ShellTopBarState extends State<_ShellTopBar> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<NotificationsController>().loadNotifications(silent: true);
    });
  }

  Future<void> _openNotifications() async {
    final controller = context.read<NotificationsController>();
    await controller.loadNotifications(silent: true);
    if (!mounted) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return const _NotificationsSheet();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();
    final notificationsController = context.watch<NotificationsController>();
    final currentName = authController.currentUser?.nombre.trim() ?? '';
    final userName = currentName.isNotEmpty ? currentName : 'Usuario';
    final initial = userName.substring(0, 1).toUpperCase();
    final unread = notificationsController.unreadCount;

    return Row(
      children: [
        const Spacer(),
        _TopBarIconButton(
          icon: Icons.notifications_none_rounded,
          tooltip: 'Notificaciones',
          unreadCount: unread,
          onPressed: _openNotifications,
        ),
        const SizedBox(width: 8),
        const _TopBarIconButton(
          icon: Icons.help_outline_rounded,
          tooltip: 'Ayuda',
        ),
        const SizedBox(width: 14),
        CircleAvatar(
          radius: 18,
          backgroundColor: const Color(0xFFF2E8DD),
          child: Text(
            initial,
            style: const TextStyle(
              color: Color(0xFF41211A),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _TopBarIconButton extends StatelessWidget {
  const _TopBarIconButton({
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.unreadCount = 0,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          onPressed: onPressed ?? () {},
          tooltip: tooltip,
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            side: const BorderSide(color: Color(0xFFE7D7CC)),
          ),
          icon: Icon(icon, color: const Color(0xFF493129)),
        ),
        if (unreadCount > 0)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xFFB71C1C),
                borderRadius: BorderRadius.circular(10),
              ),
              constraints: const BoxConstraints(minWidth: 16),
              child: Text(
                unreadCount > 99 ? '99+' : unreadCount.toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _NotificationsSheet extends StatelessWidget {
  const _NotificationsSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: SizedBox(
          height: 480,
          child: Consumer<NotificationsController>(
            builder: (context, notificationsController, _) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Notificaciones',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (notificationsController.unreadCount > 0)
                        Text(
                          '${notificationsController.unreadCount} sin leer',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF7B4B3A),
                          ),
                        ),
                      const Spacer(),
                      IconButton(
                        onPressed: notificationsController.isLoading
                            ? null
                            : () => notificationsController.loadNotifications(),
                        icon: const Icon(Icons.refresh_rounded),
                        tooltip: 'Recargar',
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        if (notificationsController.isLoading &&
                            notificationsController.notifications.isEmpty) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (notificationsController.notifications.isEmpty) {
                          return Center(
                            child: Text(
                              notificationsController.errorMessage ??
                                  'No hay notificaciones.',
                              style: const TextStyle(
                                color: Color(0xFF6D5A53),
                              ),
                            ),
                          );
                        }

                        return ListView.separated(
                          itemCount:
                              notificationsController.notifications.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final item =
                                notificationsController.notifications[index];
                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: item.read
                                    ? Colors.white
                                    : const Color(0xFFFFF5EB),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFE9D9CC),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.title,
                                          style: TextStyle(
                                            fontWeight: item.read
                                                ? FontWeight.w600
                                                : FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(item.message),
                                        const SizedBox(height: 6),
                                        Text(
                                          _formatNotificationDate(item.date),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF7A6962),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (!item.read)
                                    TextButton(
                                      onPressed: notificationsController.isSaving
                                          ? null
                                          : () => notificationsController
                                              .markAsRead(item.id),
                                      child: const Text('Marcar leída'),
                                    ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  static String _formatNotificationDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final mes = date.month.toString().padLeft(2, '0');
    final anio = date.year.toString();
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$mes/$anio $hour:$minute';
  }
}


