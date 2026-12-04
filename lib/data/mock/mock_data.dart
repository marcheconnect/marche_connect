// =====================================================================
//  mock_data.dart : DONNÉES DE DÉMONSTRATION
//
//  En attendant le back-end, l'application lit ces données.
//  Elles reprennent les exemples du cahier des charges (Étal de Mariam,
//  Tomates 1 kg à 500 F, Pagnes wax, Savon karité, ticket N° 482 913…).
//
//  MockDatabase garde les données EN MÉMOIRE : les modifications
//  (produit épuisé, nouvelle commande…) durent jusqu'à la fermeture de
//  l'application, puis tout revient à l'état de départ.
//
//  Comptes de démo (code OTP de démo : 123456) :
//    CLIENTS      0701020304 Awa (Cocody) · 0711223344 Fatou (Cocody)
//                 0544556677 Serge (Cocody) · 0122334455 Aminata (Abobo)
//                 0577665544 Salimata (Treichville)
//    LIVREURS     0102030405 Ibrahim (Adjamé) · 0103040506 Yacouba (Cocody)
//                 0503040506 Mamadou (Abobo) · 0703040506 Arsène (Treichville)
//                 0104050607 Drissa (Adjamé) · 0504050607 Christelle (Cocody)
//    COMMERÇANTS  0505050505 Mariam (Étal de Mariam) · 0566112233 Moussa (Boucherie)
//                 0177889900 Fanta (Fruits) · 0799001122 Bintou (Épicerie)
//                 0544332211 Adjoua (Beauté) · 0711009988 Ladji (Maquis)
//                 0566778899 Ahou (Légumes)
//    ADMIN        0700000000
//
//  Contenu : 11 étals (4 communes pilotes), 67 produits, 6 commandes.
// =====================================================================

import '../models/models.dart';

class MockDatabase {
  /// Crée une base remplie. `maintenant` permet aux tests d'utiliser une
  /// date fixe ; dans l'application, c'est l'heure actuelle.
  MockDatabase({DateTime? maintenant}) {
    final now = maintenant ?? DateTime.now();
    utilisateurs = _utilisateurs();
    etals = _etals();
    produits = _produits(now);
    commandes = _commandes(now);
    litiges = _litiges(now);
  }

  // `late` = la variable sera remplie dans le constructeur, juste au-dessus.
  late final List<Utilisateur> utilisateurs;
  late final List<Etal> etals;
  // « final » protège la variable (on ne remplace pas la liste), mais le
  // CONTENU de la liste reste modifiable : on peut ajouter ou remplacer
  // un produit ou une commande.
  late final List<Produit> produits;
  late final List<Commande> commandes;
  late final List<Litige> litiges;

  /// Dernière position du livreur, par commande (suivi en direct).
  final Map<String, PositionLivreur> positions = {};

  // ===================================================================
  //  SIMULATION DU RÉSEAU
  //  Vrai = « coupure » : tous les appels échouent, comme sans connexion.
  //  Sert à tester le mode hors ligne (bouton 📶 en mode développement).
  // ===================================================================
  bool reseauCoupe = false;

  /// Attente réseau simulée, appelée au début de chaque méthode mock.
  Future<void> reseau(Duration latence) async {
    await Future<void>.delayed(latence);
    if (reseauCoupe) throw StateError('Pas de connexion (simulation)');
  }

  // ===================================================================
  //  LITIGES : un litige ouvert depuis 30 h (il reste 18 h, ACH-04)
  // ===================================================================
  static List<Litige> _litiges(DateTime now) => [
    Litige(
      id: 'l-1',
      commandeId: 'c-3',
      numeroCommande: '209377',
      nomEtal: 'Pagnes Akissi',
      nomClient: 'Awa Traoré',
      montantCommande: 9000,
      motif: MotifLitige.nonConforme,
      description: 'Le motif du pagne ne correspond pas à la photo.',
      creeLe: now.subtract(const Duration(hours: 30)),
    ),
  ];

