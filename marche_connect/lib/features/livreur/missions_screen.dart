// =====================================================================
//  missions_screen.dart : ESPACE LIVREUR — mes missions
//
//   ┌ Mes missions                  🔔 ⇄ ⚙ [⎋] ┐
//   │ 🟢 Vous êtes en ligne            [ ● ──]  │
//   │ ┌ Awa Traoré                      [Prête]   ┐ │
//   │ │ N° 482 913 · 1 produit · 1 500 F           │ │
//   │ │ 🏪 Récupérer : Étal de Mariam, Allée C…    │ │
//   │ │ 🏠 Livrer : Cocody Angré, près de…         │ │
//   │ │ [📞 Client] [🗺 Itinéraire]                │ │
//   │ │ [  J'ai récupéré la commande  ]            │ │
//   │ └────────────────────────────────────────────┘ │
//   │ ── Courses disponibles (2) ──                  │
//   │ ┌ Fatou Bamba · Riviera 3  [Accepter]         ┐ │
//   │ [⌨ Saisir un code]        [📷 Scanner un ticket]│
//   │ Courses · Gains · Historique · Aide             │
//   └────────────────────────────────────────────────┘
//
//  « Disponibles » = commandes prêtes SANS livreur, dans TOUTES les
//  communes, triées de la plus proche à la plus éloignée. La liste est
//  EN DIRECT : une course prise par un autre livreur disparaît toute
//  seule. Il peut en accepter plusieurs.
// =====================================================================

import 'package:flutter/material.dart';

import '../../core/design/apparition.dart';
import '../../core/design/mise_en_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_sizes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../auth/changer_profil.dart';
import '../auth/session_provider.dart';
import '../vitrine/vitrine_providers.dart';
import 'aide_livreur.dart';
import 'gains_historique.dart';
import 'itineraire_screen.dart';
import 'livreur_providers.dart';
import 'partage_position.dart';
import 'statut_livreur.dart';
import 'validation_remise.dart';

class MissionsScreen extends ConsumerStatefulWidget {
  const MissionsScreen({super.key});

  @override
  ConsumerState<MissionsScreen> createState() => _MissionsScreenState();
}

class _MissionsScreenState extends ConsumerState<MissionsScreen> {
  int _onglet = 0; // 0 Courses · 1 Gains · 2 Historique · 3 Aide

