// =====================================================================
//  parametres_screen.dart : PARAMÈTRES DU COMPTE + PROFILS
//
//   ┌ Paramètres ─────────────────────────────────┐
//   │ (A) Awa Traoré                               │
//   │     awa@mail.com · Cocody                    │
//   │                                              │
//   │ Mes profils (2)                              │
//   │ 🛍 Client       ✓ profil actuel              │
//   │ 🏪 Commerçant                          ›     │
//   │                                              │
//   │ Créer un autre profil                        │
//   │ 🛵 Livreur                          [Créer]  │
//   │                                              │
//   │ [ Se déconnecter ]                           │
//   └──────────────────────────────────────────────┘
//
//  RÈGLES :
//   - Un visiteur n'a ni paramètres ni profil : il peut seulement
//     consulter l'appli. Il crée un compte quand il veut commander.
//   - Un compte = UNE adresse e-mail, avec 1, 2 ou 3 profils :
//     client, commerçant, livreur.
//   - Le bouton ⇄ (changer de profil) n'apparaît qu'à partir de
//     2 profils créés. On en crée un nouveau ICI.
//   - Un administrateur n'a pas de profils multiples.
// =====================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/design/mise_en_page.dart';
import '../../core/router/redirection.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_sizes.dart';
import '../../data/models/models.dart';
import '../livreur/statut_livreur.dart';
import 'session_provider.dart';

/// Les profils qu'une personne peut créer elle-même.
const profilsChangeables = [Role.client, Role.commercant, Role.livreur];

IconData iconeProfil(Role r) => switch (r) {
  Role.client => Icons.shopping_bag_outlined,
  Role.commercant => Icons.storefront,
  Role.livreur => Icons.delivery_dining,
  Role.admin => Icons.admin_panel_settings,
};

String descriptionProfil(Role r, Utilisateur u) => switch (r) {
  Role.client => 'Acheter auprès des étals des marchés',
  Role.commercant =>
    u.etalId == null
        ? 'Créer mon étal et vendre mes produits'
        : 'Gérer mon étal et mes commandes',
  Role.livreur => 'Livrer des commandes près de chez moi',
  Role.admin => 'Administration',
};

// ---------------------------------------------------------------------
//  Créer un profil / passer d'un profil à un autre
// ---------------------------------------------------------------------

/// Passe le compte sur le profil [cible].
///  - [creer] = false : le profil doit déjà exister sur le compte.
///  - [creer] = true  : on CRÉE d'abord le profil, puis on y passe.
/// Renvoie null si tout va bien, sinon le message d'erreur à afficher.
Future<String?> changerDeProfil(
  WidgetRef ref,
  Role cible, {
  bool creer = false,
}) async {
  final utilisateur = ref.read(sessionProvider);
  if (utilisateur == null) return 'Connectez-vous d’abord.';

  if (!profilsChangeables.contains(cible) ||
      !profilsChangeables.contains(utilisateur.role)) {
    return 'Ce changement de profil n’est pas possible.';
  }
  if (cible == utilisateur.role) return null;
  if (!creer && !utilisateur.profils.contains(cible)) {
    return 'Ce profil n’existe pas encore. Créez-le dans les paramètres.';
  }
  if (cible == Role.livreur && utilisateur.commune == null) {
    return 'Choisissez d’abord votre commune pour devenir livreur.';
  }

  final profils = {...utilisateur.profils, cible};

  // Un livreur qui quitte son profil ne doit plus recevoir de courses :
  // on le passe HORS LIGNE avant de changer (il faut encore être « livreur »
  // pour que le serveur l'accepte).
  if (utilisateur.role == Role.livreur && cible != Role.livreur) {
    await StatutLivreurService.mettreHorsLigne();
  }

  try {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid != utilisateur.id) {
      return 'Session expirée. Reconnectez-vous.';
    }

    // On enregistre le profil actif ET la liste des profils créés.
    await FirebaseFirestore.instance
        .collection('utilisateurs')
        .doc(uid)
        .update({
          'role': cible.name,
          'roles': [for (final r in profils) r.name],
        });
  } catch (e) {
    // On lit le texte de l'erreur : pas besoin d'importer d'autre paquet.
    final texte = e.toString();
    if (texte.contains('permission-denied')) {
      return 'Changement refusé par le serveur : les règles de sécurité '
          'Firestore doivent autoriser ce changement.';
    }
    if (texte.contains('network') || texte.contains('unavailable')) {
      return 'Changement impossible. Vérifiez votre connexion.';
    }
    return 'Changement impossible. Réessayez.';
  }

  // Le serveur a accepté : on met à jour la session (l'appli bascule).
  ref
      .read(sessionProvider.notifier)
      .connecter(utilisateur.copyWith(role: cible, roles: profils));
  return null;
}

