import 'package:flutter/material.dart';

class DataTableCard extends StatelessWidget {
  const DataTableCard({
    required this.title,
    required this.columns,
    required this.rows,
    super.key,
  });

  final String title;
  final List<DataColumn> columns;
  final List<DataRow> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(columns: columns, rows: rows),
            ),
          ],
        ),
      ),
    );
  }
}
