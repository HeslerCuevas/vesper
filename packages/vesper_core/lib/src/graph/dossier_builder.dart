import '../model/person_dossier.dart';

/// The people a card mentions, as the digestion read them (person entities only).
class PersonMention {
  const PersonMention({required this.cardId, required this.createdAt, required this.names});

  final String cardId;
  final DateTime createdAt;

  /// The names as written, such as `Dr. Marisol Vega` or `Teo`.
  final List<String> names;
}

/// A trait the Oracle gave for a person, with the card it was read from.
class TraitProposal {
  const TraitProposal({required this.personName, required this.text, required this.sourceCardId});

  final String personName;
  final String text;
  final String sourceCardId;
}

/// An action item as far as dossiers care: its words and the card it came from.
class OpenItemRef {
  const OpenItemRef({
    required this.id,
    required this.sourceCardId,
    required this.title,
    this.contextSnippet = '',
  });

  final String id;
  final String sourceCardId;
  final String title;
  final String contextSnippet;
}

/// How names are compared: case-folded, accents removed, titles dropped.
abstract final class PersonNames {
  static const titles = {
    'mr',
    'mrs',
    'ms',
    'miss',
    'mx',
    'dr',
    'doctor',
    'prof',
    'professor',
    'sir',
    'dame',
    'madam',
    'lord',
    'lady',
    'don',
    'dona',
    'sr',
    'sra',
    'srta',
    'senor',
    'senora',
    'senorita',
  };

  static const _accents = {
    'a': 'àáâãäåā',
    'e': 'èéêëē',
    'i': 'ìíîïī',
    'o': 'òóôõöō',
    'u': 'ùúûüū',
    'n': 'ñ',
    'c': 'ç',
  };

  static final Map<String, String> _plain = {
    for (final e in _accents.entries)
      for (final ch in e.value.split('')) ch: e.key,
  };

  static String _plainLower(String s) {
    final out = StringBuffer();
    for (final ch in s.toLowerCase().split('')) {
      out.write(_plain[ch] ?? ch);
    }
    return out.toString();
  }

  /// The words of [name] that identify the person: lower case, no accents or punctuation, and
  /// without leading titles ("Dr.", "Mrs", "Senora"). Empty when nothing is left.
  static List<String> tokens(String name) {
    final words = _plainLower(name)
        .replaceAll(RegExp(r"[^a-z0-9'\- ]"), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    while (words.length > 1 && titles.contains(words.first)) {
      words.removeAt(0);
    }
    if (words.length == 1 && titles.contains(words.first)) return const [];
    return words;
  }

  /// The comparable form of [name]: its [tokens] joined by one space. Empty for no name.
  static String key(String name) => tokens(name).join(' ');

  /// The letter a person's seal is stamped with: the first letter or digit of the name without
  /// its title, upper-cased. A name with none gives a full stop.
  static String initial(String name) {
    final shown = display(name);
    final match = RegExp(r'[\p{L}\p{N}]', unicode: true).firstMatch(shown);
    return match == null ? '.' : match.group(0)!.toUpperCase();
  }

  /// The name as it should be shown: trimmed, with a leading title removed.
  static String display(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    var start = 0;
    while (words.length - start > 1 &&
        titles.contains(_plainLower(words[start]).replaceAll(RegExp('[^a-z0-9]'), ''))) {
      start++;
    }
    return words.skip(start).join(' ');
  }
}

/// Builds and maintains People Dossiers (spec 04, task 8.1, Requirement 12). Pure: the app's
/// service reads the cards, calls [build] and stores what comes back.
///
/// - Names match by case-folded words with titles dropped, then by the dossier's aliases.
/// - A bare first name ("Marisol") joins a dossier only when exactly one person in the vault has
///   that first name; with two "Carlos" it stays on its own.
/// - A dossier appears once a person is mentioned in [minMentions] cards, and an existing dossier
///   is never removed here.
/// - Traits come from the Oracle, each with the card it was read from, and are never duplicated.
abstract final class DossierBuilder {
  static const minMentions = 2;

