import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/firebase_pret.dart';
import '../models/models.dart';
import 'produit_repository.dart';

class FirebaseProduitRepository implements ProduitRepository {
  FirebaseProduitRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestoreDonne = firestore,
        _authDonne = auth;

  // Construction sans toucher Firebase : l'écran de lancement est déjà
  // affiché quand ce dépôt est créé.
  final FirebaseFirestore? _firestoreDonne;
  final FirebaseAuth? _authDonne;

  FirebaseFirestore get _firestore =>
      _firestoreDonne ?? FirebaseFirestore.instance;
  FirebaseAuth get _auth => _authDonne ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _produits =>
      _firestore.collection('produits');

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw StateError('Vous devez être connecté.');
    }
    return uid;
  }

  Future<void> _verifierProprietaire(String etalId) async {
    final doc = await _firestore.collection('etals').doc(etalId).get();

    if (!doc.exists || doc.data()?['proprietaireUid'] != _uid) {
      throw StateError('Vous ne possédez pas cet étal.');
    }
  }

  Produit _convertir(DocumentSnapshot<Map<String, dynamic>> doc) {
    return Produit.fromJson({...doc.data()!, 'id': doc.id});
  }

  @override
  Future<List<Produit>> listerProduits(
    String etalId, {
    bool inclureEpuises = false,
  }) async {
    await assurerFirebase();
    var requete = _produits.where('etalId', isEqualTo: etalId);

    if (!inclureEpuises) {
      requete = requete.where('disponible', isEqualTo: true);
    }

    final snapshot = await requete.get();
    return snapshot.docs.map(_convertir).toList();
  }

  @override
  Future<Produit?> trouverProduit(String id) async {
    await assurerFirebase();
    final doc = await _produits.doc(id).get();

    if (!doc.exists || doc.data() == null) {
      return null;
    }

    return _convertir(doc);
  }

  @override
  Future<Produit> basculerDisponibilite(String produitId) async {
    final produit = await trouverProduit(produitId);

    if (produit == null) {
      throw StateError('Produit introuvable.');
    }

    await _verifierProprietaire(produit.etalId);

    final modifie = produit.basculerDisponibilite();

    await _produits.doc(produitId).update({
      'disponible': modifie.disponible,
    });

    return modifie;
  }

  @override
  Future<Produit> changerPrix(String produitId, int nouveauPrix) async {
    if (nouveauPrix <= 0) {
      throw ArgumentError('Le prix doit être supérieur à zéro.');
    }

    final produit = await trouverProduit(produitId);

    if (produit == null) {
      throw StateError('Produit introuvable.');
    }

    await _verifierProprietaire(produit.etalId);

    final modifie = produit.changerPrix(nouveauPrix);

    await _produits.doc(produitId).update({
      'prix': modifie.prix,
      'prixAvant': modifie.prixAvant,
      'prixMisAJourLe': modifie.prixMisAJourLe.toIso8601String(),
    });

    return modifie;
  }

  @override
  Future<Produit> ajouterProduit({
    required String etalId,
    required String nom,
    required int prix,
    required UniteVente unite,
    required CategorieProduit categorie,
    String? description,
    String? photoUrl,
  }) async {
    await _verifierProprietaire(etalId);

    if (nom.trim().isEmpty || prix <= 0) {
      throw ArgumentError('Le nom et un prix valide sont obligatoires.');
    }

    final reference = _produits.doc();

    final produit = Produit(
      id: reference.id,
      etalId: etalId,
      nom: nom.trim(),
      prix: prix,
      unite: unite,
      categorie: categorie,
      prixMisAJourLe: DateTime.now(),
      description: description,
      photoUrl: photoUrl,
    );

    await reference.set(produit.toJson());

    return produit;
  }
}