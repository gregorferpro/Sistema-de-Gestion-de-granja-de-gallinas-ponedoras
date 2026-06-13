import 'package:intl/intl.dart';

class Formatters {
  static final DateFormat _dateFormatter = DateFormat('dd/MM/yyyy');
  static final DateFormat _monthFormatter = DateFormat('MMMM yyyy', 'es');
  static final NumberFormat _currencyFormatter = NumberFormat.currency(
    locale: 'es_BO',
    symbol: 'Bs ',
  );

  static String date(DateTime value) => _dateFormatter.format(value);

  static String mes(DateTime value) => _monthFormatter.format(value);

  static String currency(num value) => _currencyFormatter.format(value);
}