  /// The dossiers after [mentions] are taken into account. [existing] dossiers keep their id,
  /// name and everything the user did to them; new aliases, mentions and [traits] are added.
  /// [now] stamps what changed.
  static List<PersonDossier> build({
    required List<PersonMention> mentions,
    required List<PersonDossier> existing,
    List<TraitProposal> traits = const [],
    required DateTime now,
  }) {
    final people = _Directory(existing, mentions);

    // Which dossier each trait belongs to, by the same matching as the mentions.
    final traitsByPerson = <_Person, List<DossierTrait>>{};
    for (final t in traits) {
      final person = people.resolveName(t.personName);
      if (person == null) continue;
      (traitsByPerson[person] ??= []).add(
        DossierTrait(text: t.text.trim(), sourceCardId: t.sourceCardId),
      );
    }

    final out = <PersonDossier>[];
    final usedIds = {for (final d in existing) d.id};
    final byId = {for (final d in existing) d.id: d};
    for (final person in people.persons) {
      final had = person.existing;
      if (had == null && person.cards.length < minMentions) continue;

      final cards = person.cardsByRecency(mentions);
      final id = had?.id ?? _freshId(person.key, usedIds);
      usedIds.add(id);

      final aliases = <String>[...?had?.aliases];
      final known = {PersonNames.key(had?.name ?? person.display), ...aliases.map(PersonNames.key)};
      for (final variant in person.variants) {
        if (known.add(PersonNames.key(variant))) aliases.add(variant);
      }

      final merged = [...?had?.aggregatedTraits];
      final seen = {for (final t in merged) _traitKey(t.text)};
      for (final t in traitsByPerson[person] ?? const <DossierTrait>[]) {
        if (t.text.isEmpty || !cards.contains(t.sourceCardId)) continue;
        if (seen.add(_traitKey(t.text))) merged.add(t);
      }

      final dossier = PersonDossier(
        id: id,
        name: had?.name ?? person.display,
        aliases: aliases,
        aggregatedTraits: merged,
        mentionedInCardIds: cards,
        openActionItemIds: had?.openActionItemIds ?? const [],
        lastUpdatedAt: had?.lastUpdatedAt ?? now,
      );
      final unchanged = had != null && _sameContent(had, dossier);
      out.add(unchanged ? had : dossier.copyWith(lastUpdatedAt: now));
    }
    // An existing dossier nothing mentions any more stays as it is.
    final kept = {for (final d in out) d.id};
    for (final d in existing) {
      if (!kept.contains(d.id)) out.add(byId[d.id]!);
    }
    return out;
  }

  static bool _sameContent(PersonDossier a, PersonDossier b) =>
      a.name == b.name &&
      _eq(a.aliases, b.aliases) &&
      _eq(a.mentionedInCardIds, b.mentionedInCardIds) &&
      a.aggregatedTraits.length == b.aggregatedTraits.length;

  static bool _eq(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static String _traitKey(String text) => text
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static String _freshId(String key, Set<String> used) {
    final slug = key.replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_|_$'), '');
    final base = 'dossier_${slug.isEmpty ? 'person' : slug}';
    var id = base;
    var n = 2;
    while (used.contains(id)) {
      id = '${base}_${n++}';
    }
    return id;
  }

  // ------------------------------------------------------------------ open items

  /// The ids of the open action items that involve [dossier]: those from a card that mentions the
  /// person, and those whose title or context names them (by their name, an alias, or an
  /// unambiguous first name when [everyone] lists the other dossiers).
  static List<String> openItemsFor(
    PersonDossier dossier,
    List<OpenItemRef> items, {
    Set<String> mentionedCards = const {},
    Iterable<PersonDossier> everyone = const [],
  }) {
    final cards = mentionedCards.isEmpty ? dossier.mentionedInCardIds.toSet() : mentionedCards;
    final needles = {
      for (final n in [dossier.name, ...dossier.aliases])
        if (PersonNames.key(n).isNotEmpty) PersonNames.key(n),
      // A bare first name counts when no other dossier shares it ("Call Marisol").
      ?uniqueFirstName(dossier, everyone),
    };
    bool names(String text) {
      final haystack = ' ${PersonNames.tokens(text).join(' ')} ';
      return needles.any((n) => haystack.contains(' $n '));
    }

    return [
      for (final i in items)
        if (cards.contains(i.sourceCardId) || names(i.title) || names(i.contextSnippet)) i.id,
    ];
  }

  /// The first name of [dossier] when no other dossier in [everyone] has the same one, else null.
  static String? uniqueFirstName(PersonDossier dossier, Iterable<PersonDossier> everyone) {
    final first = PersonNames.tokens(dossier.name).firstOrNull;
    if (first == null) return null;
    for (final other in everyone) {
      if (other.id == dossier.id) continue;
      for (final n in [other.name, ...other.aliases]) {
        if (PersonNames.tokens(n).firstOrNull == first) return null;
      }
    }
    return first;
  }
  // ------------------------------------------------------------------ rename and merge

  /// [dossier] under a new name. The old name stays as an alias, so the next digestion still
  /// finds the person.
  static PersonDossier rename(PersonDossier dossier, String newName, {required DateTime now}) {
    final name = newName.trim();
    if (name.isEmpty || name == dossier.name) return dossier;
    final newKey = PersonNames.key(name);
    final aliases = <String>[];
    final seen = {newKey};
    for (final a in [dossier.name, ...dossier.aliases]) {
      if (seen.add(PersonNames.key(a))) aliases.add(a);
    }
    return dossier.copyWith(name: name, aliases: aliases, lastUpdatedAt: now);
  }

  /// [keep] with everything [absorb] knew: its name and aliases (so later mentions land on
  /// [keep]), its cards, traits and open items.
  static PersonDossier merge(PersonDossier keep, PersonDossier absorb, {required DateTime now}) {
    final aliases = <String>[...keep.aliases];
    final seen = {PersonNames.key(keep.name), ...aliases.map(PersonNames.key)};
    for (final a in [absorb.name, ...absorb.aliases]) {
      if (PersonNames.key(a).isNotEmpty && seen.add(PersonNames.key(a))) aliases.add(a);
    }
    final traits = [...keep.aggregatedTraits];
    final traitKeys = {for (final t in traits) _traitKey(t.text)};
    for (final t in absorb.aggregatedTraits) {
      if (traitKeys.add(_traitKey(t.text))) traits.add(t);
    }
    return keep.copyWith(
      aliases: aliases,
      aggregatedTraits: traits,
      mentionedInCardIds: {...keep.mentionedInCardIds, ...absorb.mentionedInCardIds}.toList(),
      openActionItemIds: {...keep.openActionItemIds, ...absorb.openActionItemIds}.toList(),
      lastUpdatedAt: now,
    );
  }
}

/// One person found while building: the cards that mention them and the spellings used.
class _Person {
  _Person(this.key, this.existing);

