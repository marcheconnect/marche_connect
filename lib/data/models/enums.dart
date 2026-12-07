// =====================================================================
//  enums.dart : les LISTES DE VALEURS FIXES de l'application
//
//  Un « enum » (énumération) est un type qui ne peut prendre QUE
//  certaines valeurs. Exemple : une commune est forcément Cocody, Abobo,
//  Adjamé ou Treichville. Impossible d'écrire « Cocodi » par erreur :
//  le code ne compilerait pas.
//
//  Chaque enum a un `libelle` = le texte affiché à l'écran, en français.
//  Pour le stockage (API, hors ligne), on utilise `.name` (ex. "cocody").
// =====================================================================

/// Les communes d'Abidjan. Les 4 premières sont celles du PILOTE (cahier des
/// charges, diapositive 4) : des étals et des livreurs y sont déjà présents.
/// Les autres sont déjà proposées dans les listes (filtres, inscription,
/// adresse de livraison) et se remplissent au fil des inscriptions.
/// Attention : on AJOUTE à la fin, on ne change pas l'ordre existant.
enum Commune {
  cocody('Cocody', pilote: true),
  abobo('Abobo', pilote: true),
  adjame('Adjamé', pilote: true),
  treichville('Treichville', pilote: true),
  anyama('Anyama'),
  attecoube('Attécoubé'),
  bingerville('Bingerville'),
  koumassi('Koumassi'),
  marcory('Marcory'),
  plateau('Plateau'),
  portBouet('Port-Bouët'),
  songon('Songon'),
  yopougon('Yopougon');

  const Commune(this.libelle, {this.pilote = false});

  /// Texte affiché à l'utilisateur.
  final String libelle;

  /// Commune du pilote (étals et livreurs de démonstration déjà présents).
  final bool pilote;
}

/// Les rôles d'un compte (module « Compte » : client, commerçant, livreur
/// + administrateur pour le back-office).
enum Role {
  client('Client'),
  commercant('Commerçant'),
  livreur('Livreur'),
  admin('Administrateur');

  const Role(this.libelle);
  final String libelle;
}

/// Catégories de produits, utilisées pour les filtres de recherche.
enum CategorieProduit {
  legumes('Légumes'),
  fruits('Fruits'),
  vivriers('Vivriers'), // igname, banane plantain, manioc, riz…
  poissonViande('Poisson et viande'),
  platsCuisines('Plats cuisinés'), // attiéké, garba, alloco…
  epicerie('Épicerie'),
  pagnes('Pagnes et tissus'),
  beaute('Beauté et cosmétiques'), // savon, beurre de karité…
  autres('Autres'),
  // --- Articles de marché NON alimentaires (ajoutés à la suite : l'ordre
  //     des anciennes valeurs ne change pas) ---
  vetements('Vêtements'),
  chaussures('Chaussures'),
  accessoires('Sacs et accessoires'),
  maison('Maison et cuisine'),
  electronique('Téléphones et électronique');

  const CategorieProduit(this.libelle);
  final String libelle;

  /// Le rayon du marché où l'on range cette catégorie.
  Rayon get rayon => Rayon.values.firstWhere((r) => r.categories.contains(this));
}

/// Les GRANDS RAYONS du marché, affichés en haut de l'accueil.
/// Chaque rayon regroupe plusieurs catégories de produits.
enum Rayon {
  alimentation('Alimentation', [
    CategorieProduit.legumes,
    CategorieProduit.fruits,
    CategorieProduit.vivriers,
    CategorieProduit.poissonViande,
    CategorieProduit.platsCuisines,
    CategorieProduit.epicerie,
  ]),
  mode('Mode', [
    CategorieProduit.vetements,
    CategorieProduit.pagnes,
    CategorieProduit.chaussures,
    CategorieProduit.accessoires,
  ]),
  beaute('Beauté', [CategorieProduit.beaute]),
  divers('Divers', [
    CategorieProduit.maison,
    CategorieProduit.electronique,
    CategorieProduit.autres,
  ]);

  const Rayon(this.libelle, this.categories);

  final String libelle;
  final List<CategorieProduit> categories;
}

/// Façon de vendre un produit (exigence MAR-02 : au poids, au lot ou à la pièce).
enum UniteVente {
  kg('kg', 'au kilo'),
  lot('lot', 'au lot'), // ex. tas de 5 tomates
  piece('pièce', 'à la pièce'),
  portion('portion', 'la portion'); // plats cuisinés

  const UniteVente(this.symbole, this.libelle);

  /// Forme courte, affichée après le prix : « 500 F / kg ».
  final String symbole;

  /// Forme longue : « Vendu au kilo ».
  final String libelle;
}

/// Retrait sur place ou livraison (module « Livraison »).
enum ModeLivraison {
  retrait('Retrait à l\'étal'),
  livraison('Livraison');

  const ModeLivraison(this.libelle);
  final String libelle;
}

/// Moyens de paiement (exigence ACH-02).
enum MoyenPaiement {
  wave('Wave'),
  orangeMoney('Orange Money'),
  mtnMomo('MTN MoMo'),
  moovMoney('Moov Money'),
  aLaLivraison('Paiement à la livraison');

  const MoyenPaiement(this.libelle);
  final String libelle;

  /// Vrai pour les 4 Mobile Money, faux pour le paiement à la livraison.
  bool get estMobileMoney => this != MoyenPaiement.aLaLivraison;
}

/// État du paiement d'une commande.
enum StatutPaiement {
  enAttente('En attente'),
  paye('Payé'),
  echoue('Échoué'),
  rembourse('Remboursé');

  const StatutPaiement(this.libelle);
  final String libelle;
}

/// Les étapes de vie d'une commande, dans l'ordre.
///
/// enAttente → confirmee → prete → enLivraison → livree
///                 ↘ (refus ou délai de 10 min dépassé) annulee
enum StatutCommande {
  enAttente('En attente de confirmation'), // MAR-01 : le commerçant a 10 min
  confirmee('Confirmée'),
  prete('Prête'), // « Prête · à remettre au livreur » (maquette Ticket QR)
  enLivraison('En livraison'),
  livree('Livrée'), // validée par le scan du ticket QR
  annulee('Annulée');

  const StatutCommande(this.libelle);
  final String libelle;

  /// Vrai quand la commande est terminée (plus aucune action possible).
  bool get estTerminee =>
      this == StatutCommande.livree || this == StatutCommande.annulee;
}
