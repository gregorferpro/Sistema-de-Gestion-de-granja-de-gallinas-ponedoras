class AppConstants {
  static const String appName = 'Sistema de Gestión Avícola';
  static const String appSubtitle = 'Control integral para granjas ponedoras';

  static const String roleAdmin = 'SUPERUSER';
  static const String roleOperator = 'OPERATOR';
  static const String roleClient = 'CLIENT';

  static const List<String> eggCategories = [
    'FIRST',
    'SECOND',
    'THIRD',
    'FOURTH',
    'FIFTH',
    'CRACKED',
    'STAINED',
    'EXTRA',
  ];

  static const List<String> paymentMethods = ['CASH', 'QR'];
}