// ---------------------------------------------------------------------
//  Une ligne « profil » (utilisée ici et dans la feuille ⇄)
// ---------------------------------------------------------------------
enum EtatTuile { actuel, utilisable, aCreer }

class TuileProfil extends StatelessWidget {
  const TuileProfil({
    super.key,
    required this.profil,
    required this.sousTitre,
    required this.etat,
    required this.onTap,
    this.chargement = false,
    this.actif = true,
  });

  final Role profil;
  final String sousTitre;
  final EtatTuile etat;
  final VoidCallback onTap;
  final bool chargement;
  final bool actif;

  @override
  Widget build(BuildContext context) {
    final actuel = etat == EtatTuile.actuel;

    return ListTile(
      enabled: actif,
      selected: actuel,
      selectedTileColor: AppColors.primaireClair,
      selectedColor: AppColors.primaireFonce,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.moyen),
        side: BorderSide(
          color: actuel ? AppColors.primaireFonce : AppColors.texteSecondaire,
          width: actuel ? 2 : 0.5,
        ),
      ),
      leading: Icon(iconeProfil(profil), size: 32),
      title: Text(
        profil.libelle,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(sousTitre),
      trailing: chargement
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : switch (etat) {
              EtatTuile.actuel => const Icon(
                Icons.check_circle,
                color: AppColors.primaireFonce,
              ),
              EtatTuile.utilisable => const Icon(Icons.chevron_right),
              EtatTuile.aCreer => const Text(
                'Créer',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.bouton,
                ),
              ),
            },
      onTap: onTap,
    );
  }
}

// ---------------------------------------------------------------------
//  La page Paramètres
// ---------------------------------------------------------------------
class ParametresScreen extends ConsumerStatefulWidget {
  const ParametresScreen({super.key});

  @override
  ConsumerState<ParametresScreen> createState() => _ParametresScreenState();
}

class _ParametresScreenState extends ConsumerState<ParametresScreen> {
  Role? _enCours;
  String? _erreur;

  String _textePourCreer(Role r) => switch (r) {
    Role.commercant =>
      'Un profil Commerçant sera créé sur votre compte. '
          'Vous pourrez ensuite créer votre étal.',
    Role.livreur =>
      'Un profil Livreur sera créé sur votre compte. '
          'Vous pourrez accepter des livraisons.',
    _ => 'Un profil ${r.libelle} sera créé sur votre compte.',
  };

