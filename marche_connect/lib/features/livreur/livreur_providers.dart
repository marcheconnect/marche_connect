// =====================================================================
//  livreur_providers.dart : DONNÉES et ACTIONS du livreur
//
//  Cahier des charges : « Livreur : missions, itinéraire, scan QR de
//  remise ».
//
//  Cycle d'une mission :
//    Disponible ── « Accepter » ──► dans mes missions
//    Prête ── « J'ai récupéré la commande » ──► En livraison
//    En livraison ── scan du ticket QR (ou code) ──► Livrée ✔
//
//  COURSES DISPONIBLES :
//   - dans TOUTES les communes (plus de limite à la commune du livreur) ;
//   - EN DIRECT : une course prise par un autre livreur disparaît toute
//     seule de la liste ;
//   - triées de la plus proche à la plus éloignée de la commune du livreur ;
//   - un refus est enregistré sur le serveur.
// =====================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/firebase_pret.dart';
import '../../data/models/models.dart';
import '../../data/repositories/livraisons_service.dart';
import '../../data/repositories/notifications_service.dart';
import '../../data/repositories/providers.dart';
import '../auth/session_provider.dart';
import 'gains_historique.dart';
import 'routage_osm.dart';

/// Missions du livreur connecté : commandes acceptées, prêtes ou en route.
final missionsProvider = FutureProvider.autoDispose<List<Commande>>((
  ref,
) async {
  final livreur = ref.watch(sessionProvider);
  if (livreur == null) return [];
  return ref.watch(commandeRepositoryProvider).missionsDuLivreur(livreur.id);
});

// ---------------------------------------------------------------------
//  COURSES DISPONIBLES (toutes communes, en direct)
// ---------------------------------------------------------------------

final livraisonsServiceProvider = Provider<LivraisonsService>(
  (ref) => LivraisonsService(),
);

/// Flux brut envoyé par Firestore : toutes les courses disponibles.
final disponiblesBrutesProvider = StreamProvider.autoDispose<List<Commande>>((
  ref,
) {
  final livreurId = ref.watch(sessionProvider.select((u) => u?.id));
  if (livreurId == null) return Stream.value(const <Commande>[]);

  // Mode démonstration / tests : les courses viennent de la base de démo,
  // toutes communes confondues.
  if (!firebasePrete) {
    final repo = ref.read(commandeRepositoryProvider);
    return Stream.fromFuture(
      Future.wait([
        for (final commune in Commune.values) repo.commandesDisponibles(commune),
      ]).then((listes) {
        final parId = <String, Commande>{
          for (final liste in listes)
            for (final commande in liste) commande.id: commande,
        };
        return parId.values.toList();
      }),
    );
  }

  return ref.watch(livraisonsServiceProvider).disponiblesEnDirect();
});

/// Les commandes que CE livreur a refusées (enregistrées sur le serveur).
/// Elles disparaissent de SA liste ; les autres livreurs les voient encore.
final commandesRefuseesProvider = StreamProvider.autoDispose<Set<String>>((
  ref,
) {
  final livreurId = ref.watch(sessionProvider.select((u) => u?.id));
  if (livreurId == null) return Stream.value(const <String>{});
  return ref.watch(livraisonsServiceProvider).refusEnDirect();
});

/// Distance approximative (en km) entre deux communes, d'après leur centre.
/// 0 = même commune. Renvoie null si une des communes est inconnue.
double? distanceKm(Commune? depuis, Commune? vers) {
  if (depuis == null || vers == null) return null;
  if (depuis == vers) return 0;
  return const Distance().distance(depuis.centre, vers.centre) / 1000;
}

/// Les courses disponibles, prêtes à afficher :
///  - sans celles que le livreur a refusées ;
///  - de la plus proche à la plus éloignée ;
///  - à distance égale : les commandes déjà prêtes d'abord, puis les plus
///    anciennes.
final commandesDisponiblesProvider =
    Provider.autoDispose<AsyncValue<List<Commande>>>((ref) {
      final livreur = ref.watch(sessionProvider);
      // Si la liste des refus est indisponible, on ne bloque pas l'écran.
      final refusees =
          ref.watch(commandesRefuseesProvider).value ?? const <String>{};

      return ref.watch(disponiblesBrutesProvider).whenData((toutes) {
        final liste = [
          for (final c in toutes)
            if (!refusees.contains(c.id)) c,
        ];
        liste.sort((a, b) {
          final da = distanceKm(livreur?.commune, a.communeLivraison) ?? 999.0;
          final db = distanceKm(livreur?.commune, b.communeLivraison) ?? 999.0;
          if (da != db) return da.compareTo(db);
          if (a.statut != b.statut) {
            return a.statut == StatutCommande.prete ? -1 : 1;
          }
          return a.creeLe.compareTo(b.creeLe);
        });
        return liste;
      });
    });

