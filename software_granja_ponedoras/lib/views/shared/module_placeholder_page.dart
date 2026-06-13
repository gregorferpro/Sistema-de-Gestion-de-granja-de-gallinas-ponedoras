import 'package:flutter/material.dart';

import '../../core/widgets/app_shell.dart';
import '../../core/widgets/section_title.dart';

class ModulePlaceholderPage extends StatelessWidget {
  const ModulePlaceholderPage({
    required this.rol,
    required this.selectedPath,
    required this.title,
    required this.description,
    required this.icon,
    super.key,
  });

  final String rol;
  final String selectedPath;
  final String title;
  final String description;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return AppShell(
      rol: rol,
      selectedPath: selectedPath,
      title: title,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 46),
                  const SizedBox(height: 18),
                  SectionTitle(title: title, subtitle: description),
                  const SizedBox(height: 18),
                  Text(
                    'Este módulo está disponible para navegación y se encuentra en consolidación funcional. Puedes continuar operando el resto del sistema sin interrupciones.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