  static const _titres = ['Mes missions', 'Mes gains', 'Historique', 'Aide'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titres[_onglet]),
        actions: [
          const BoutonChangerProfil(),
          if (_onglet == 0)
            IconButton(
              tooltip: 'Actualiser',
              icon: const Icon(Icons.refresh),
              onPressed: () {
                ref.invalidate(missionsProvider);
                ref.invalidate(disponiblesBrutesProvider);
              },
            ),
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(sessionProvider.notifier).deconnecter(),
          ),
        ],
      ),
      // En bas : (sur l'onglet Courses) Code / Scanner, puis les 4 onglets.
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_onglet == 0) const _BarreScan(),
          NavigationBar(
            selectedIndex: _onglet,
            onDestinationSelected: (i) => setState(() => _onglet = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.delivery_dining),
                label: 'Courses',
              ),
              NavigationDestination(
                icon: Icon(Icons.payments_outlined),
                label: 'Gains',
              ),
              NavigationDestination(
                icon: Icon(Icons.history),
                label: 'Historique',
              ),
              NavigationDestination(
                icon: Icon(Icons.support_agent),
                label: 'Aide',
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Partage automatique de la position pendant les livraisons.
          const PartagePosition(),
          // Position enregistrée tant que le livreur est « en ligne ».
          const SuiveurPositionEnLigne(),
          Expanded(
            child: IndexedStack(
              index: _onglet,
              children: const [
                _OngletCourses(),
                GainsOnglet(),
                HistoriqueOnglet(),
                AideOnglet(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Les deux gros boutons : scanner (principal) et code (secours).
class _BarreScan extends ConsumerWidget {
  const _BarreScan();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: Ecran.padding(context),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => saisirCodeEtValider(context, ref),
              icon: const Icon(Icons.dialpad),
              label: const Text('Code'),
            ),
          ),
          const SizedBox(width: AppSpacing.s),
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              onPressed: () => context.push(Routes.livreurScan),
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Scanner'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Onglet « Courses » : interrupteur en ligne, mes courses, courses disponibles.
class _OngletCourses extends ConsumerWidget {
  const _OngletCourses();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final missions = ref.watch(missionsProvider);

    return missions.when(
      loading: () => const Chargement(message: 'Chargement des missions…'),
      error: (_, _) =>
          MessageErreur(onReessayer: () => ref.invalidate(missionsProvider)),
      data: (liste) => RefreshIndicator(
        // Les courses disponibles se mettent à jour toutes seules
        // (en direct) : on recharge seulement « Mes courses ».
        onRefresh: () => ref.refresh(missionsProvider.future),
        child: ListView(
          padding: Ecran.padding(context, maxWidth: 820),
          children: [
            // ---------- 0. En ligne / hors ligne ----------
            const InterrupteurEnLigne(),
            const SizedBox(height: AppSpacing.m),

            // ---------- 1. Mes courses ----------
            Text(
              'Mes courses (${liste.length})',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.s),
            if (liste.isEmpty)
              const EtatVide(
                titre: 'Aucune mission',
                message: 'Acceptez une commande disponible ci-dessous.',
                icone: Icons.delivery_dining,
              ),
            for (final (i, c) in liste.indexed) ...[
              Apparition(rang: i, child: _CarteMission(commande: c)),
              const SizedBox(height: AppSpacing.l),
            ],

            // ---------- 2. Disponibles (toutes communes) ----------
            const _SectionDisponibles(),
          ],
        ),
      ),
    );
  }
}

class _CarteMission extends ConsumerStatefulWidget {
  const _CarteMission({required this.commande});

  final Commande commande;

  @override
  ConsumerState<_CarteMission> createState() => _CarteMissionState();
}

class _CarteMissionState extends ConsumerState<_CarteMission> {
  bool _enCours = false;

  Future<void> _recuperer() async {
    setState(() => _enCours = true);
    await ref.read(livreurActionsProvider).recuperer(widget.commande);
    if (mounted) setState(() => _enCours = false);
  }

  /// Appeler le client (tel:).
  Future<void> _appeler() =>
      launchUrl(Uri(scheme: 'tel', path: widget.commande.telephoneClient));

  /// Itinéraire : ouvre la carte OpenStreetMap DANS l'application.
  /// Avant la récupération : trajet vers l'étal. Ensuite : vers le client.
  void _itineraire(Etal? etal, bool aRecuperer) {
    final c = widget.commande;
    final versEtal = aRecuperer;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ItineraireScreen(
          titre: versEtal ? 'Récupérer : ${c.nomEtal}' : 'Livrer : ${c.nomClient}',
          adresse: versEtal
              ? (etal == null ? c.nomEtal : '${etal.marche}, ${etal.emplacement}')
              : c.adresseLivraison,
          commune: versEtal ? etal?.commune : c.communeLivraison,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.commande;
    final etal = ref.watch(etalProvider(c.etalId)).value;
    final enPreparation = c.statut == StatutCommande.confirmee;
    final aRecuperer = c.statut == StatutCommande.prete || enPreparation;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CarteCommande(commande: c, titre: c.nomClient),
        const SizedBox(height: AppSpacing.s),
        _Etape(
          icone: Icons.storefront,
          titre: 'Récupérer',
          texte: etal == null
              ? c.nomEtal
              : '${etal.nom} · ${etal.adresseComplete}',
          active: aRecuperer,
        ),
        _Etape(
          icone: Icons.home,
          titre: 'Livrer',
          texte: [
            c.adresseLivraison ?? 'Adresse non précisée',
            if (c.communeLivraison != null) '(${c.communeLivraison!.libelle})',
          ].join(' '),
          active: !aRecuperer,
        ),
        const SizedBox(height: AppSpacing.s),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _appeler,
                icon: const Icon(Icons.call),
                label: const Text('Client'),
              ),
            ),
            const SizedBox(width: AppSpacing.s),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _itineraire(etal, aRecuperer),
                icon: const Icon(Icons.map),
                label: const Text('Itinéraire'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s),
        if (enPreparation)
          // Acceptée mais pas encore prête à l'étal : on attend le commerçant.
          const FilledButton(
            onPressed: null,
            child: Text("En préparation à l'étal…"),
          )
        else if (aRecuperer)
          FilledButton.icon(
            onPressed: _enCours ? null : _recuperer,
            icon: const Icon(Icons.inventory_2),
            label: const Text("J'ai récupéré la commande"),
          )
        else
          FilledButton.icon(
            style: AppTheme.boutonAchat,
            onPressed: () => context.push(Routes.livreurScan),
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Scanner le ticket du client'),
          ),
      ],
    );
  }
}

