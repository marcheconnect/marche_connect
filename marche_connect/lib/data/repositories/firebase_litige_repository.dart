// =====================================================================
//  firebase_litige_repository.dart : RÉCLAMATIONS partagées (Firestore)
//
//  Une réclamation déposée sur un vrai étal est enregistrée dans la
//  collection « litiges ». Seul le commerçant propriétaire de l'étal
//  la voit depuis son téléphone, et peut y répondre.
// =====================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/firebase_pret.dart';
import '../models/models.dart';
import 'litige_repository.dart';

class FirebaseLitigeRepository implements LitigeRepository {
  FirebaseLitigeRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore,
        _auth = auth;

  final FirebaseFirestore? _firestore;
  final FirebaseAuth? _auth;

  // Accès paresseux : si Firebase n'a pas pu démarrer (hors ligne),
  // l'erreur est levée au moment de l'appel et le stockage local prend
  // le relais, au lieu de faire planter tout le provider.
  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;
  FirebaseAuth get _authInstance => _auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _litiges =>
      _db.collection('litiges');

  Litige _convertir(DocumentSnapshot<Map<String, dynamic>> doc) {
    return Litige.fromJson({...doc.data()!, 'id': doc.id});
  }

  @override
  Future<Litige> signaler({
    required Commande commande,
    required MotifLitige motif,
    String description = '',
  }) async {
    await assurerFirebase();
    final utilisateur = _authInstance.currentUser;
    if (utilisateur == null) {
      throw StateError('Connectez-vous pour signaler un problème.');
    }

    final reference = _litiges.doc();
    final litige = Litige(
      id: reference.id,
      commandeId: commande.id,
      etalId: commande.etalId,
      numeroCommande: commande.numero,
      nomEtal: commande.nomEtal,
      nomClient: commande.nomClient,
      telephoneClient: commande.telephoneClient,
      montantCommande: commande.total,
      motif: motif,
      description: description.trim(),
      creeLe: DateTime.now(),
    );

    await reference.set({
      ...litige.toJson(),
      'auteurId': utilisateur.uid,
    });
    return litige;
  }

  @override
  Future<Litige?> litigeDeLaCommande(String commandeId) async {
    try {
      await assurerFirebase();
      final utilisateur = _authInstance.currentUser;
      if (utilisateur == null) return null;
      // La règle Firestore autorise le client à lire SES réclamations :
      // on filtre donc aussi sur son identifiant.
      final resultat = await _litiges
          .where('commandeId', isEqualTo: commandeId)
          .where('auteurId', isEqualTo: utilisateur.uid)
          .limit(1)
          .get();
      if (resultat.docs.isEmpty) return null;
      return _convertir(resultat.docs.first);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<Litige>> listerLitigesDeLEtal(
    String etalId, {
    StatutLitige? statut,
  }) async {
    await assurerFirebase();
    // Un seul filtre Firestore (pas d'index composite) ; le statut est
    // filtré ensuite, sur le téléphone.
    final resultat = await _litiges
        .where('etalId', isEqualTo: etalId)
        .limit(300)
        .get();
    final liste = resultat.docs
        .map(_convertir)
        .where((l) => statut == null || l.statut == statut)
        .toList()
      ..sort((a, b) {
        if (a.estOuvert != b.estOuvert) return a.estOuvert ? -1 : 1;
        return a.creeLe.compareTo(b.creeLe);
      });
    return liste;
  }

  @override
  Future<Litige> traiter(
    String litigeId, {
    required StatutLitige decision,
    required String reponse,
  }) async {
    if (decision == StatutLitige.ouvert) {
      throw ArgumentError('Décision invalide.');
    }
    await assurerFirebase();
    final traiteLe = DateTime.now();
    await _litiges.doc(litigeId).update({
      'statut': decision.name,
      'reponse': reponse.trim(),
      'traiteLe': traiteLe.toIso8601String(),
    });
    final doc = await _litiges.doc(litigeId).get();
    if (!doc.exists) {
      throw StateError('Réclamation introuvable : $litigeId');
    }
    return _convertir(doc);
  }
}