  // ===================================================================
  //  UTILISATEURS
  // ===================================================================
  static List<Utilisateur> _utilisateurs() => [
    const Utilisateur(
      id: 'u-1',
      telephone: '0701020304',
      nom: 'Awa Traoré',
      role: Role.client,
      commune: Commune.cocody,
    ),
    const Utilisateur(
      id: 'u-2',
      telephone: '0505050505',
      nom: 'Mariam Koné',
      role: Role.commercant,
      commune: Commune.adjame,
      etalId: 'e-1',
    ),
    const Utilisateur(
      id: 'u-3',
      telephone: '0102030405',
      nom: 'Ibrahim Ouattara',
      role: Role.livreur,
      commune: Commune.adjame,
    ),
    const Utilisateur(
      id: 'u-4',
      telephone: '0700000000',
      nom: 'Administrateur',
      role: Role.admin,
    ),

    // ---------------- 4 autres CLIENTS ----------------
    // Fatou, Serge et Aminata ont déjà une commande (c-4, c-5, c-6).
    const Utilisateur(
      id: 'u-5',
      telephone: '0711223344',
      nom: 'Fatou Bamba',
      role: Role.client,
      commune: Commune.cocody,
    ),
    const Utilisateur(
      id: 'u-6',
      telephone: '0544556677',
      nom: 'Serge Kouamé',
      role: Role.client,
      commune: Commune.cocody,
    ),
    const Utilisateur(
      id: 'u-7',
      telephone: '0122334455',
      nom: 'Aminata Coulibaly',
      role: Role.client,
      commune: Commune.abobo,
    ),
    const Utilisateur(
      id: 'u-8',
      telephone: '0577665544',
      nom: 'Salimata Koné',
      role: Role.client,
      commune: Commune.treichville,
    ),

    // ---------------- 5 autres LIVREURS (un par commune, 2 à Cocody) ----------------
    const Utilisateur(
      id: 'u-9',
      telephone: '0103040506',
      nom: 'Yacouba Diarra',
      role: Role.livreur,
      commune: Commune.cocody,
    ),
    const Utilisateur(
      id: 'u-10',
      telephone: '0503040506',
      nom: 'Mamadou Sylla',
      role: Role.livreur,
      commune: Commune.abobo,
    ),
    const Utilisateur(
      id: 'u-11',
      telephone: '0703040506',
      nom: 'Arsène Kouadio',
      role: Role.livreur,
      commune: Commune.treichville,
    ),
    const Utilisateur(
      id: 'u-12',
      telephone: '0104050607',
      nom: 'Drissa Traoré',
      role: Role.livreur,
      commune: Commune.adjame,
    ),
    const Utilisateur(
      id: 'u-13',
      telephone: '0504050607',
      nom: 'Christelle Aka',
      role: Role.livreur,
      commune: Commune.cocody,
    ),

    // ---------------- 6 nouveaux COMMERÇANTS (étals e-6 à e-11) ----------------
    const Utilisateur(
      id: 'u-14',
      telephone: '0566112233',
      nom: 'Moussa Sanogo',
      role: Role.commercant,
      commune: Commune.abobo,
      etalId: 'e-6',
    ),
    const Utilisateur(
      id: 'u-15',
      telephone: '0177889900',
      nom: 'Fanta Cissé',
      role: Role.commercant,
      commune: Commune.treichville,
      etalId: 'e-7',
    ),
    const Utilisateur(
      id: 'u-16',
      telephone: '0799001122',
      nom: 'Bintou Touré',
      role: Role.commercant,
      commune: Commune.cocody,
      etalId: 'e-8',
    ),
    const Utilisateur(
      id: 'u-17',
      telephone: '0544332211',
      nom: "Adjoua N'Guessan",
      role: Role.commercant,
      commune: Commune.adjame,
      etalId: 'e-9',
    ),
    const Utilisateur(
      id: 'u-18',
      telephone: '0711009988',
      nom: 'Ladji Diallo',
      role: Role.commercant,
      commune: Commune.treichville,
      etalId: 'e-10',
    ),
    const Utilisateur(
      id: 'u-19',
      telephone: '0566778899',
      nom: 'Ahou Brou',
      role: Role.commercant,
      commune: Commune.abobo,
      etalId: 'e-11',
    ),

    // ---------------- 2 commerçants d'articles NON alimentaires ----------------
    const Utilisateur(
      id: 'u-20',
      telephone: '0555667788',
      nom: 'Aïcha Koulibaly',
      role: Role.commercant,
      commune: Commune.cocody,
      etalId: 'e-12',
    ),
    const Utilisateur(
      id: 'u-21',
      telephone: '0788990011',
      nom: 'Ibrahim Ouattara',
      role: Role.commercant,
      commune: Commune.adjame,
      etalId: 'e-13',
    ),
  ];