/// Une étape du trajet (récupérer / livrer), en gras si c'est la prochaine.
class _Etape extends StatelessWidget {
  const _Etape({
    required this.icone,
    required this.titre,
    required this.texte,
    required this.active,
  });

  final IconData icone;
  final String titre;
  final String texte;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icone,
            color: active ? AppColors.primaireFonce : AppColors.texteSecondaire,
          ),
          const SizedBox(width: AppSpacing.s),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$titre : ',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: texte),
                ],
              ),
              style: TextStyle(
                fontSize: 16,
                color: active ? AppColors.texte : AppColors.texteSecondaire,
                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
//  COURSES DISPONIBLES : TOUTES LES COMMUNES, EN DIRECT
//
//   Courses disponibles (3)
//   Toutes les communes, les plus proches de vous en premier.
//   ┌ Fatou Bamba                       [Prête] ┐
//   │ 🏪 Récupérer : Chez Tantie Awa · Marché   │
//   │ 🏠 Livrer : Riviera 3, résidence… (Cocody)│
//   │ 📍 Dans votre commune                     │
//   │ Frais de livraison : 500 F                │
//   │ [ Refuser ]  [ Accepter cette livraison ] │
//   └───────────────────────────────────────────┘
// =====================================================================

/// « 4,5 km » / « 12 km ».
String _formaterKm(double km) => km < 10
    ? '${km.toStringAsFixed(1).replaceAll('.', ',')} km'
    : '${km.round()} km';

class _SectionDisponibles extends ConsumerWidget {
  const _SectionDisponibles();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textes = Theme.of(context).textTheme;
    final disponibles = ref.watch(commandesDisponiblesProvider);
    final enLigne = ref.watch(enLigneProvider).value ?? false;

    // Hors ligne : pas de courses proposées.
    if (!enLigne) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Divider(height: AppSpacing.xl),
          Text('Courses disponibles', style: textes.titleLarge),
          const SizedBox(height: AppSpacing.s),
          Text(
            'Vous êtes hors ligne : passez en ligne pour voir et recevoir '
            'les courses.',
            style: textes.bodyMedium?.copyWith(
              color: AppColors.texteSecondaire,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: AppSpacing.xl),
        Text(
          'Courses disponibles'
          '${disponibles.value == null ? '' : ' (${disponibles.value!.length})'}',
          style: textes.titleLarge,
        ),
        Text(
          'Toutes les communes, les plus proches de vous en premier. '
          'Une course disparaît dès qu’un autre livreur la prend.',
          style: textes.bodySmall?.copyWith(color: AppColors.texteSecondaire),
        ),
        const SizedBox(height: AppSpacing.s),
        ...disponibles.when(
          loading: () => [const SizedBox(height: 120, child: Chargement())],
          error: (_, _) => [
            MessageErreur(
              onReessayer: () => ref.invalidate(disponiblesBrutesProvider),
            ),
          ],
          data: (liste) => liste.isEmpty
              ? [
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.m),
                    child: Text(
                      'Aucune course disponible pour le moment.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ]
              : [
                  for (final (i, c) in liste.indexed) ...[
                    Apparition(
                      key: ValueKey(c.id),
                      rang: i,
                      child: _CarteDisponible(commande: c),
                    ),
                    const SizedBox(height: AppSpacing.m),
                  ],
                ],
        ),
      ],
    );
  }
}

