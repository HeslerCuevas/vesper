/// The offline template for a goal's micro-steps (spec 05, Requirement 5.5): open the
/// materials, outline, do the first small piece, review. It is what the Micro-Step Splitter
/// falls back to when the crew and the compile service are out of reach, adapted with the
/// goal's own words.
abstract final class LocalMicroSteps {
  /// How many steps the template makes.
  static const int count = 4;

  /// The longest a step title may be (the same bound as the wire contract).
  static const int maxTitleLength = 140;

  /// The longest stretch of the goal's words put into a step.
  static const int maxKeywordLength = 60;

  /// A goal usually starts with one of these. The steps already say what to do, so the verb
  /// is dropped and the rest is kept as the subject ("Learn Spanish" gives "Spanish").
  static const Set<String> _leadingVerbs = {
    'learn',
    'plan',
    'write',
    'finish',
    'prepare',
    'study',
    'organize',
    'organise',
    'build',
    'start',
    'make',
    'create',
    'read',
    'complete',
    'practice',
    'practise',
    'improve',
    'launch',
    'design',
    'master',
    'get',
    'do',
  };

  /// The words the steps are about, taken from [goal]; "this goal" when it has none.
  static String keywords(String goal) {
    var text = goal.replaceAll(RegExp(r'\s+'), ' ').trim();
    text = text.replaceAll(RegExp(r'[.!?:;,\s]+$'), '');
    final words = text.split(' ');
    if (words.length > 1 && _leadingVerbs.contains(words.first.toLowerCase())) {
      text = words.skip(1).join(' ');
    }
    if (text.isEmpty) return 'this goal';
    if (text.length > maxKeywordLength) {
      final cut = text.substring(0, maxKeywordLength);
      final space = cut.lastIndexOf(' ');
      text = (space > 20 ? cut.substring(0, space) : cut).trimRight();
    }
    return text;
  }

  /// [count] steps for [goal]: verb first, each about ten minutes, in the order to do them.
  static List<String> forGoal(String goal) {
    final subject = keywords(goal);
    return [
          'Open your notes and materials for $subject',
          'Outline the main parts of $subject',
          'Do the first small piece of $subject',
          'Review what you did and note the next step for $subject',
        ]
        .map((s) => s.length <= maxTitleLength ? s : s.substring(0, maxTitleLength).trimRight())
        .toList();
  }
}
