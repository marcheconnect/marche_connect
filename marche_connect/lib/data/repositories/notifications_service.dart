// =====================================================================
//  notifications_service.dart : NOTIFICATIONS DANS L'APPLICATION
//
//  Une notification est un petit document Firestore (collection
//  « notifications ») adressé à UNE personne. Elle apparaît dans la
//  cloche 🔔 de cette personne, en direct, sans rien payer.
//
//  Qui en envoie, et quand ?
//   - nouvelle commande           → le commerçant
//   - livreur qui a pris la course → le client et le commerçant
//   - commande en route           → le client
//   - commande livrée             → le client et le commerçant
//   - livraison REFUSÉE par un livreur → le commerçant
//        « Livraison N° 482 913 refusée par Koffi »
//   - course proposée à un livreur, aucun livreur trouvé → envoyées par
//     le serveur (dispatch, voir functions/index.js)
//
//  Si le serveur est installé (forfait Blaze), il envoie AUSSI un e-mail
//  pour chaque notification créée ici.
// =====================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

class Notif {
  const Notif({
    required this.id,
    required this.titre,
    required this.message,
    required this.type,
    required this.lu,
    required this.creeLe,
    this.commandeId,
  });

  final String id;
  final String titre;
  final String message;
  final String type;
  final bool lu;
  final DateTime creeLe;
  final String? commandeId;

  factory Notif.depuis(DocumentSnapshot<Map<String, dynamic>> document) {
    final d = document.data() ?? const {};
    final date = d['creeLe'];
    return Notif(
      id: document.id,
      titre: (d['titre'] as String?) ?? '',
      message: (d['message'] as String?) ?? '',
      type: (d['type'] as String?) ?? '',
      lu: d['lu'] == true,
      // Juste après l'envoi, la date serveur n'est pas encore arrivée.
      creeLe: date is Timestamp ? date.toDate() : DateTime.now(),
      commandeId: d['commandeId'] as String?,
    );
  }
}

class NotificationsService {
  const NotificationsService._();

  static CollectionReference<Map<String, dynamic>> get _notifications =>
      FirebaseFirestore.instance.collection('notifications');

  /// Envoie une notification à [destinataireId]. Ne lève JAMAIS d'erreur :
  /// une notification perdue ne doit rien bloquer.
  static Future<void> envoyer({
    required String? destinataireId,
    required String titre,
    required String message,
    required String type,
    String? commandeId,
  }) async {
    try {
      final moi = FirebaseAuth.instance.currentUser?.uid;
      if (moi == null || destinataireId == null || destinataireId.isEmpty) {
        return;
      }
      if (destinataireId == moi) return; // pas de notification à soi-même

      await _notifications.add({
        'destinataireId': destinataireId,
        'expediteurId': moi,
        'titre': titre,
        'message': message,
        'type': type,
        'commandeId': commandeId,
        'lu': false,
        'creeLe': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  /// Envoie la notification au commerçant propriétaire de l'étal.
  static Future<void> envoyerAuProprietaire({
    required String etalId,
    required String titre,
    required String message,
    required String type,
    String? commandeId,
  }) async {
    try {
      final etal = await FirebaseFirestore.instance
          .collection('etals')
          .doc(etalId)
          .get();
      final proprietaire = etal.data()?['proprietaireUid'] as String?;
      await envoyer(
        destinataireId: proprietaire,
        titre: titre,
        message: message,
        type: type,
        commandeId: commandeId,
      );
    } catch (_) {}
  }

  /// Mes notifications (les plus récentes d'abord), en direct.
  static Stream<List<Notif>> enDirect(String uid) {
    // Sans serveur configuré (mode démo, tests), la cloche reste vide.
    if (Firebase.apps.isEmpty) return Stream.value(const <Notif>[]);
    return _notifications
        .where('destinataireId', isEqualTo: uid)
        .snapshots()
        .map((resultat) {
          final liste = [for (final d in resultat.docs) Notif.depuis(d)];
          liste.sort((a, b) => b.creeLe.compareTo(a.creeLe));
          return liste.take(60).toList();
        });
  }

  static Future<void> marquerLue(String id) async {
    try {
      await _notifications.doc(id).update({'lu': true});
    } catch (_) {}
  }

  static Future<void> toutMarquerLu(Iterable<Notif> liste) async {
    for (final n in liste) {
      if (!n.lu) await marquerLue(n.id);
    }
  }
}