// ---------------------------------------------------------------------
//  ACTIONS DU LIVREUR
// ---------------------------------------------------------------------
class LivreurActions {
  LivreurActions(this._ref);

  final Ref _ref;

  /// Refuse une commande disponible : le refus est enregistré sur le
  /// serveur, et elle n'est plus proposée à ce livreur.
  /// Renvoie vrai si le refus a bien été enregistré.
  Future<bool> refuser(Commande commande) async {
    final livreur = _ref.read(sessionProvider);
    if (livreur == null) return false;
    try {
      await _ref
          .read(livraisonsServiceProvider)
          .refuser(commande, nomLivreur: livreur.nom);

      // Le commerçant est prévenu : « livraison refusée par [nom] ».
      await NotificationsService.envoyerAuProprietaire(
        etalId: commande.etalId,
        titre: 'Livraison refusée',
        message:
            'Livraison N° ${commande.numeroFormate} refusée par '
            '${livreur.nom}. Un autre livreur va être contacté.',
        type: 'refus_livraison',
        commandeId: commande.id,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Annule le refus (bouton « Annuler » du message).
  Future<void> annulerRefus(Commande commande) async {
    try {
      await _ref.read(livraisonsServiceProvider).annulerRefus(commande.id);
    } catch (_) {}
  }

  /// Le livreur prend une commande disponible. Renvoie faux si un autre
  /// livreur a été plus rapide.
  Future<bool> accepter(Commande commande) async {
    final livreur = _ref.read(sessionProvider);
    if (livreur == null) return false;
    final acceptee = firebasePrete
        ? await _ref.read(livraisonsServiceProvider).accepter(commande.id)
        : await _ref
              .read(commandeRepositoryProvider)
              .accepterLivraison(commande.id, livreur.id);
    _ref.invalidate(missionsProvider); // recharge « Mes courses »

    if (acceptee != null) {
      // Le client et le commerçant savent qui prend la course.
      await NotificationsService.envoyer(
        destinataireId: acceptee.clientId,
        titre: 'Un livreur a pris votre commande',
        message:
            '${livreur.nom} va récupérer la commande N° '
            '${acceptee.numeroFormate} à ${acceptee.nomEtal}.',
        type: 'livraison_acceptee',
        commandeId: acceptee.id,
      );
      await NotificationsService.envoyerAuProprietaire(
        etalId: acceptee.etalId,
        titre: 'Livreur assigné',
        message:
            '${livreur.nom} va récupérer la commande N° '
            '${acceptee.numeroFormate}.',
        type: 'livraison_acceptee',
        commandeId: acceptee.id,
      );
    }
    return acceptee != null;
  }

  /// Le livreur a pris la commande à l'étal : elle passe « En route ».
  Future<void> recuperer(Commande commande) async {
    await _ref
        .read(commandeRepositoryProvider)
        .changerStatut(commande.id, StatutCommande.enLivraison);
    _ref.invalidate(missionsProvider);

    // Le client sait que sa commande est en route.
    await NotificationsService.envoyer(
      destinataireId: commande.clientId,
      titre: 'Votre commande est en route',
      message:
          'Le livreur a récupéré la commande N° ${commande.numeroFormate}. '
          'Suivez-le sur votre ticket.',
      type: 'commande_en_route',
      commandeId: commande.id,
    );
  }

  /// Valide la remise avec le contenu du QR ou le code à 6 chiffres.
  /// Renvoie la commande livrée, ou null si le code est refusé.
  Future<Commande?> validerRemise(String qrOuCode) async {
    final commande = await _ref
        .read(commandeRepositoryProvider)
        .validerRemise(qrOuCode);
    _ref.invalidate(missionsProvider);
    _ref.invalidate(historiqueLivreurProvider); // met à jour gains et historique

    if (commande != null) {
      await NotificationsService.envoyer(
        destinataireId: commande.clientId,
        titre: 'Commande livrée',
        message: 'La commande N° ${commande.numeroFormate} a été livrée. Merci !',
        type: 'commande_livree',
        commandeId: commande.id,
      );
      await NotificationsService.envoyerAuProprietaire(
        etalId: commande.etalId,
        titre: 'Commande livrée',
        message: 'La commande N° ${commande.numeroFormate} a été livrée.',
        type: 'commande_livree',
        commandeId: commande.id,
      );
    }
    return commande;
  }
}

final livreurActionsProvider = Provider<LivreurActions>(
  (ref) => LivreurActions(ref),
);
