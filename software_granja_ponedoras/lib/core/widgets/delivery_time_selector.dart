import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

Future<TimeOfDay?> showDeliveryTimeSelector({
  required BuildContext context,
  TimeOfDay? initialTime,
}) {
  return showModalBottomSheet<TimeOfDay>(
    context: context,
    showDragHandle: true,
    backgroundColor: const Color(0xFF1E1E20),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => _DeliveryTimeWheel(initialTime: initialTime),
  );
}

String formatDeliveryTime(TimeOfDay time) => _formatTime(time);

class _DeliveryTimeWheel extends StatefulWidget {
  const _DeliveryTimeWheel({this.initialTime});

  final TimeOfDay? initialTime;

  @override
  State<_DeliveryTimeWheel> createState() => _DeliveryTimeWheelState();
}

class _DeliveryTimeWheelState extends State<_DeliveryTimeWheel> {
  static const double itemExtent = 46;
  static const List<int> _businessHours = [
    8,
    9,
    10,
    11,
    12,
    13,
    14,
    15,
    16,
    17,
    18,
  ];

  late int _hour24;
  late int _minute;

  @override
  void initState() {
    super.initState();
    final initial = _clampToBusinessHours(
      widget.initialTime ?? TimeOfDay.now(),
    );
    _hour24 = initial.hour;
    _minute = initial.minute;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFF303034),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'Cancelar',
                ),
                const Expanded(
                  child: Text(
                    'Hora de entrega',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFFFFA726),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.of(context).pop(_selectedTime),
                  icon: const Icon(Icons.check_rounded),
                  tooltip: 'Aceptar',
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 230,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    height: itemExtent,
                    decoration: BoxDecoration(
                      color: const Color(0xFF353539),
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _WheelColumn(
                          initialItem: _businessHours.indexOf(_hour24),
                          itemCount: _businessHours.length,
                          itemBuilder: (index) =>
                              '${_toHour12(_businessHours[index])}',
                          onSelectedItemChanged: (index) {
                            setState(() {
                              _hour24 = _businessHours[index];
                              if (_hour24 == 18) _minute = 0;
                            });
                          },
                        ),
                      ),
                      Expanded(
                        child: _WheelColumn(
                          key: ValueKey('minute-$_hour24'),
                          initialItem: _minute,
                          itemCount: _hour24 == 18 ? 1 : 60,
                          itemBuilder: (index) =>
                              index.toString().padLeft(2, '0'),
                          onSelectedItemChanged: (index) {
                            setState(() => _minute = index);
                          },
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            _hour24 < 12 ? 'a. m.' : 'p. m.',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  TimeOfDay get _selectedTime {
    return TimeOfDay(hour: _hour24, minute: _minute);
  }

  static TimeOfDay _clampToBusinessHours(TimeOfDay time) {
    if (time.hour < 8) return const TimeOfDay(hour: 8, minute: 0);
    if (time.hour > 18) return const TimeOfDay(hour: 18, minute: 0);
    if (time.hour == 18 && time.minute > 0) {
      return const TimeOfDay(hour: 18, minute: 0);
    }
    return time;
  }

  static int _toHour12(int hour24) {
    final hour = hour24 % 12;
    return hour == 0 ? 12 : hour;
  }
}

class _WheelColumn extends StatelessWidget {
  const _WheelColumn({
    super.key,
    required this.initialItem,
    required this.itemCount,
    required this.itemBuilder,
    required this.onSelectedItemChanged,
  });

  final int initialItem;
  final int itemCount;
  final String Function(int index) itemBuilder;
  final ValueChanged<int> onSelectedItemChanged;

  @override
  Widget build(BuildContext context) {
    return CupertinoPicker.builder(
      scrollController: FixedExtentScrollController(initialItem: initialItem),
      itemExtent: _DeliveryTimeWheelState.itemExtent,
      magnification: 1.12,
      squeeze: 1.12,
      useMagnifier: true,
      diameterRatio: 1.25,
      selectionOverlay: const SizedBox.shrink(),
      onSelectedItemChanged: onSelectedItemChanged,
      childCount: itemCount,
      itemBuilder: (context, index) {
        return Center(
          child: Text(
            itemBuilder(index),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      },
    );
  }
}

String _formatTime(TimeOfDay time) {
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}