  // ===================================================================
  //  ÉTALS : au moins un par commune pilote
  // ===================================================================
  static List<Etal> _etals() => [
    const Etal(
      id: 'e-1',
      photoUrl: 'assets/images/etals/etal_mariam.jpg',
      nom: 'Étal de Mariam',
      nomCommercant: 'Mariam Koné',
      telephone: '0505050505',
      marche: "Grand marché d'Adjamé",
      commune: Commune.adjame,
      emplacement: 'Allée C, étal n° 14',
      categories: [CategorieProduit.legumes, CategorieProduit.epicerie],
      noteMoyenne: 4.6,
      nombreAvis: 23,
    ),
    const Etal(
      id: 'e-2',
      photoUrl: 'assets/images/etals/tantie_awa.jpg',
      nom: 'Chez Tantie Awa',
      nomCommercant: 'Awa Diabaté',
      telephone: '0707070707',
      marche: 'Marché de Cocody',
      commune: Commune.cocody,
      emplacement: 'Espace restauration, n° 3',
      categories: [CategorieProduit.platsCuisines],
      noteMoyenne: 4.8,
      nombreAvis: 41,
      misEnAvant: true, // mise en avant payante : apparaît en premier
    ),
    const Etal(
      id: 'e-3',
      photoUrl: 'assets/images/etals/pagnes_akissi.jpg',
      nom: 'Pagnes Akissi',
      nomCommercant: 'Akissi Yao',
      telephone: '0101010101',
      marche: 'Marché de Treichville',
      commune: Commune.treichville,
      emplacement: '1er étage, boutique 22',
      categories: [CategorieProduit.pagnes, CategorieProduit.beaute],
      noteMoyenne: 4.3,
      nombreAvis: 12,
      enSolde: true, // démonstration : boutique en solde
      remiseSolde: 20,
    ),
    const Etal(
      id: 'e-4',
      photoUrl: 'assets/images/etals/vivriers_koffi.jpg',
      nom: 'Vivriers Koffi',
      nomCommercant: 'Koffi Kouassi',
      telephone: '0565656565',
      marche: "Grand marché d'Abobo",
      commune: Commune.abobo,
      emplacement: 'Entrée nord, étal n° 7',
      categories: [CategorieProduit.vivriers, CategorieProduit.fruits],
      // Pas encore d'avis : affiché « Nouveau ».
    ),
    const Etal(
      id: 'e-5',
      photoUrl: 'assets/images/etals/poissonnerie_yao.jpg',
      nom: 'Poissonnerie Yao',
      nomCommercant: 'Yao Brou',
      telephone: '0787878787',
      marche: "Grand marché d'Adjamé",
      commune: Commune.adjame,
      emplacement: 'Halle aux poissons, n° 5',
      categories: [CategorieProduit.poissonViande],
      noteMoyenne: 4.1,
      nombreAvis: 8,
      ouvert: false, // fermé aujourd'hui
    ),

    // ---------------- 6 NOUVEAUX ÉTALS ----------------
    const Etal(
      id: 'e-6',
      photoUrl: 'assets/images/etals/boucherie_moussa.jpg',
      nom: 'Boucherie Moussa',
      nomCommercant: 'Moussa Sanogo',
      telephone: '0566112233',
      marche: "Grand marché d'Abobo",
      commune: Commune.abobo,
      emplacement: 'Halle aux viandes, n° 2',
      categories: [CategorieProduit.poissonViande],
      noteMoyenne: 4.4,
      nombreAvis: 17,
    ),
    const Etal(
      id: 'e-7',
      photoUrl: 'assets/images/etals/fruits_fanta.jpg',
      nom: 'Les Fruits de Fanta',
      nomCommercant: 'Fanta Cissé',
      telephone: '0177889900',
      marche: 'Marché de Treichville',
      commune: Commune.treichville,
      emplacement: 'Rez-de-chaussée, allée B, n° 9',
      categories: [CategorieProduit.fruits],
      noteMoyenne: 4.7,
      nombreAvis: 29,
    ),
    const Etal(
      id: 'e-8',
      photoUrl: 'assets/images/etals/epicerie_bintou.jpg',
      nom: 'Épicerie Bintou',
      nomCommercant: 'Bintou Touré',
      telephone: '0799001122',
      marche: 'Marché de Cocody',
      commune: Commune.cocody,
      emplacement: 'Allée centrale, boutique 5',
      categories: [CategorieProduit.epicerie, CategorieProduit.vivriers],
      noteMoyenne: 4.2,
      nombreAvis: 11,
    ),
    const Etal(
      id: 'e-9',
      photoUrl: 'assets/images/etals/cosmetiques_adjoua.jpg',
      nom: 'Beauté Naturelle Adjoua',
      nomCommercant: "Adjoua N'Guessan",
      telephone: '0544332211',
      marche: "Grand marché d'Adjamé",
      commune: Commune.adjame,
      emplacement: 'Allée F, étal n° 31',
      categories: [CategorieProduit.beaute],
      noteMoyenne: 4.5,
      nombreAvis: 14,
    ),
    const Etal(
      id: 'e-10',
      photoUrl: 'assets/images/etals/maquis_ladji.jpg',
      nom: 'Maquis Chez Ladji',
      nomCommercant: 'Ladji Diallo',
      telephone: '0711009988',
      marche: 'Marché de Treichville',
      commune: Commune.treichville,
      emplacement: 'Espace restauration, n° 7',
      categories: [CategorieProduit.platsCuisines],
      noteMoyenne: 4.6,
      nombreAvis: 35,
    ),
    const Etal(
      id: 'e-11',
      photoUrl: 'assets/images/etals/legumes_ahou.jpg',
      nom: 'Légumes de Mama Ahou',
      nomCommercant: 'Ahou Brou',
      telephone: '0566778899',
      marche: "Grand marché d'Abobo",
      commune: Commune.abobo,
      emplacement: 'Allée des légumes, n° 12',
      categories: [CategorieProduit.legumes],
      // Nouvelle commerçante : pas encore d'avis (« Nouveau »).
    ),
    // Un marché, ce n'est pas que de l'alimentaire : mode et maison.
    const Etal(
      id: 'e-12',
      nom: 'Mode Aïcha',
      nomCommercant: 'Aïcha Koulibaly',
      telephone: '0555667788',
      marche: 'Marché de Cocody',
      commune: Commune.cocody,
      emplacement: 'Rangée des vêtements, n° 7',
      categories: [
        CategorieProduit.vetements,
        CategorieProduit.chaussures,
        CategorieProduit.accessoires,
      ],
      noteMoyenne: 4.4,
      nombreAvis: 9,
      enSolde: true, // démonstration : boutique en solde
      remiseSolde: 30,
    ),
    const Etal(
      id: 'e-13',
      nom: 'Divers Ibrahim',
      nomCommercant: 'Ibrahim Ouattara',
      telephone: '0788990011',
      marche: "Grand marché d'Adjamé",
      commune: Commune.adjame,
      emplacement: 'Allée D, boutique 5',
      categories: [CategorieProduit.maison, CategorieProduit.electronique],
      noteMoyenne: 4.1,
      nombreAvis: 6,
    ),
  ];

