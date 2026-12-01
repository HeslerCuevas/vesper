import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/pbt.dart';

final _t0 = DateTime.utc(2026, 11, 1);
final _now = DateTime.utc(2026, 11, 30);

PersonMention _m(String card, List<String> names, {int day = 0}) => PersonMention(
  cardId: card,
  createdAt: _t0.add(Duration(days: day)),
  names: names,
);

List<PersonDossier> _build(
  List<PersonMention> mentions, {
  List<PersonDossier> existing = const [],
  List<TraitProposal> traits = const [],
}) => DossierBuilder.build(mentions: mentions, existing: existing, traits: traits, now: _now);

PersonDossier _dossier(
  String id,
  String name, {
  List<String> aliases = const [],
  List<String> cards = const ['c1', 'c2'],
  List<DossierTrait> traits = const [],
}) => PersonDossier(
  id: id,
  name: name,
  aliases: aliases,
  aggregatedTraits: traits,
  mentionedInCardIds: cards,
  lastUpdatedAt: _t0,
);

void main() {
  configurePbt();

  group('names', () {
    test('case, accents, titles and punctuation do not matter', () {
      expect(PersonNames.key('Dr. Marisol  VEGA'), 'marisol vega');
      expect(PersonNames.key('Señora Ñandú'), 'nandu');
      expect(PersonNames.key("  mrs O'Neil "), "o'neil");
      expect(PersonNames.key('Sir'), '', reason: 'a title alone is not a name');
      expect(PersonNames.key('Doctor Who'), 'who');
      expect(PersonNames.key('Don'), '');
      expect(PersonNames.key('   '), '');
    });

    test('display drops the title and keeps the spelling', () {
      expect(PersonNames.display('Dr. Marisol Vega'), 'Marisol Vega');
      expect(PersonNames.display('  Teo '), 'Teo');
      expect(PersonNames.display('Prof Ana de Armas'), 'Ana de Armas');
    });
  });

  test('the seal initial is the first letter of the name without its title', () {
    expect(PersonNames.initial('marisol vega'), 'M');
    expect(PersonNames.initial('Dr. Teo Alvarez'), 'T');
    expect(PersonNames.initial('  \u00C1ngela'), '\u00C1');
    expect(PersonNames.initial('42nd Street'), '4');
    expect(PersonNames.initial('   '), '.');
  });

  group('creating dossiers', () {
    test('one mention makes nothing, two cards make a dossier', () {
      expect(
        _build([
          _m('c1', ['Marisol Vega']),
        ]),
        isEmpty,
      );
      final out = _build([
        _m('c1', ['Marisol Vega'], day: 1),
        _m('c2', ['marisol vega'], day: 3),
      ]);
      expect(out, hasLength(1));
      expect(out.single.name, 'Marisol Vega');
      expect(out.single.mentionedInCardIds, ['c1', 'c2']);
      expect(out.single.id, 'dossier_marisol_vega');
    });

    test('two mentions in one card are one mention', () {
      expect(
        _build([
          _m('c1', ['Teo', 'teo']),
        ]),
        isEmpty,
      );
    });

    test('a title is trimmed and the same person across spellings is one dossier', () {
      final out = _build([
        _m('c1', ['Dr. Marisol Vega']),
        _m('c2', ['Marisol Vega']),
        _m('c3', ['MARISOL VEGA']),
      ]);
      expect(out, hasLength(1));
      expect(out.single.mentionedInCardIds, ['c1', 'c2', 'c3']);
      expect(out.single.name, 'Marisol Vega');
    });

    test('a first name joins the one person who has it', () {
      final out = _build([
        _m('c1', ['Marisol Vega']),
        _m('c2', ['Marisol']),
        _m('c3', ['marisol']),
      ]);
      expect(out, hasLength(1));
      expect(out.single.mentionedInCardIds, ['c1', 'c2', 'c3']);
      expect(out.single.aliases, ['Marisol'], reason: 'the short form is remembered as an alias');
    });

    test('a first name shared by two people joins neither', () {
      final out = _build([
        _m('c1', ['Carlos Perez']),
        _m('c2', ['Carlos Perez']),
        _m('c3', ['Carlos Gomez']),
        _m('c4', ['Carlos Gomez']),
        _m('c5', ['Carlos']),
      ]);
      expect(out.map((d) => d.name).toSet(), {'Carlos Perez', 'Carlos Gomez'});
      for (final d in out) {
        expect(d.mentionedInCardIds, isNot(contains('c5')));
      }
    });

    test('the bare first name alone becomes its own dossier at two cards', () {
      final out = _build([
        _m('c1', ['Teo']),
        _m('c2', ['Teo']),
      ]);
      expect(out.single.name, 'Teo');
    });
  });

  group('existing dossiers', () {
    test('match by name or alias, keep their id and name, and add the new mentions', () {
      final marisol = _dossier('dossier_marisol', 'Marisol Vega', aliases: ['Mari']);
      final out = _build(
        [
          _m('c1', ['Marisol Vega']),
          _m('c2', ['Mari']),
          _m('c9', ['Dr. Marisol Vega']),
        ],
        existing: [marisol],
      );
      expect(out, hasLength(1));
      expect(out.single.id, 'dossier_marisol');
      expect(out.single.name, 'Marisol Vega');
      expect(out.single.mentionedInCardIds, ['c1', 'c2', 'c9']);
    });

    test('a first name matches an existing dossier only when it is unambiguous', () {
      final out = _build(
        [
          _m('c1', ['Teo']),
        ],
        existing: [_dossier('d_teo', 'Teo Alvarez')],
      );
      expect(out.single.mentionedInCardIds, ['c1']);

      final two = _build(
        [
          _m('c1', ['Teo']),
        ],
        existing: [_dossier('d_a', 'Teo Alvarez'), _dossier('d_b', 'Teo Ruiz')],
      );
      expect(two.firstWhere((d) => d.id == 'd_a').mentionedInCardIds, isEmpty);
      expect(two.firstWhere((d) => d.id == 'd_b').mentionedInCardIds, isEmpty);
    });

    test('a dossier whose cards are all gone is kept, with the mentions of live cards only', () {
      final old = _dossier(
        'd_old',
        'Ana Ruiz',
        cards: ['gone1', 'gone2'],
        traits: const [DossierTrait(text: 'Plays the cello', sourceCardId: 'gone1')],
      );
      final out = _build(const [], existing: [old]);
      expect(out.single.id, 'd_old');
      expect(out.single.name, 'Ana Ruiz');
      expect(out.single.mentionedInCardIds, isEmpty);
      expect(out.single.aggregatedTraits.single.text, 'Plays the cello');
    });
    test('a dossier that does not change keeps its last-updated time', () {
      final out = _build([
        _m('c1', ['Teo Alvarez']),
        _m('c2', ['Teo Alvarez']),
      ]);
      final again = DossierBuilder.build(
        mentions: [
          _m('c1', ['Teo Alvarez']),
          _m('c2', ['Teo Alvarez']),
        ],
        existing: out,
        now: _now.add(const Duration(days: 1)),
      );
      expect(again.single.lastUpdatedAt, out.single.lastUpdatedAt);
    });
  });

  group('traits', () {
    final mentions = [
      _m('c1', ['Marisol Vega']),
      _m('c2', ['Marisol Vega']),
    ];

    test('are added with the card they came from, matched by name', () {
      final out = _build(
        mentions,
        traits: const [
          TraitProposal(personName: 'Marisol', text: 'Prefers morning calls', sourceCardId: 'c2'),
        ],
      );
      expect(out.single.aggregatedTraits.single.text, 'Prefers morning calls');
      expect(out.single.aggregatedTraits.single.sourceCardId, 'c2');
    });

    test('are never duplicated, and an existing trait is kept as it is', () {
      final existing = _dossier(
        'd',
        'Marisol Vega',
        traits: const [DossierTrait(text: 'Prefers morning calls', sourceCardId: 'c1')],
      );
      final out = _build(
        mentions,
        existing: [existing],
        traits: const [
          TraitProposal(
            personName: 'Marisol Vega',
            text: 'prefers morning calls.',
            sourceCardId: 'c2',
          ),
          TraitProposal(personName: 'Marisol Vega', text: 'Likes green tea', sourceCardId: 'c2'),
        ],
      );
      expect(out.single.aggregatedTraits.map((t) => t.text), [
        'Prefers morning calls',
        'Likes green tea',
      ]);
      expect(out.single.aggregatedTraits.first.sourceCardId, 'c1');
    });

    test('are dropped when the person has no dossier, or the card does not mention them', () {
      final out = _build(
        mentions,
        traits: const [
          TraitProposal(personName: 'Nobody Known', text: 'Tall', sourceCardId: 'c1'),
          TraitProposal(personName: 'Marisol Vega', text: 'Collects maps', sourceCardId: 'c77'),
          TraitProposal(personName: 'Marisol Vega', text: '   ', sourceCardId: 'c1'),
        ],
      );
      expect(out.single.aggregatedTraits, isEmpty);
    });
  });

  group('open action items', () {
    final marisol = _dossier('d', 'Marisol Vega', aliases: ['Mari'], cards: ['c1', 'c2']);
    const items = [
      OpenItemRef(id: 'a1', sourceCardId: 'c1', title: 'Send the draft'),
      OpenItemRef(id: 'a2', sourceCardId: 'z9', title: 'Call Mari about the deck'),
      OpenItemRef(
        id: 'a3',
        sourceCardId: 'z9',
        title: 'Buy tea',
        contextSnippet: 'for marisol vega',
      ),
      OpenItemRef(id: 'a4', sourceCardId: 'z9', title: 'Renew the passport'),
      OpenItemRef(id: 'a5', sourceCardId: 'z9', title: 'Email Marisa'),
    ];

    test('join by the source card, or by a name or alias in the title or context', () {
      expect(DossierBuilder.openItemsFor(marisol, items), ['a1', 'a2', 'a3']);
    });

    test('a bare first name counts only when no other dossier shares it', () {
      final other = _dossier('o', 'Marisol Ortiz', cards: ['x1']);
      const named = [
        OpenItemRef(id: 'f1', sourceCardId: 'z9', title: 'Call Marisol about the deck'),
      ];
      expect(DossierBuilder.openItemsFor(marisol, named), ['f1'], reason: 'no one to compare with');
      expect(DossierBuilder.openItemsFor(marisol, named, everyone: [marisol]), ['f1']);
      expect(DossierBuilder.openItemsFor(marisol, named, everyone: [marisol, other]), isEmpty);
      expect(DossierBuilder.uniqueFirstName(marisol, [marisol, other]), isNull);
      expect(DossierBuilder.uniqueFirstName(marisol, [marisol]), 'marisol');
    });

    test('match whole words only', () {
      final mar = _dossier('d', 'Mar', cards: ['c1']);
      expect(DossierBuilder.openItemsFor(mar, items), ['a1']);
    });
  });

  group('rename and merge', () {
    test('rename keeps the old name as an alias so later mentions still land here', () {
      final d = _dossier('d', 'Marisol Vega', aliases: ['Mari']);
      final renamed = DossierBuilder.rename(d, 'Mari V.', now: _now);
      expect(renamed.name, 'Mari V.');
      expect(renamed.aliases, containsAll(['Marisol Vega', 'Mari']));
      final out = _build(
        [
          _m('c5', ['Marisol Vega']),
        ],
        existing: [renamed],
      );
      expect(out.single.mentionedInCardIds, contains('c5'));
      expect(DossierBuilder.rename(d, '  ', now: _now), d);
    });

    test('merge keeps one dossier with both people\'s names, cards and traits', () {
      final a = _dossier(
        'a',
        'Marisol Vega',
        cards: ['c1', 'c2'],
        traits: const [DossierTrait(text: 'Likes tea', sourceCardId: 'c1')],
      );
      final b = _dossier(
        'b',
        'Mari',
        aliases: ['M. Vega'],
        cards: ['c2', 'c3'],
        traits: const [
          DossierTrait(text: 'likes tea!', sourceCardId: 'c3'),
          DossierTrait(text: 'Draws maps', sourceCardId: 'c3'),
        ],
      );
      final merged = DossierBuilder.merge(a, b, now: _now);
      expect(merged.id, 'a');
      expect(merged.aliases, ['Mari', 'M. Vega']);
      expect(merged.mentionedInCardIds.toSet(), {'c1', 'c2', 'c3'});
      expect(merged.aggregatedTraits.map((t) => t.text), ['Likes tea', 'Draws maps']);
      final out = _build(
        [
          _m('c8', ['Mari']),
          _m('c9', ['M. Vega']),
        ],
        existing: [merged],
      );
      expect(out.single.mentionedInCardIds, containsAll(['c8', 'c9']));
    });
  });

  group('properties', () {
    final nameArb = constantFrom([
      'Marisol Vega',
      'marisol vega',
      'Dr. Marisol Vega',
      'Marisol',
      'Teo Alvarez',
      'Teo',
      'Carlos Perez',
      'Carlos Gomez',
      'Carlos',
      'Ana',
    ]);
    final mentionArb = list(
      combine2(integer(min: 0, max: 9), list(nameArb, minLength: 1, maxLength: 3)),
      maxLength: 14,
    );

    List<PersonMention> mentionsOf(List<(int, List<String>)> raw) => [
      for (final (i, (day, names)) in raw.indexed) _m('c$i', names, day: day),
    ];

    property('building twice changes nothing, and the order of the mentions does not matter', () {
      forAll(mentionArb, (raw) {
        final mentions = mentionsOf(raw);
        final once = _build(mentions);
        final twice = _build(mentions, existing: once);
        expect(
          [for (final d in twice) (d.id, d.mentionedInCardIds)],
          [for (final d in once) (d.id, d.mentionedInCardIds)],
        );
        final shuffled = _build(mentions.reversed.toList());
        String shape(List<PersonDossier> ds) =>
            ([for (final d in ds) '${d.name}:${d.mentionedInCardIds.join(",")}']..sort()).join('|');
        expect(shape(shuffled), shape(once));
      });
    });

    property('every dossier has at least two cards, each of which exists, with no repeats', () {
      forAll(mentionArb, (raw) {
        final mentions = mentionsOf(raw);
        final ids = {for (final m in mentions) m.cardId};
        for (final d in _build(mentions)) {
          expect(d.mentionedInCardIds.length, greaterThanOrEqualTo(DossierBuilder.minMentions));
          expect(d.mentionedInCardIds.toSet().length, d.mentionedInCardIds.length);
          expect(ids.containsAll(d.mentionedInCardIds), isTrue);
        }
      });
    });
  });
}
