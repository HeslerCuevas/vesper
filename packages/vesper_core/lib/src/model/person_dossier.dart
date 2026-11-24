import 'package:freezed_annotation/freezed_annotation.dart';

import 'utc_date_time_converter.dart';

part 'person_dossier.freezed.dart';
part 'person_dossier.g.dart';

@freezed
abstract class DossierTrait with _$DossierTrait {
  const factory DossierTrait({required String text, required String sourceCardId}) = _DossierTrait;

  factory DossierTrait.fromJson(Map<String, dynamic> json) => _$DossierTraitFromJson(json);
}

/// Auto-maintained profile of a person mentioned in 2+ cards (REQ-SYN-05).
@freezed
abstract class PersonDossier with _$PersonDossier {
  const factory PersonDossier({
    required String id,
    required String name,
    @Default(<String>[]) List<String> aliases,
    @Default(<DossierTrait>[]) List<DossierTrait> aggregatedTraits,
    required List<String> mentionedInCardIds,
    @Default(<String>[]) List<String> openActionItemIds,
    @UtcDateTimeConverter() required DateTime lastUpdatedAt,
  }) = _PersonDossier;

  factory PersonDossier.fromJson(Map<String, dynamic> json) => _$PersonDossierFromJson(json);
}
