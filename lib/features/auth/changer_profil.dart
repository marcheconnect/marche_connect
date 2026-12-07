// =====================================================================
//  changer_profil.dart : BOUTONS DE PROFIL (barre du haut)
//
//  Ce widget se place dans la barre du haut de chaque espace. Il affiche :
//
//   VISITEUR (pas de compte)      → rien
//   COMPTE AVEC 1 SEUL PROFIL     → 🔔 Notifications  +  ⚙ Paramètres
//   COMPTE AVEC 2 PROFILS OU PLUS → 🔔  +  ⇄ Changer de profil  +  ⚙
//
//  - ⚙ ouvre la page Paramètres, où l'on CRÉE un autre profil.
//  - ⇄ ouvre la liste des profils déjà créés, pour passer de l'un à
//    l'autre en un clic.
//  - Le profil actif est enregistré sur le serveur (champ « role »), donc
//    toutes les vérifications de droits existantes continuent de marcher.
//  - Un administrateur n'a pas ces boutons.
// =====================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/redirection.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_sizes.dart';
import '../../data/models/models.dart';
import '../notifications/cloche_notifications.dart';
import 'parametres_screen.dart';
import 'session_provider.dart';

// ---------------------------------------------------------------------
//  Les boutons de la barre du haut
// ---------------------------------------------------------------------
class BoutonChangerProfil extends ConsumerWidget {
  const BoutonChangerProfil({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final utilisateur = ref.watch(sessionProvider);

    // Visiteur ou administrateur : aucun bouton.
    if (utilisateur == null || utilisateur.role == Role.admin) {
      return const SizedBox.shrink();
    }

    // Le bouton ⇄ n'apparaît qu'avec au moins 2 profils créés.
    final plusieursProfils = utilisateur.profils.length >= 2;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Cloche des notifications (avec le nombre de non lues).
        const Cloche(),
        if (plusieursProfils)
          IconButton(
            tooltip: 'Changer de profil',
            icon: const Icon(Icons.swap_horiz),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              showDragHandle: true,
              isScrollControlled: true,
              builder: (_) => const _FeuilleProfils(),
            ),
          ),
        IconButton(
          tooltip: 'Paramètres',
          icon: const Icon(Icons.settings),
          onPressed: () => Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute<void>(builder: (_) => const ParametresScreen()),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------
//  La feuille qui liste les profils DÉJÀ CRÉÉS
// ---------------------------------------------------------------------
class _FeuilleProfils extends ConsumerStatefulWidget {
  const _FeuilleProfils();

  @override
  ConsumerState<_FeuilleProfils> createState() => _FeuilleProfilsState();
}

class _FeuilleProfilsState extends ConsumerState<_FeuilleProfils> {
  Role? _enCours;
  String? _erreur;

  Future<void> _choisir(Role cible, Utilisateur u) async {
    if (_enCours != null) return;
    if (cible == u.role) {
      Navigator.of(context).pop();
      return;
    }

    final routeur = GoRouter.of(context);
    final navigateur = Navigator.of(context);
    final messages = ScaffoldMessenger.of(context);

    setState(() {
      _enCours = cible;
      _erreur = null;
    });
    final erreur = await changerDeProfil(ref, cible);

    if (erreur != null) {
      if (mounted) {
        setState(() {
          _enCours = null;
          _erreur = erreur;
        });
      }
      return;
    }

    // Réussi : on ferme la feuille et on va à l'accueil du nouveau profil.
    if (mounted) navigateur.pop();
    routeur.go(accueilDuRole(cible));
    messages.showSnackBar(
      SnackBar(
        content: Text('Vous êtes maintenant en profil ${cible.libelle}.'),
      ),
    );
  }

  /// Ferme la feuille et ouvre la page Paramètres (pour créer un profil).
  void _ouvrirParametres() {
    final navigateur = Navigator.of(context, rootNavigator: true);
    Navigator.of(context).pop();
    navigateur.push(
      MaterialPageRoute<void>(builder: (_) => const ParametresScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = ref.watch(sessionProvider);
    if (u == null) return const SizedBox.shrink();
    final textes = Theme.of(context).textTheme;

    final crees = profilsChangeables.where(u.profils.contains).toList();
    final reste = profilsChangeables.length - crees.length;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.m,
          0,
          AppSpacing.m,
          AppSpacing.m,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Changer de profil', style: textes.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Vous utilisez actuellement le profil ${u.role.libelle}.',
              style: textes.bodyMedium?.copyWith(
                color: AppColors.texteSecondaire,
              ),
            ),
            const SizedBox(height: AppSpacing.m),
            if (_enCours != null)
              const Padding(
                padding: EdgeInsets.only(bottom: AppSpacing.s),
                child: LinearProgressIndicator(),
              ),
            for (final p in crees) ...[
              TuileProfil(
                profil: p,
                sousTitre: descriptionProfil(p, u),
                etat: p == u.role ? EtatTuile.actuel : EtatTuile.utilisable,
                chargement: _enCours == p,
                actif: _enCours == null,
                onTap: () => _choisir(p, u),
              ),
              const SizedBox(height: AppSpacing.s),
            ],
            if (_erreur != null)
              Text(
                _erreur!,
                style: textes.bodyMedium?.copyWith(color: AppColors.erreur),
              ),
            if (reste > 0)
              TextButton.icon(
                onPressed: _ouvrirParametres,
                icon: const Icon(Icons.add),
                label: const Text('Créer un autre profil'),
              ),
          ],
        ),
      ),
    );
  }
}