  /// The comparable full name, or the bare first name for someone only ever named that way.
  final String key;
  final PersonDossier? existing;
  final Set<String> cards = {};
  final Map<String, int> spellings = {};

  String? get dossierId => existing?.id;

  /// Every spelling seen, most common first (ties: the longer, then alphabetical).
  List<String> get variants => (spellings.keys.toList()
    ..sort((a, b) {
      final byCount = spellings[b]!.compareTo(spellings[a]!);
      if (byCount != 0) return byCount;
      final byLength = b.length.compareTo(a.length);
      return byLength != 0 ? byLength : a.compareTo(b);
    }));

  String get display => variants.isEmpty ? key : variants.first;

  /// The card ids, oldest mention first (ties by id), as stored.
  List<String> cardsByRecency(List<PersonMention> mentions) {
    final at = {for (final m in mentions) m.cardId: m.createdAt};
    final ids = cards.toList()
      ..sort((a, b) {
        final byDate = (at[a] ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true)).compareTo(
          at[b] ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        );
        return byDate != 0 ? byDate : a.compareTo(b);
      });
    return ids;
  }
}

/// Who is who: existing dossiers plus the people the mentions name, with the matching rules.
class _Directory {
  _Directory(List<PersonDossier> existing, List<PersonMention> mentions) {
    // Existing dossiers claim their name and aliases. A name two dossiers claim matches neither.
    final claims = <String, Set<String>>{};
    for (final d in existing) {
      final person = _Person(PersonNames.key(d.name), d);
      _byDossier[d.id] = person;
      for (final n in [d.name, ...d.aliases]) {
        final k = PersonNames.key(n);
        if (k.isNotEmpty) (claims[k] ??= {}).add(d.id);
      }
    }
    for (final e in claims.entries) {
      if (e.value.length == 1) _claimed[e.key] = _byDossier[e.value.single]!;
    }

    // Full names first, then bare first names against everyone with that first name.
    final bare = <PersonMention, List<String>>{};
    for (final m in mentions) {
      for (final name in m.names) {
        final key = PersonNames.key(name);
        if (key.isEmpty) continue;
        if (key.contains(' ')) {
          _see(m, name, key);
        } else {
          (bare[m] ??= []).add(name);
        }
      }
    }
    for (final e in bare.entries) {
      for (final name in e.value) {
        _see(e.key, name, PersonNames.key(name));
      }
    }
  }

  final Map<String, _Person> _byDossier = {};
  final Map<String, _Person> _claimed = {};
  final Map<String, _Person> _fresh = {};

  Iterable<_Person> get persons => [..._byDossier.values, ..._fresh.values];

  /// The person [name] stands for, or null when it names no one known yet.
  _Person? resolveName(String name) {
    final key = PersonNames.key(name);
    if (key.isEmpty) return null;
    final exact = _claimed[key] ?? _fresh[key];
    if (exact != null) return exact;
    if (!key.contains(' ')) return _uniqueFirstName(key);
    return null;
  }

  /// The one person whose first word is [first], or null with none or with two or more.
  _Person? _uniqueFirstName(String first) {
    final found = <_Person>{};
    for (final p in persons) {
      final words = <String>{
        if (p.key.isNotEmpty) p.key,
        for (final n in [if (p.existing != null) p.existing!.name, ...?p.existing?.aliases])
          PersonNames.key(n),
      };
      if (words.any((w) => w == first || w.startsWith('$first '))) found.add(p);
    }
    return found.length == 1 ? found.single : null;
  }

  void _see(PersonMention mention, String name, String key) {
    var person = _claimed[key] ?? _fresh[key];
    if (person == null && !key.contains(' ')) person = _uniqueFirstName(key);
    person ??= _fresh[key] = _Person(key, null);
    person.cards.add(mention.cardId);
    final shown = PersonNames.display(name);
    person.spellings[shown] = (person.spellings[shown] ?? 0) + 1;
  }
}
