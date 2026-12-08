
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/firebase_pret.dart';
import '../models/models.dart';
import 'etal_repository.dart';

class FirebaseEtalRepository implements EtalRepository {
  FirebaseEtalRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestoreDonne = firestore,
        _authDonne = auth;

  // Rien n'est touché à la construction : Firebase peut encore être en
  // train de démarrer (l'écran de lancement est déjà affiché).
  final FirebaseFirestore? _firestoreDonne;
  final FirebaseAuth? _authDonne;

  FirebaseFirestore get _firestore =>
      _firestoreDonne ?? FirebaseFirestore.instance;
  FirebaseAuth get _auth => _authDonne ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _etals =>
      _firestore.collection('etals');

  String get _uid {
    final uid = _auth.currentUser?.uid;

    if (uid == null) {
      throw StateError('Vous devez être connecté.');
    }

    return uid;
  }

  Etal _convertir(DocumentSnapshot<Map<String, dynamic>> doc) {
    return Etal.fromJson({
      ...doc.data()!,
      'id': doc.id,
    });
  }

  // ============================================================
  // CRÉATION D'UN ÉTAL ET ASSOCIATION AU PROFIL DU COMMERÇANT
  // ============================================================

  @override
  Future<Etal> creerEtal(Etal etal) async {
    final uid = _uid;

    final profilReference =
        _firestore.collection('utilisateurs').doc(uid);

    // Vérifier le profil et l'existence d'un étal.
    final profilSnapshot = await profilReference.get();

    if (!profilSnapshot.exists) {
      throw StateError('Profil commerçant introuvable.');
    }

    final profil = profilSnapshot.data();

    if (profil == null || profil['role'] != Role.commercant.name) {
      throw StateError('Seuls les commerçants peuvent créer un étal.');
    }

    if (profil['etalId'] != null &&
        (profil['etalId'] as String).isNotEmpty) {
      throw StateError('Votre compte possède déjà un étal.');
    }

    final existants = await _etals
        .where('proprietaireUid', isEqualTo: uid)
        .limit(1)
        .get();

    if (existants.docs.isNotEmpty) {
      throw StateError('Vous possédez déjà un étal.');
    }

    final reference = _etals.doc();

    final nouvelEtal = Etal(
      id: reference.id,
      proprietaireUid: uid,
      nom: etal.nom,
      nomCommercant: etal.nomCommercant,
      telephone: etal.telephone,
      marche: etal.marche,
      commune: etal.commune,
      emplacement: etal.emplacement,
      categories: etal.categories,
      photoUrl: etal.photoUrl,
      noteMoyenne: 0,
      nombreAvis: 0,
      misEnAvant: false,
      ouvert: true,
    );

    // Les deux écritures sont validées ensemble.
    final batch = _firestore.batch();

    batch.set(reference, nouvelEtal.toJson());

    batch.update(profilReference, {
      'etalId': reference.id,
    });

    await batch.commit();

    return nouvelEtal;
  }

  // ============================================================
  // LISTE DES ÉTALS
  // ============================================================

  @override
  Future<List<Etal>> listerEtals({
    Commune? commune,
    CategorieProduit? categorie,
    String? recherche,
    Rayon? rayon,
    bool soldesSeulement = false,
  }) async {
    await assurerFirebase();
    final snapshot = await _etals.get();

    final texte = recherche?.trim().toLowerCase() ?? '';

    // Un document mal rempli (ex. créé à la main dans la console, champ
    // manquant) ne doit pas faire disparaître TOUS les étals : on l'ignore
    // et on le signale dans la console de débogage.
    final etals = <Etal>[];
    for (final doc in snapshot.docs) {
      try {
        etals.add(_convertir(doc));
      } catch (e) {
        debugPrint('[Étals] ⚠ Étal ${doc.id} ignoré (document incomplet) : $e');
      }
    }

    final resultat = etals
        .where((etal) {
          if (commune != null && etal.commune != commune) {
            return false;
          }

          if (categorie != null &&
              !etal.categories.contains(categorie)) {
            return false;
          }

          if (rayon != null &&
              !etal.categories.any((c) => c.rayon == rayon)) {
            return false;
          }

          if (soldesSeulement && !etal.enSolde) {
            return false;
          }

          if (texte.isNotEmpty &&
              !etal.nom.toLowerCase().contains(texte) &&
              !etal.nomCommercant.toLowerCase().contains(texte) &&
              !etal.marche.toLowerCase().contains(texte)) {
            return false;
          }

          return true;
        })
        .toList();

    // Étals mis en avant d'abord (comme dans la démo).
    resultat.sort((a, b) {
      if (a.misEnAvant != b.misEnAvant) return a.misEnAvant ? -1 : 1;
      return 0;
    });
    return resultat;
  }

  // ============================================================
  // RECHERCHER UN ÉTAL
  // ============================================================

  @override
  Future<Etal?> trouverEtal(String id) async {
    await assurerFirebase();
    final doc = await _etals.doc(id).get();

    if (!doc.exists || doc.data() == null) {
      return null;
    }

    return _convertir(doc);
  }

  // ============================================================
  // MODIFIER LES SOLDES
  // ============================================================

  @override
  Future<Etal> modifierSolde(
    String etalId, {
    required bool enSolde,
    int? remise,
  }) async {
    final reference = _etals.doc(etalId);

    await reference.update({
      'enSolde': enSolde,
      'remiseSolde': enSolde ? remise : null,
    });

    return (await trouverEtal(etalId))!;
  }

  // ============================================================
  // MODIFIER L'OUVERTURE
  // ============================================================

  @override
  Future<Etal> modifierOuverture(
    String etalId, {
    required bool ouvert,
  }) async {
    final reference = _etals.doc(etalId);

    await reference.update({
      'ouvert': ouvert,
    });

    return (await trouverEtal(etalId))!;
  }

  // ============================================================
  // AJOUTER UNE CATÉGORIE
  // ============================================================

  @override
  Future<Etal> ajouterCategorie(
    String etalId,
    CategorieProduit categorie,
  ) async {
    final reference = _etals.doc(etalId);
    final etal = await trouverEtal(etalId);

    if (etal == null) {
      throw StateError('Étal introuvable.');
    }

    if (etal.categories.contains(categorie)) {
      return etal;
    }

    await reference.update({
      'categories': [
        ...etal.categories.map((c) => c.name),
        categorie.name,
      ],
    });

    return (await trouverEtal(etalId))!;
  }

  @override
  Future<Etal> modifierInformations({
    required String etalId,
    required String nom,
    required String marche,
    required Commune commune,
    required String emplacement,
  }) async {
    final reference = _etals.doc(etalId);
    final snapshot = await reference.get();

    if (!snapshot.exists || snapshot.data() == null) {
      throw StateError('Étal introuvable.');
    }

    if (snapshot.data()!['proprietaireUid'] != _uid) {
      throw StateError('Vous ne pouvez pas modifier cet étal.');
    }

    final nomValide = nom.trim();
    final marcheValide = marche.trim();
    final emplacementValide = emplacement.trim();

    if (nomValide.isEmpty || marcheValide.isEmpty || emplacementValide.isEmpty) {
      throw ArgumentError('Tous les champs sont obligatoires.');
    }

    await reference.update({
      'nom': nomValide,
      'marche': marcheValide,
      'commune': commune.name,
      'emplacement': emplacementValide,
    });

    return (await trouverEtal(etalId))!;
  }
}
