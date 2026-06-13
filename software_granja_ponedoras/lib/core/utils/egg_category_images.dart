String eggCategoryImage(String categoria) {
  final normalized = _normalize(categoria);

  if (_containsAny(normalized, const ['first', 'primera'])) {
    return 'assets/images/primera.png';
  }
  if (_containsAny(normalized, const ['second', 'segunda'])) {
    return 'assets/images/segunda.png';
  }
  if (_containsAny(normalized, const ['third', 'tercera'])) {
    return 'assets/images/tercera.png';
  }
  if (_containsAny(normalized, const ['fourth', 'cuarta'])) {
    return 'assets/images/cuarta.png';
  }
  if (_containsAny(normalized, const ['fifth', 'quinta'])) {
    return 'assets/images/quinta.png';
  }
  if (_containsAny(normalized, const ['cracked', 'picado'])) {
    return 'assets/images/picado.png';
  }
  if (_containsAny(normalized, const ['stained', 'manchado', 'manchados'])) {
    return 'assets/images/manchados.png';
  }
  if (_containsAny(normalized, const ['extra', 'especial', 'doble', 'yema'])) {
    return 'assets/images/especial.png';
  }

  return 'assets/images/primera.png';
}

String _normalize(String value) {
  return value.trim().toLowerCase().replaceAll(RegExp(r'[_\-\s]+'), ' ');
}

bool _containsAny(String value, List<String> tokens) {
  for (final token in tokens) {
    if (value.contains(token)) return true;
  }
  return false;
}

