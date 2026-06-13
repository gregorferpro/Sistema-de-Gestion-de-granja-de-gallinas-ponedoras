import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class CustomDatePickerField extends StatefulWidget {
  const CustomDatePickerField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
    this.initialDate,
    this.enabled = true,
    this.required = false,
    this.locale = const Locale('es', 'BO'),
    this.prefixIcon = Icons.calendar_month_rounded,
    this.clearable = false,
    super.key,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final DateTime? initialDate;
  final bool enabled;
  final bool required;
  final Locale locale;
  final IconData prefixIcon;
  final bool clearable;

  @override
  State<CustomDatePickerField> createState() => _CustomDatePickerFieldState();
}

class _CustomDatePickerFieldState extends State<CustomDatePickerField> {
  final TextEditingController _controller = TextEditingController();
  static final DateFormat _displayFormatter = DateFormat('dd/MM/yyyy');

  @override
  void initState() {
    super.initState();
    _syncController();
  }

  @override
  void didUpdateWidget(covariant CustomDatePickerField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _syncController();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: _controller,
      readOnly: true,
      enabled: widget.enabled,
      onTap: _pickDate,
      validator: widget.required
          ? (value) =>
                (value == null || value.trim().isEmpty) ? 'Fecha obligatoria' : null
          : null,
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: Icon(widget.prefixIcon),
        suffixIcon: widget.clearable && widget.value != null
            ? IconButton(
                tooltip: 'Limpiar fecha',
                onPressed: widget.enabled
                    ? () {
                        widget.onChanged(null);
                      }
                    : null,
                icon: const Icon(Icons.clear_rounded),
              )
            : null,
      ),
    );
  }

  Future<void> _pickDate() async {
    if (!widget.enabled) return;

    final today = DateTime.now();
    final firstDate = widget.firstDate ?? DateTime(2000);
    final lastDate = widget.lastDate ?? DateTime(2100);
    var initialDate = widget.value ?? widget.initialDate ?? today;
    if (initialDate.isBefore(firstDate)) initialDate = firstDate;
    if (initialDate.isAfter(lastDate)) initialDate = lastDate;

    final pickedDate = await showDatePicker(
      context: context,
      locale: widget.locale,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );

    if (pickedDate == null) return;
    widget.onChanged(DateTime(pickedDate.year, pickedDate.month, pickedDate.day));
  }

  void _syncController() {
    final value = widget.value;
    _controller.text = value == null ? '' : _displayFormatter.format(value);
  }
}