  // ===================================================================
  //  PRODUITS
  //  `il(h)` = « il y a h heures » : pour afficher des dates de prix
  //  réalistes (« mis à jour il y a 2 h »).
  // ===================================================================
  static List<Produit> _produits(DateTime now) {
    DateTime il(int heures) => now.subtract(Duration(hours: heures));

    /// Raccourci pour écrire un produit sur une ligne.
    /// `photo` = nom du fichier (sans « .jpg ») dans assets/images/produits/.
    /// Tant que l'image n'existe pas, l'icône de la catégorie s'affiche.
    Produit p(
      String id,
      String etalId,
      String nom,
      int prix,
      UniteVente unite,
      CategorieProduit categorie,
      int ilYaHeures,
      String photo, {
      String? description,
      bool disponible = true,
      int? prixAvant,
    }) => Produit(
      id: id,
      etalId: etalId,
      nom: nom,
      prix: prix,
      unite: unite,
      categorie: categorie,
      prixMisAJourLe: il(ilYaHeures),
      photoUrl: 'assets/images/produits/$photo.jpg',
      description: description,
      disponible: disponible,
      prixAvant: prixAvant,
    );

    return [
      // ---- e-1 : Étal de Mariam (maquette « Vitrine de l'étal ») ----
      Produit(
        id: 'p-101',
        photoUrl: 'assets/images/produits/tomates.jpg',
        etalId: 'e-1',
        nom: 'Tomates',
        prix: 500,
        unite: UniteVente.kg,
        categorie: CategorieProduit.legumes,
        prixMisAJourLe: il(2),
        description: 'Tomates fraîches de Bouaflé',
      ),
      Produit(
        id: 'p-102',
        photoUrl: 'assets/images/produits/piment.jpg',
        etalId: 'e-1',
        nom: 'Piment frais',
        prix: 300,
        unite: UniteVente.lot,
        categorie: CategorieProduit.legumes,
        prixMisAJourLe: il(5),
        disponible: false,
      ), // « Épuisé » sur la maquette
      Produit(
        id: 'p-103',
        photoUrl: 'assets/images/produits/oignons.jpg',
        etalId: 'e-1',
        nom: 'Oignons',
        prix: 700,
        unite: UniteVente.kg,
        categorie: CategorieProduit.legumes,
        prixMisAJourLe: il(26),
      ),
      Produit(
        id: 'p-104',
        photoUrl: 'assets/images/produits/gombo.jpg',
        etalId: 'e-1',
        nom: 'Gombo',
        prix: 200,
        unite: UniteVente.lot,
        categorie: CategorieProduit.legumes,
        prixMisAJourLe: il(3),
        description: 'Tas de 10 gombos',
      ),
      Produit(
        id: 'p-105',
        photoUrl: 'assets/images/produits/huile_rouge.jpg',
        etalId: 'e-1',
        nom: 'Huile rouge 1 L',
        prix: 1200,
        unite: UniteVente.piece,
        categorie: CategorieProduit.epicerie,
        prixMisAJourLe: il(48),
      ),

      // ---- e-2 : Chez Tantie Awa (plats cuisinés, vendus à la portion) ----
      Produit(
        id: 'p-201',
        photoUrl: 'assets/images/produits/attieke_poisson.jpg',
        etalId: 'e-2',
        nom: 'Attiéké poisson',
        prix: 1500,
        unite: UniteVente.portion,
        categorie: CategorieProduit.platsCuisines,
        prixMisAJourLe: il(1),
      ),
      Produit(
        id: 'p-202',
        photoUrl: 'assets/images/produits/garba.jpg',
        etalId: 'e-2',
        nom: 'Garba',
        prix: 1000,
        unite: UniteVente.portion,
        categorie: CategorieProduit.platsCuisines,
        prixMisAJourLe: il(1),
      ),
      Produit(
        id: 'p-203',
        photoUrl: 'assets/images/produits/alloco.jpg',
        etalId: 'e-2',
        nom: 'Alloco',
        prix: 500,
        unite: UniteVente.portion,
        categorie: CategorieProduit.platsCuisines,
        prixMisAJourLe: il(4),
      ),

      // ---- e-3 : Pagnes Akissi (maquette « Espace commerçant ») ----
      Produit(
        id: 'p-301',
        photoUrl: 'assets/images/produits/pagnes_wax.jpg',
        etalId: 'e-3',
        nom: 'Pagnes wax',
        prix: 8000,
        unite: UniteVente.piece,
        categorie: CategorieProduit.pagnes,
        prixMisAJourLe: il(72),
        description: '6 yards, motifs variés',
      ),
      Produit(
        id: 'p-302',
        photoUrl: 'assets/images/produits/savon_karite.jpg',
        etalId: 'e-3',
        nom: 'Savon karité',
        prix: 500,
        unite: UniteVente.piece,
        categorie: CategorieProduit.beaute,
        prixMisAJourLe: il(30),
        disponible: false,
      ),
      Produit(
        id: 'p-303',
        photoUrl: 'assets/images/produits/beurre_cacao.jpg',
        etalId: 'e-3',
        nom: 'Beurre de cacao',
        prix: 1500,
        unite: UniteVente.piece,
        categorie: CategorieProduit.beaute,
        prixMisAJourLe: il(30),
      ),

      // ---- e-4 : Vivriers Koffi ----
      Produit(
        id: 'p-401',
        photoUrl: 'assets/images/produits/igname.jpg',
        etalId: 'e-4',
        nom: 'Igname',
        prix: 600,
        unite: UniteVente.kg,
        categorie: CategorieProduit.vivriers,
        prixMisAJourLe: il(6),
      ),
      Produit(
        id: 'p-402',
        photoUrl: 'assets/images/produits/banane_plantain.jpg',
        etalId: 'e-4',
        nom: 'Banane plantain',
        prix: 1000,
        unite: UniteVente.lot,
        categorie: CategorieProduit.vivriers,
        prixMisAJourLe: il(6),
        description: 'Régime de 6 bananes',
      ),
      Produit(
        id: 'p-403',
        photoUrl: 'assets/images/produits/mangues.jpg',
        etalId: 'e-4',
        nom: 'Mangues',
        prix: 250,
        unite: UniteVente.piece,
        categorie: CategorieProduit.fruits,
        prixMisAJourLe: il(10),
      ),

      // ---- e-5 : Poissonnerie Yao ----
      Produit(
        id: 'p-501',
        photoUrl: 'assets/images/produits/carpe.jpg',
        etalId: 'e-5',
        nom: 'Carpe fraîche',
        prix: 2500,
        unite: UniteVente.kg,
        categorie: CategorieProduit.poissonViande,
        prixMisAJourLe: il(20),
      ),

      // ===============================================================
      //  PRODUITS SUPPLÉMENTAIRES (écrits avec le raccourci p(...), plus bas)
      //  p(id, étal, nom, prix, unité, catégorie, il y a h heures, photo)
      // ===============================================================

      // ---- e-1 : Étal de Mariam (légumes, épicerie) ----
      p(
        'p-106',
        'e-1',
        'Aubergines',
        400,
        UniteVente.kg,
        CategorieProduit.legumes,
        4,
        'aubergines',
      ),
      p(
        'p-107',
        'e-1',
        'Carottes',
        600,
        UniteVente.kg,
        CategorieProduit.legumes,
        4,
        'carottes',
      ),
      p(
        'p-108',
        'e-1',
        'Chou',
        500,
        UniteVente.piece,
        CategorieProduit.legumes,
        8,
        'chou',
      ),
      p(
        'p-109',
        'e-1',
        'Riz parfumé 5 kg',
        4500,
        UniteVente.piece,
        CategorieProduit.epicerie,
        30,
        'riz_parfume',
      ),
      p(
        'p-110',
        'e-1',
        'Sel fin 1 kg',
        300,
        UniteVente.piece,
        CategorieProduit.epicerie,
        50,
        'sel',
      ),

      // ---- e-2 : Chez Tantie Awa (plats cuisinés) ----
      p(
        'p-204',
        'e-2',
        'Placali sauce graine',
        1500,
        UniteVente.portion,
        CategorieProduit.platsCuisines,
        2,
        'placali_sauce_graine',
      ),
      p(
        'p-205',
        'e-2',
        'Foutou banane sauce claire',
        2000,
        UniteVente.portion,
        CategorieProduit.platsCuisines,
        2,
        'foutou_sauce_claire',
      ),
      p(
        'p-206',
        'e-2',
        'Poulet braisé',
        3500,
        UniteVente.portion,
        CategorieProduit.platsCuisines,
        1,
        'poulet_braise',
        description: 'Demi-poulet, attiéké ou alloco au choix',
      ),
      p(
        'p-207',
        'e-2',
        'Jus de bissap 50 cl',
        500,
        UniteVente.piece,
        CategorieProduit.platsCuisines,
        3,
        'jus_bissap',
      ),
      p(
        'p-208',
        'e-2',
        'Jus de gingembre 50 cl',
        500,
        UniteVente.piece,
        CategorieProduit.platsCuisines,
        3,
        'jus_gingembre',
        disponible: false,
      ),

      // ---- e-3 : Pagnes Akissi (pagnes, beauté) ----
      p(
        'p-304',
        'e-3',
        'Pagne kita',
        25000,
        UniteVente.piece,
        CategorieProduit.pagnes,
        96,
        'pagne_kita',
        description: 'Tissé à la main, 2 pièces',
      ),
      p(
        'p-305',
        'e-3',
        'Bazin brodé',
        15000,
        UniteVente.piece,
        CategorieProduit.pagnes,
        72,
        'bazin_brode',
      ),
      p(
        'p-306',
        'e-3',
        'Huile de coco 25 cl',
        2000,
        UniteVente.piece,
        CategorieProduit.beaute,
        30,
        'huile_coco',
        prixAvant: 2500, // promotion : ancien prix barré
      ),

      // ---- e-4 : Vivriers Koffi (vivriers, fruits) ----
      p(
        'p-404',
        'e-4',
        'Manioc',
        400,
        UniteVente.kg,
        CategorieProduit.vivriers,
        6,
        'manioc',
      ),
      p(
        'p-405',
        'e-4',
        'Patate douce',
        500,
        UniteVente.kg,
        CategorieProduit.vivriers,
        6,
        'patate_douce',
      ),
      p(
        'p-406',
        'e-4',
        'Avocats',
        500,
        UniteVente.lot,
        CategorieProduit.fruits,
        10,
        'avocats',
        description: 'Tas de 3 avocats',
      ),
      p(
        'p-407',
        'e-4',
        'Papaye',
        800,
        UniteVente.piece,
        CategorieProduit.fruits,
        10,
        'papaye',
      ),

      // ---- e-5 : Poissonnerie Yao (fermée aujourd'hui) ----
      p(
        'p-502',
        'e-5',
        'Capitaine',
        4000,
        UniteVente.kg,
        CategorieProduit.poissonViande,
        20,
        'capitaine',
      ),
      p(
        'p-503',
        'e-5',
        'Poisson fumé',
        1500,
        UniteVente.lot,
        CategorieProduit.poissonViande,
        20,
        'poisson_fume',
        description: 'Tas de 3 poissons fumés',
      ),
      p(
        'p-504',
        'e-5',
        'Crevettes',
        6000,
        UniteVente.kg,
        CategorieProduit.poissonViande,
        20,
        'crevettes',
      ),

      // ---- e-6 : Boucherie Moussa ----
      p(
        'p-601',
        'e-6',
        'Viande de bœuf',
        3500,
        UniteVente.kg,
        CategorieProduit.poissonViande,
        3,
        'viande_boeuf',
      ),
      p(
        'p-602',
        'e-6',
        'Viande de mouton',
        4500,
        UniteVente.kg,
        CategorieProduit.poissonViande,
        3,
        'viande_mouton',
      ),
      p(
        'p-603',
        'e-6',
        'Poulet bicyclette',
        4000,
        UniteVente.piece,
        CategorieProduit.poissonViande,
        5,
        'poulet_bicyclette',
        description: 'Poulet local, vidé sur demande',
      ),
      p(
        'p-604',
        'e-6',
        'Foie de bœuf',
        4000,
        UniteVente.kg,
        CategorieProduit.poissonViande,
        5,
        'foie_boeuf',
      ),
      p(
        'p-605',
        'e-6',
        'Abats',
        2500,
        UniteVente.kg,
        CategorieProduit.poissonViande,
        5,
        'abats',
        disponible: false,
      ),

      // ---- e-7 : Les Fruits de Fanta ----
      p(
        'p-701',
        'e-7',
        'Ananas pain de sucre',
        1000,
        UniteVente.piece,
        CategorieProduit.fruits,
        2,
        'ananas',
      ),
      p(
        'p-702',
        'e-7',
        'Oranges',
        500,
        UniteVente.lot,
        CategorieProduit.fruits,
        2,
        'oranges',
        description: 'Tas de 5 oranges',
      ),
      p(
        'p-703',
        'e-7',
        'Bananes douces',
        500,
        UniteVente.lot,
        CategorieProduit.fruits,
        4,
        'bananes_douces',
        description: 'Main de 8 bananes',
      ),
      p(
        'p-704',
        'e-7',
        'Pastèque',
        2000,
        UniteVente.piece,
        CategorieProduit.fruits,
        6,
        'pasteque',
      ),
      p(
        'p-705',
        'e-7',
        'Citrons verts',
        300,
        UniteVente.lot,
        CategorieProduit.fruits,
        6,
        'citrons',
        description: 'Tas de 10 citrons',
      ),
      p(
        'p-706',
        'e-7',
        'Corossol',
        1500,
        UniteVente.piece,
        CategorieProduit.fruits,
        12,
        'corossol',
      ),

      // ---- e-8 : Épicerie Bintou ----
      p(
        'p-801',
        'e-8',
        'Riz local',
        550,
        UniteVente.kg,
        CategorieProduit.vivriers,
        24,
        'riz_local',
      ),
      p(
        'p-802',
        'e-8',
        'Haricots rouges',
        900,
        UniteVente.kg,
        CategorieProduit.epicerie,
        24,
        'haricots',
      ),
      p(
        'p-803',
        'e-8',
        "Huile d'arachide 1 L",
        1300,
        UniteVente.piece,
        CategorieProduit.epicerie,
        48,
        'huile_arachide',
      ),
      p(
        'p-804',
        'e-8',
        'Farine de maïs',
        600,
        UniteVente.kg,
        CategorieProduit.epicerie,
        48,
        'farine_mais',
      ),
      p(
        'p-805',
        'e-8',
        'Sucre en poudre 1 kg',
        800,
        UniteVente.piece,
        CategorieProduit.epicerie,
        48,
        'sucre',
      ),
      p(
        'p-806',
        'e-8',
        'Lait en poudre 400 g',
        2500,
        UniteVente.piece,
        CategorieProduit.epicerie,
        72,
        'lait_poudre',
        disponible: false,
      ),

      // ---- e-9 : Beauté Naturelle Adjoua ----
      p(
        'p-901',
        'e-9',
        'Beurre de karité 250 g',
        1500,
        UniteVente.piece,
        CategorieProduit.beaute,
        20,
        'beurre_karite',
      ),
      p(
        'p-902',
        'e-9',
        'Savon noir',
        700,
        UniteVente.piece,
        CategorieProduit.beaute,
        20,
        'savon_noir',
      ),
      p(
        'p-903',
        'e-9',
        'Huile de palmiste 25 cl',
        1500,
        UniteVente.piece,
        CategorieProduit.beaute,
        30,
        'huile_palmiste',
      ),
      p(
        'p-904',
        'e-9',
        'Henné en poudre',
        500,
        UniteVente.piece,
        CategorieProduit.beaute,
        30,
        'henne',
      ),
      p(
        'p-905',
        'e-9',
        'Argile blanche (kaolin)',
        1000,
        UniteVente.piece,
        CategorieProduit.beaute,
        40,
        'kaolin',
      ),

      // ---- e-10 : Maquis Chez Ladji ----
      p(
        'p-1001',
        'e-10',
        'Kédjénou de poulet',
        3000,
        UniteVente.portion,
        CategorieProduit.platsCuisines,
        1,
        'kedjenou',
        description: 'Avec attiéké',
      ),
      p(
        'p-1002',
        'e-10',
        'Riz sauce arachide',
        1500,
        UniteVente.portion,
        CategorieProduit.platsCuisines,
        1,
        'riz_sauce_arachide',
      ),
      p(
        'p-1003',
        'e-10',
        'Poisson braisé attiéké',
        2500,
        UniteVente.portion,
        CategorieProduit.platsCuisines,
        1,
        'poisson_braise',
      ),
      p(
        'p-1004',
        'e-10',
        'Foutou sauce aubergine',
        2000,
        UniteVente.portion,
        CategorieProduit.platsCuisines,
        2,
        'foutou_sauce_aubergine',
      ),
      p(
        'p-1005',
        'e-10',
        'Dêguê',
        500,
        UniteVente.portion,
        CategorieProduit.platsCuisines,
        3,
        'degue',
        description: 'Mil au lait caillé, bien frais',
      ),

      // ---- e-11 : Légumes de Mama Ahou ----
      p(
        'p-1101',
        'e-11',
        'Feuilles de manioc',
        200,
        UniteVente.lot,
        CategorieProduit.legumes,
        3,
        'feuilles_manioc',
      ),
      p(
        'p-1102',
        'e-11',
        'Aubergines locales',
        300,
        UniteVente.lot,
        CategorieProduit.legumes,
        3,
        'aubergines_locales',
        description: 'Petites aubergines amères, tas de 10',
      ),
      p(
        'p-1103',
        'e-11',
        'Tomates',
        450,
        UniteVente.kg,
        CategorieProduit.legumes,
        5,
        'tomates_ahou',
      ),
      p(
        'p-1104',
        'e-11',
        'Piment frais',
        200,
        UniteVente.lot,
        CategorieProduit.legumes,
        5,
        'piment_ahou',
      ),
      p(
        'p-1105',
        'e-11',
        'Laitue',
        300,
        UniteVente.piece,
        CategorieProduit.legumes,
        8,
        'laitue',
      ),

      // ---- e-12 : Mode Aïcha (vêtements, chaussures, accessoires) ----
      p(
        'p-1201',
        'e-12',
        'Robe en pagne',
        12000,
        UniteVente.piece,
        CategorieProduit.vetements,
        10,
        'robe_pagne',
      ),
      p(
        'p-1202',
        'e-12',
        'Chemise homme',
        6000,
        UniteVente.piece,
        CategorieProduit.vetements,
        10,
        'chemise_homme',
      ),
      p(
        'p-1203',
        'e-12',
        'Sandales en cuir',
        8000,
        UniteVente.piece,
        CategorieProduit.chaussures,
        12,
        'sandales_cuir',
        prixAvant: 10000, // promotion : ancien prix barré
      ),
      p(
        'p-1204',
        'e-12',
        'Sac à main',
        7500,
        UniteVente.piece,
        CategorieProduit.accessoires,
        12,
        'sac_main',
      ),

      // ---- e-13 : Divers Ibrahim (maison, électronique) ----
      p(
        'p-1301',
        'e-13',
        'Casserole inox',
        5500,
        UniteVente.piece,
        CategorieProduit.maison,
        20,
        'casserole_inox',
      ),
      p(
        'p-1302',
        'e-13',
        'Ventilateur',
        18000,
        UniteVente.piece,
        CategorieProduit.maison,
        20,
        'ventilateur',
        prixAvant: 22000, // promotion : ancien prix barré
      ),
      p(
        'p-1303',
        'e-13',
        'Chargeur téléphone',
        3000,
        UniteVente.piece,
        CategorieProduit.electronique,
        20,
        'chargeur_telephone',
      ),
    ];
  }

