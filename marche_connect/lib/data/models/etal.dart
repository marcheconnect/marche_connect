
 // =====================================================================
 //  etal.dart : la boutique d'un commerçant au marché
 //
 //  Exigence MAR-05 : étal identifiable (nom, marché, emplacement).
 //  Exigence ACH-01 : numéro d'appel, emplacement et avis visibles
 //  avant de commander.
 // =====================================================================

import 'enums.dart';

class Etal {
  const Etal({
    required this.id,
    required this.nom,
    required this.nomCommercant,
    required this.telephone,
    required this.marche,
    required this.commune,
    required this.emplacement,
    required this.categories,
    this.proprietaireUid,
    this.photoUrl,
    this.noteMoyenne = 0,
    this.nombreAvis = 0,
    this.misEnAvant = false,
    this.ouvert = true,
    this.enSolde = false,
    this.remiseSolde,
  });

  /// Identifiant unique de l'étal.
  final String id;

  /// UID Firebase du commerçant propriétaire.
  /// Facultatif pour conserver la compatibilité avec les étals mock.
  final String? proprietaireUid;

  final String nom;
  final String nomCommercant;
  final String telephone;
  final String marche;
  final Commune commune;
  final String emplacement;
  final List<CategorieProduit> categories;
  final String? photoUrl;
  final double noteMoyenne;
  final int nombreAvis;
  final bool misEnAvant;
  final bool ouvert;
  final bool enSolde;
  final int? remiseSolde;

  String? get libelleSolde => !enSolde
      ? null
      : (remiseSolde != null ? 'SOLDES −$remiseSolde %' : 'SOLDES');

  String get adresseComplete => '$marche · $emplacement';

  bool get aDesAvis => nombreAvis > 0;

  // =====================================================================
  // MODIFIER LES INFORMATIONS DE L'ÉTAL
  // =====================================================================

  Etal copyWith({
    String? nom,
    String? marche,
    Commune? commune,
    String? emplacement,
    String? photoUrl,
    double? noteMoyenne,
    int? nombreAvis,
    bool? misEnAvant,
    bool? ouvert,
    List<CategorieProduit>? categories,
  }) {
    return Etal(
      id: id,
      proprietaireUid: proprietaireUid,
      nom: nom ?? this.nom,
      nomCommercant: nomCommercant,
      telephone: telephone,
      marche: marche ?? this.marche,
      commune: commune ?? this.commune,
      emplacement: emplacement ?? this.emplacement,
      categories: categories ?? this.categories,
      photoUrl: photoUrl ?? this.photoUrl,
      noteMoyenne: noteMoyenne ?? this.noteMoyenne,
      nombreAvis: nombreAvis ?? this.nombreAvis,
      misEnAvant: misEnAvant ?? this.misEnAvant,
      ouvert: ouvert ?? this.ouvert,
      enSolde: enSolde,
      remiseSolde: remiseSolde,
    );
  }

  // =====================================================================
  // GÉRER LES SOLDES
  // =====================================================================

  Etal avecSolde({required bool enSolde, int? remise}) {
    return Etal(
      id: id,
      proprietaireUid: proprietaireUid,
      nom: nom,
      nomCommercant: nomCommercant,
      telephone: telephone,
      marche: marche,
      commune: commune,
      emplacement: emplacement,
      categories: categories,
      photoUrl: photoUrl,
      noteMoyenne: noteMoyenne,
      nombreAvis: nombreAvis,
      misEnAvant: misEnAvant,
      ouvert: ouvert,
      enSolde: enSolde,
      remiseSolde: enSolde ? remise : null,
    );
  }

  // =====================================================================
  // CONVERSION JSON → ÉTAL
  // =====================================================================

  factory Etal.fromJson(Map<String, dynamic> json) {
    return Etal(
      id: json['id'] as String,
      proprietaireUid: json['proprietaireUid'] as String?,
      nom: json['nom'] as String,
      nomCommercant: json['nomCommercant'] as String,
      telephone: json['telephone'] as String,
      marche: json['marche'] as String,
      commune: Commune.values.byName(json['commune'] as String),
      emplacement: json['emplacement'] as String,
      categories: (json['categories'] as List)
          .map((c) => CategorieProduit.values.byName(c as String))
          .toList(),
      photoUrl: json['photoUrl'] as String?,
      noteMoyenne: (json['noteMoyenne'] as num?)?.toDouble() ?? 0,
      nombreAvis: json['nombreAvis'] as int? ?? 0,
      misEnAvant: json['misEnAvant'] as bool? ?? false,
      ouvert: json['ouvert'] as bool? ?? true,
      enSolde: json['enSolde'] as bool? ?? false,
      remiseSolde: json['remiseSolde'] as int?,
    );
  }

  // =====================================================================
  // CONVERSION ÉTAL → JSON
  // =====================================================================

  Map<String, dynamic> toJson() => {
        'id': id,
        'proprietaireUid': proprietaireUid,
        'nom': nom,
        'nomCommercant': nomCommercant,
        'telephone': telephone,
        'marche': marche,
        'commune': commune.name,
        'emplacement': emplacement,
        'categories': categories.map((c) => c.name).toList(),
        'photoUrl': photoUrl,
        'noteMoyenne': noteMoyenne,
        'nombreAvis': nombreAvis,
        'misEnAvant': misEnAvant,
        'ouvert': ouvert,
        'enSolde': enSolde,
        'remiseSolde': remiseSolde,
      };
}