class _CarteDisponible extends ConsumerStatefulWidget {
  const _CarteDisponible({required this.commande});

  final Commande commande;

  @override
  ConsumerState<_CarteDisponible> createState() => _CarteDisponibleState();
}

class _CarteDisponibleState extends ConsumerState<_CarteDisponible> {
  bool _enCours = false;

  Future<void> _accepter() async {
    final messages = ScaffoldMessenger.of(context);
    setState(() => _enCours = true);

    String message;
    try {
      final ok = await ref
          .read(livreurActionsProvider)
          .accepter(widget.commande);
      message = ok
          ? 'Livraison N° ${widget.commande.numeroFormate} ajoutée à vos courses'
          : 'Trop tard : un autre livreur a pris cette commande.';
    } catch (_) {
      message =
          'Impossible d’accepter cette livraison. '
          'Vérifiez votre connexion et réessayez.';
    }

    // Si la course est prise, la carte a déjà disparu de la liste.
    if (mounted) setState(() => _enCours = false);
    messages.showSnackBar(SnackBar(content: Text(message)));
  }

  /// Le livreur REFUSE : le refus est enregistré sur le serveur et la
  /// commande disparaît de SA liste (avec « Annuler »).
  Future<void> _refuser() async {
    final actions = ref.read(livreurActionsProvider);
    final commande = widget.commande;
    final messages = ScaffoldMessenger.of(context);

    final ok = await actions.refuser(commande);
    messages.showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Livraison N° ${commande.numeroFormate} refusée'
              : 'Refus impossible. Vérifiez votre connexion.',
        ),
        action: ok
            ? SnackBarAction(
                label: 'Annuler',
                onPressed: () => actions.annulerRefus(commande),
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.commande;
    final etal = ref.watch(etalProvider(c.etalId)).value;
    final livreur = ref.watch(sessionProvider);

    // Éloignement approximatif (centre de la commune du livreur → commune
    // de livraison).
    final km = distanceKm(livreur?.commune, c.communeLivraison);
    final proximite = km == null
        ? null
        : (km == 0
              ? 'Dans votre commune'
              : '≈ ${_formaterKm(km)} de votre commune');

    return Card(
      // Bordure verte : on la distingue des courses déjà acceptées.
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.moyen),
        side: const BorderSide(color: AppColors.primaireFonce, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    c.nomClient,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Flexible(child: BadgeStatutCommande(statut: c.statut)),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            _Etape(
              icone: Icons.storefront,
              titre: 'Récupérer',
              texte: etal == null ? c.nomEtal : '${etal.nom} · ${etal.marche}',
              active: true,
            ),
            _Etape(
              icone: Icons.home,
              titre: 'Livrer',
              texte: [
                c.adresseLivraison ?? 'Adresse non précisée',
                if (c.communeLivraison != null)
                  '(${c.communeLivraison!.libelle})',
              ].join(' '),
              active: true,
            ),
            if (proximite != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  children: [
                    const Icon(
                      Icons.near_me,
                      size: 20,
                      color: AppColors.primaireFonce,
                    ),
                    const SizedBox(width: AppSpacing.s),
                    Expanded(
                      child: Text(
                        proximite,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaireFonce,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Text(
              'Frais de livraison : ${formaterPrix(c.fraisLivraison)}'
              '${c.moyenPaiement == MoyenPaiement.aLaLivraison ? ' · à encaisser : ${formaterPrix(c.total)}' : ''}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: AppSpacing.s),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _enCours ? null : _refuser,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.erreur,
                      side: const BorderSide(color: AppColors.erreur, width: 2),
                    ),
                    icon: const Icon(Icons.close),
                    label: const Text('Refuser'),
                  ),
                ),
                const SizedBox(width: AppSpacing.s),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _enCours ? null : _accepter,
                    // FittedBox : le libellé rétrécit sur un petit écran au
                    // lieu de déborder.
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add_task),
                          SizedBox(width: AppSpacing.s),
                          Text('Accepter cette livraison'),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
