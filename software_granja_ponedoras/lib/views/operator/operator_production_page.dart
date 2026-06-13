import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../admin/production_page.dart';

class OperatorProductionPage extends StatelessWidget {
  const OperatorProductionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProductionPage(
      rol: AppConstants.roleOperator,
      selectedPath: '/operator/production',
      pageTitle: 'Producción diaria',
    );
  }
}