  // ===================================================================
  //  COMMANDES
  // ===================================================================
  static List<Commande> _commandes(DateTime now) {
    DateTime ilYa(int minutes) => now.subtract(Duration(minutes: minutes));

    return [
      // La commande de la maquette « Ticket QR » : N° 482 913, prête.
      Commande(
        id: 'c-1',
        numero: '482913',
        etalId: 'e-1',
        nomEtal: 'Étal de Mariam',
        clientId: 'u-1',
        nomClient: 'Awa Traoré',
        telephoneClient: '0701020304',
        lignes: const [
          LigneCommande(
            produitId: 'p-101',
            nomProduit: 'Tomates',
            prixUnitaire: 500,
            unite: UniteVente.kg,
            quantite: 2,
          ),
        ],
        modeLivraison: ModeLivraison.livraison,
        fraisLivraison: 500,
        adresseLivraison: 'Cocody Angré, près de la pharmacie du 8e tranche',
        communeLivraison: Commune.cocody,
        moyenPaiement: MoyenPaiement.wave,
        statut: StatutCommande.prete,
        statutPaiement: StatutPaiement.paye,
        creeLe: ilYa(45),
        confirmeeLe: ilYa(42),
        livreurId: 'u-3',
      ),
      // Commande en MODE ASSISTÉ, saisie par Mariam pour une cliente
      // sans smartphone, en attente de confirmation (il reste 7 min).
      Commande(
        id: 'c-2',
        numero: '731054',
        etalId: 'e-1',
        nomEtal: 'Étal de Mariam',
        nomClient: 'Maman Adjoua',
        telephoneClient: '0708091011',
        lignes: const [
          LigneCommande(
            produitId: 'p-103',
            nomProduit: 'Oignons',
            prixUnitaire: 700,
            unite: UniteVente.kg,
            quantite: 1.5,
          ),
          LigneCommande(
            produitId: 'p-104',
            nomProduit: 'Gombo',
            prixUnitaire: 200,
            unite: UniteVente.lot,
            quantite: 2,
          ),
        ],
        modeLivraison: ModeLivraison.retrait,
        heureRetrait: now.add(const Duration(hours: 1)),
        moyenPaiement: MoyenPaiement.aLaLivraison,
        creeLe: ilYa(3),
        saisieAssistee: true,
      ),
      // Une commande ancienne, déjà livrée (historique d'Awa).
      Commande(
        id: 'c-3',
        numero: '209377',
        etalId: 'e-3',
        nomEtal: 'Pagnes Akissi',
        clientId: 'u-1',
        nomClient: 'Awa Traoré',
        telephoneClient: '0701020304',
        lignes: const [
          LigneCommande(
            produitId: 'p-301',
            nomProduit: 'Pagnes wax',
            prixUnitaire: 8000,
            unite: UniteVente.piece,
            quantite: 1,
          ),
        ],
        modeLivraison: ModeLivraison.livraison,
        fraisLivraison: 1000,
        adresseLivraison: 'Cocody Riviera 2',
        communeLivraison: Commune.cocody,
        moyenPaiement: MoyenPaiement.orangeMoney,
        statut: StatutCommande.livree,
        statutPaiement: StatutPaiement.paye,
        creeLe: now.subtract(const Duration(days: 3)),
        confirmeeLe: now.subtract(const Duration(days: 3)),
        livreurId: 'u-3',
      ),

      // ---- Commandes DISPONIBLES (prêtes, sans livreur) ----
      // Deux à livrer à Cocody, comme la course d'Ibrahim (c-1) :
      // il peut les prendre sur le même trajet.
      Commande(
        id: 'c-4',
        numero: '615208',
        etalId: 'e-2',
        nomEtal: 'Chez Tantie Awa',
        clientId: 'u-5',
        nomClient: 'Fatou Bamba',
        telephoneClient: '0711223344',
        lignes: const [
          LigneCommande(
            produitId: 'p-201',
            nomProduit: 'Attiéké poisson',
            prixUnitaire: 1500,
            unite: UniteVente.portion,
            quantite: 2,
          ),
        ],
        modeLivraison: ModeLivraison.livraison,
        fraisLivraison: 500,
        adresseLivraison: 'Riviera 3, résidence Les Palmiers',
        communeLivraison: Commune.cocody,
        moyenPaiement: MoyenPaiement.wave,
        statut: StatutCommande.prete,
        statutPaiement: StatutPaiement.paye,
        creeLe: ilYa(30),
        confirmeeLe: ilYa(28),
      ),
      Commande(
        id: 'c-5',
        numero: '904731',
        etalId: 'e-1',
        nomEtal: 'Étal de Mariam',
        clientId: 'u-6',
        nomClient: 'Serge Kouamé',
        telephoneClient: '0544556677',
        lignes: const [
          LigneCommande(
            produitId: 'p-101',
            nomProduit: 'Tomates',
            prixUnitaire: 500,
            unite: UniteVente.kg,
            quantite: 3,
          ),
        ],
        modeLivraison: ModeLivraison.livraison,
        fraisLivraison: 1000,
        adresseLivraison: '2 Plateaux Vallons, rue des Jardins',
        communeLivraison: Commune.cocody,
        moyenPaiement: MoyenPaiement.aLaLivraison,
        statut: StatutCommande.prete,
        creeLe: ilYa(20),
        confirmeeLe: ilYa(18),
      ),
      // Une à livrer à Abobo : un livreur de Cocody ne la voit pas.
      Commande(
        id: 'c-6',
        numero: '337460',
        etalId: 'e-4',
        nomEtal: 'Vivriers Koffi',
        clientId: 'u-7',
        nomClient: 'Aminata Coulibaly',
        telephoneClient: '0122334455',
        lignes: const [
          LigneCommande(
            produitId: 'p-401',
            nomProduit: 'Igname',
            prixUnitaire: 600,
            unite: UniteVente.kg,
            quantite: 5,
          ),
        ],
        modeLivraison: ModeLivraison.livraison,
        fraisLivraison: 500,
        adresseLivraison: 'Abobo Gare, derrière la mairie',
        communeLivraison: Commune.abobo,
        moyenPaiement: MoyenPaiement.mtnMomo,
        statut: StatutCommande.prete,
        statutPaiement: StatutPaiement.paye,
        creeLe: ilYa(15),
        confirmeeLe: ilYa(12),
      ),
    ];
  }
}
