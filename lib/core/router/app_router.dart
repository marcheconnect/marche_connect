// =====================================================================
//  app_router.dart : le ROUTEUR de l'application (go_router)
//
//  Il associe chaque adresse (routes.dart) à un écran, et applique les
//  règles d'accès (redirection.dart) avant chaque changement de page.
//
//  Il est fourni par Riverpod pour pouvoir écouter la session :
//  dès qu'on se connecte ou se déconnecte, les règles sont recalculées
//  et l'utilisateur est redirigé si besoin.
// =====================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/tableau_de_bord_screen.dart';
import '../meta/meta_page.dart';
import '../../features/auth/connexion_screen.dart';
import '../../features/auth/session_provider.dart';
import '../../features/commande/mes_commandes_screen.dart';
import '../../features/commande/ticket_screen.dart';
import '../../features/commercant/ajout_produit_screen.dart';
import '../../features/commercant/espace_commercant_screen.dart';
import '../../features/commercant/mode_assiste_screen.dart';
import '../../features/legal/conditions_screen.dart';
import '../../features/legal/confidentialite_screen.dart';
import '../../features/livreur/missions_screen.dart';
import '../../features/livreur/scan_screen.dart';
import '../../features/paiement/paiement_screen.dart';
import '../../features/panier/panier_screen.dart';
import '../../features/vitrine/liste_etals_screen.dart';
import '../../features/vitrine/vitrine_etal_screen.dart';
import 'client_shell.dart';
import 'redirection.dart';
import 'routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // go_router ne connaît pas Riverpod. On fait le pont avec un
  // ValueNotifier : à chaque changement de session, on l'incrémente,
  // et go_router (qui l'écoute via refreshListenable) relance `redirect`.
  final changementSession = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, _) => changementSession.value++);
  ref.onDispose(changementSession.dispose);

  return GoRouter(
    // Première page : la liste des étals (consultation sans compte, UX-01).
    initialLocation: Routes.etals,
    refreshListenable: changementSession,

    // Appelé avant CHAQUE navigation : voir redirection.dart.
    redirect: (context, state) =>
        calculerRedirection(ref.read(sessionProvider), state.uri),

    // Page affichée pour une adresse inconnue (ex. vieux QR, faute de frappe).
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page introuvable')),
      body: Center(
        child: FilledButton(
          onPressed: () => context.go(Routes.etals),
          child: const Text("Retour à l'accueil"),
        ),
      ),
    ),

    routes: [
      // ---------------- Écrans client AVEC la barre du bas ----------------
      ShellRoute(
        builder: (context, state, child) => ClientShell(child: child),
        routes: [
          GoRoute(
            path: Routes.etals,
            builder: (context, state) => const MetaPage(
              titre: "Étals des marchés d'Abidjan",
              description:
                  'Trouvez un étal à Cocody, Abobo, Adjamé ou Treichville : '
                  'légumes, vivriers, poisson, plats cuisinés, pagnes. Prix affichés, '
                  'paiement Mobile Money, livraison ou retrait.',
              chemin: Routes.etals,
              avecSacs: true,
              child: ListeEtalsScreen(),
            ),
          ),
          GoRoute(
            path: Routes.panier,
            builder: (context, state) => const MetaPage(
              titre: 'Mon panier',
              description:
                  "Vérifiez votre panier, choisissez le retrait à l'étal ou la "
                  'livraison et voyez les frais avant de payer.',
              child: PanierScreen(),
            ),
          ),
          GoRoute(
            path: Routes.mesCommandes,
            builder: (context, state) => const MetaPage(
              titre: 'Mes commandes',
              description:
                  'Suivez vos commandes en cours et retrouvez vos tickets.',
              child: MesCommandesScreen(),
            ),
          ),
        ],
      ),

      // ---------------- Écrans plein écran (avec bouton retour) ----------------
      GoRoute(
        path: Routes.connexion,
        builder: (context, state) => MetaPage(
          titre: 'Connexion',
          description:
              'Connectez-vous avec votre numéro de téléphone : un code par SMS, '
              'sans mot de passe. Clients et livreurs peuvent créer leur compte.',
          chemin: Routes.connexion,
          // ?mode=inscription : arrivée par le bouton « Créer un compte ».
          child: ConnexionScreen(
            modeInscription: state.uri.queryParameters['mode'] == 'inscription',
          ),
        ),
      ),
      // Page publique (règle 1 de redirection.dart : aucun compte requis).
      GoRoute(
        path: Routes.confidentialite,
        builder: (context, state) => const MetaPage(
          titre: 'Politique de confidentialité',
          description:
              'Quelles données MARCHÉ_CONNECT utilise, pourquoi, avec qui elles '
              'sont partagées et comment exercer vos droits (loi n° 2013-450).',
          chemin: Routes.confidentialite,
          child: ConfidentialiteScreen(),
        ),
      ),
      GoRoute(
        path: Routes.conditions,
        builder: (context, state) => const MetaPage(
          titre: 'Conditions générales',
          description:
              "Conditions générales d'utilisation et de vente de MARCHÉ_CONNECT : "
              'commandes, paiement, livraison, annulation et litiges.',
          chemin: Routes.conditions,
          child: ConditionsScreen(),
        ),
      ),
      GoRoute(
        path: Routes.etalModele, // /etal/:id
        // `:id` dans l'adresse → state.pathParameters['id'].
        builder: (context, state) =>
            VitrineEtalScreen(etalId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: Routes.paiement,
        builder: (context, state) =>
            const MetaPage(titre: 'Paiement', child: PaiementScreen()),
      ),
      GoRoute(
        path: Routes.ticketModele, // /ticket/:id
        builder: (context, state) => MetaPage(
          titre: 'Ticket de commande',
          description: 'Ticket QR et suivi de votre commande MARCHÉ_CONNECT.',
          child: TicketScreen(commandeId: state.pathParameters['id']!),
        ),
      ),

      // ---------------- Espaces par rôle ----------------
      GoRoute(
        path: Routes.commercant,
        builder: (context, state) => const MetaPage(
          titre: 'Espace commerçant',
          child: EspaceCommercantScreen(),
        ),
      ),
      // Placés après /commercant : même règle d'accès (redirection.dart
      // protège /commercant et toutes ses sous-pages).
      GoRoute(
        path: Routes.commercantAssiste,
        builder: (context, state) => const MetaPage(
          titre: 'Commande assistée',
          child: ModeAssisteScreen(),
        ),
      ),
      GoRoute(
        path: Routes.commercantNouveauProduit,
        builder: (context, state) => const MetaPage(
          titre: 'Nouveau produit',
          child: AjoutProduitScreen(),
        ),
      ),
      GoRoute(
        path: Routes.livreur,
        builder: (context, state) =>
            const MetaPage(titre: 'Mes missions', child: MissionsScreen()),
      ),
      GoRoute(
        path: Routes.livreurScan,
        builder: (context, state) =>
            const MetaPage(titre: 'Scanner un ticket', child: ScanScreen()),
      ),
      GoRoute(
        path: Routes.admin,
        builder: (context, state) =>
            const MetaPage(titre: 'Back-office', child: TableauDeBordScreen()),
      ),
    ],
  );
});