  Future<void> _agir(Role cible, {required bool creer}) async {
    if (_enCours != null) return;
    final u = ref.read(sessionProvider);
    if (u == null) return;
    if (!creer && cible == u.role) return; // déjà sur ce profil

    // Création d'un profil : on demande confirmation.
    if (creer) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Créer le profil ${cible.libelle} ?'),
          content: Text(_textePourCreer(cible)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Créer'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }

    final routeur = GoRouter.of(context);
    final navigateur = Navigator.of(context);
    final messages = ScaffoldMessenger.of(context);

    setState(() {
      _enCours = cible;
      _erreur = null;
    });
    final erreur = await changerDeProfil(ref, cible, creer: creer);

    if (erreur != null) {
      if (mounted) {
        setState(() {
          _enCours = null;
          _erreur = erreur;
        });
      }
      return;
    }

    // Réussi : on ferme les paramètres et on va à l'accueil du profil.
    if (mounted) navigateur.pop();
    routeur.go(accueilDuRole(cible));
    messages.showSnackBar(
      SnackBar(
        content: Text(
          creer
              ? 'Profil ${cible.libelle} créé. Vous êtes maintenant en '
                    'profil ${cible.libelle}.'
              : 'Vous êtes maintenant en profil ${cible.libelle}.',
        ),
      ),
    );
  }

  void _deconnecter() {
    final session = ref.read(sessionProvider.notifier);
    Navigator.of(context).pop();
    session.deconnecter();
  }

  @override
  Widget build(BuildContext context) {
    final u = ref.watch(sessionProvider);
    final textes = Theme.of(context).textTheme;

    if (u == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Paramètres')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.l),
            child: Text(
              'Connectez-vous pour accéder à vos paramètres.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final admin = u.role == Role.admin;
    final crees = profilsChangeables.where(u.profils.contains).toList();
    final manquants = profilsChangeables
        .where((p) => !u.profils.contains(p))
        .toList();
    final secondaire = textes.bodyMedium?.copyWith(
      color: AppColors.texteSecondaire,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: ListView(
        padding: Ecran.padding(context, maxWidth: 700),
        children: [
          // ---------- Mon compte ----------
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppColors.primaireClair,
                foregroundColor: AppColors.primaireFonce,
                child: Text(
                  u.nom.isEmpty ? '?' : u.nom.substring(0, 1).toUpperCase(),
                ),
              ),
              title: Text(
                u.nom,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                [
                  if ((u.email ?? '').isNotEmpty) u.email!,
                  if (u.commune != null) u.commune!.libelle,
                ].join(' · '),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.l),

          if (!admin) ...[
            // ---------- Mes profils ----------
            Text('Mes profils (${crees.length})', style: textes.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              crees.length >= 2
                  ? 'Touchez un profil pour y passer. Vous pouvez aussi '
                        'utiliser le bouton ⇄ en haut de l’écran.'
                  : 'Vous n’avez qu’un profil. Créez-en un deuxième '
                        'ci-dessous pour pouvoir passer de l’un à l’autre.',
              style: secondaire,
            ),
            const SizedBox(height: AppSpacing.s),
            for (final p in crees) ...[
              TuileProfil(
                profil: p,
                sousTitre: descriptionProfil(p, u),
                etat: p == u.role ? EtatTuile.actuel : EtatTuile.utilisable,
                chargement: _enCours == p,
                actif: _enCours == null,
                onTap: () => _agir(p, creer: false),
              ),
              const SizedBox(height: AppSpacing.s),
            ],

            // ---------- Créer un autre profil ----------
            const SizedBox(height: AppSpacing.m),
            Text('Créer un autre profil', style: textes.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              manquants.isEmpty
                  ? 'Vous avez déjà créé tous les profils.'
                  : 'Même compte, même adresse e-mail : vous ajoutez '
                        'simplement un profil.',
              style: secondaire,
            ),
            const SizedBox(height: AppSpacing.s),
            for (final p in manquants) ...[
              TuileProfil(
                profil: p,
                sousTitre: descriptionProfil(p, u),
                etat: EtatTuile.aCreer,
                chargement: _enCours == p,
                actif: _enCours == null,
                onTap: () => _agir(p, creer: true),
              ),
              const SizedBox(height: AppSpacing.s),
            ],
            if (_erreur != null) ...[
              const SizedBox(height: AppSpacing.s),
              Text(
                _erreur!,
                style: textes.bodyMedium?.copyWith(color: AppColors.erreur),
              ),
            ],
          ],

          // ---------- Déconnexion ----------
          const SizedBox(height: AppSpacing.l),
          OutlinedButton.icon(
            onPressed: _deconnecter,
            icon: const Icon(Icons.logout),
            label: const Text('Se déconnecter'),
          ),
          const SizedBox(height: AppSpacing.l),
        ],
      ),
    );
  }
}
