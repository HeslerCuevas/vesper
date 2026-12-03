/// [text] with its first letter in capitals and the rest left as written ("coffee, espresso" becomes
/// "Coffee, espresso"). Empty text stays empty.
String sentenceCase(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return trimmed;
  return trimmed[0].toUpperCase() + trimmed.substring(1);
}
