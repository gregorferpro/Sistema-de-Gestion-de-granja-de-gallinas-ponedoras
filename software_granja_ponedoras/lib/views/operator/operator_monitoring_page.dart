import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../admin/monitoring_page.dart';

class OperatorMonitoringPage extends StatelessWidget {
  const OperatorMonitoringPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const MonitoringPage(
      rol: AppConstants.roleOperator,
      selectedPath: '/operator/monitoring',
      pageTitle: 'Monitoreo avícola',
    );
  }
}

