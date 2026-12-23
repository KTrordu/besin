const _baseLetters = {
  'a': 'àáâãäå',
  'c': 'ç',
  'e': 'èéêë',
  'g': 'ğ',
  'i': 'ìíîïı',
  'n': 'ñ',
  'o': 'òóôõö',
  's': 'ş',
  'u': 'ùúûü',
  'y': 'ýÿ',
};
final _toBase = {
  for (final MapEntry(key: base, value: accented) in _baseLetters.entries)
    for (final letter in accented.split('')) letter: base,
  'ß': 'ss',
  'æ': 'ae',
  'œ': 'oe',
};

/// Letters with a place of their own in the alphabet: '~' sorts after every
/// letter, so 'c~' comes after all words in c and before those in d.
const _ownLetters = {
  'tr': {'ç': 'c~', 'ğ': 'g~', 'ı': 'h~', 'ö': 'o~', 'ş': 's~', 'ü': 'u~'},
  'es': {'ñ': 'n~'},
};

/// Compares names alphabetically, ignoring case, the way [languageCode] does.
int compareNames(String a, String b, String languageCode) {
  final order = _sortKey(a, languageCode).compareTo(_sortKey(b, languageCode));
  return order != 0 ? order : a.compareTo(b);
}

/// [name] without case and accents, so that "sut" finds "Süt".
String searchKey(String name) =>
    _sortKey(name, '').replaceAll(RegExp('[\u0300-\u036f]'), '');

String _sortKey(String name, String languageCode) {
  final text = languageCode == 'tr' ? name.replaceAll('I', 'ı') : name;
  // Dart lowercases İ to an i followed by a combining dot.
  final lower = text.replaceAll('İ', 'i').toLowerCase();
  final own = _ownLetters[languageCode] ?? const {};
  return lower.split('').map((c) => own[c] ?? _toBase[c] ?? c).join();
}
