// =====================================================================
//  gains_historique.dart : MES GAINS et MON HISTORIQUE (livreur)
//
//   Mes gains
//   ┌ Aujourd'hui ┐ ┌ Cette semaine ┐ ┌ Ce mois ┐
//   │   2 500 F   │ │    12 000 F   │ │ 41 500 F │
//   │ 5 livraisons│ │ 24 livraisons │ │ 83 livr. │
//   Total · moyenne par livraison · espèces à reverser
//
//   Historique
//   N° 482 913 · Chez Tantie Awa → Cocody          + 500 F
//   12/10/2026 · Paiement : à la livraison
//
//  Gain = frais de livraison des commandes LIVRÉES (validées par le scan
//  du ticket QR). La date utilisée est celle de la commande.
// =====================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/design/mise_en_page.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_sizes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../auth/session_provider.dart';

/// Toutes mes livraisons terminées, EN DIRECT (les plus récentes d'abord).
final historiqueLivreurProvider = StreamProvider.autoDispose<List<Commande>>((
  ref,
) {
  final id = ref.watch(sessionProvider.select((u) => u?.id));
  if (id == null) return Stream.value(const []);

  return FirebaseFirestore.instance
      .collection('commandes')
      .where('livreurId', isEqualTo: id)
      .snapshots()
      .map((snapshot) {
        final liste = [
          for (final d in snapshot.docs)
            Commande.fromJson({...d.data(), 'id': d.id}),
        ].where((c) => c.statut == StatutCommande.livree).toList()
          ..sort((a, b) => b.creeLe.compareTo(a.creeLe));
        return liste;
      });
});

int _total(Iterable<Commande> liste) =>
    liste.fold(0, (somme, c) => somme + c.fraisLivraison);

// ---------------------------------------------------------------------
//  GAINS
// ---------------------------------------------------------------------
class GainsOnglet extends ConsumerWidget {
  const GainsOnglet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historique = ref.watch(historiqueLivreurProvider);

    return historique.when(
      loading: () => const Chargement(message: 'Calcul de vos gains…'),
      error: (_, _) => MessageErreur(
        onReessayer: () => ref.invalidate(historiqueLivreurProvider),
      ),
      data: (liste) {
        final maintenant = DateTime.now();
        final aujourdhui = DateTime(
          maintenant.year,
          maintenant.month,
          maintenant.day,
        );
        final debutSemaine = aujourdhui.subtract(
          Duration(days: aujourdhui.weekday - 1),
        );
        final debutMois = DateTime(maintenant.year, maintenant.month);

        final jour = liste.where((c) => !c.creeLe.isBefore(aujourdhui));
        final semaine = liste.where((c) => !c.creeLe.isBefore(debutSemaine));
        final mois = liste.where((c) => !c.creeLe.isBefore(debutMois));

        final especes = liste
            .where((c) => c.moyenPaiement == MoyenPaiement.aLaLivraison)
            .fold<int>(0, (somme, c) => somme + c.total);
        final moyenne = liste.isEmpty ? 0 : (_total(liste) / liste.length);

        return RefreshIndicator(
          onRefresh: () => ref.refresh(historiqueLivreurProvider.future),
          child: ListView(
            padding: Ecran.padding(context, maxWidth: 820),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _CarteGain(
                      titre: "Aujourd'hui",
                      gain: _total(jour),
                      nombre: jour.length,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s),
                  Expanded(
                    child: _CarteGain(
                      titre: 'Cette semaine',
                      gain: _total(semaine),
                      nombre: semaine.length,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s),
              Row(
                children: [
                  Expanded(
                    child: _CarteGain(
                      titre: 'Ce mois',
                      gain: _total(mois),
                      nombre: mois.length,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s),
                  Expanded(
                    child: _CarteGain(
                      titre: 'Total',
                      gain: _total(liste),
                      nombre: liste.length,
                      accent: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.m),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.trending_up),
                      title: const Text('Moyenne par livraison'),
                      trailing: Text(
                        formaterPrix(moyenne.round()),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.payments_outlined),
                      title: const Text('Espèces encaissées (à reverser)'),
                      subtitle: const Text(
                        'Total des commandes payées à la livraison.',
                      ),
                      trailing: Text(
                        formaterPrix(especes),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s),
              Text(
                'Vos gains sont les frais de livraison des commandes livrées '
                '(ticket QR validé).',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.texteSecondaire,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CarteGain extends StatelessWidget {
  const _CarteGain({
    required this.titre,
    required this.gain,
    required this.nombre,
    this.accent = false,
  });

  final String titre;
  final int gain;
  final int nombre;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    final couleurTexte = accent ? Colors.white : AppColors.texte;

    return Card(
      color: accent ? AppColors.primaireFonce : null,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titre,
              style: textes.bodyMedium?.copyWith(
                color: accent ? Colors.white70 : AppColors.texteSecondaire,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              formaterPrix(gain),
              style: textes.titleLarge?.copyWith(
                color: couleurTexte,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '$nombre livraison${nombre > 1 ? 's' : ''}',
              style: textes.bodySmall?.copyWith(
                color: accent ? Colors.white70 : AppColors.texteSecondaire,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  HISTORIQUE
// ---------------------------------------------------------------------
class HistoriqueOnglet extends ConsumerWidget {
  const HistoriqueOnglet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historique = ref.watch(historiqueLivreurProvider);

    return historique.when(
      loading: () => const Chargement(message: 'Chargement de l’historique…'),
      error: (_, _) => MessageErreur(
        onReessayer: () => ref.invalidate(historiqueLivreurProvider),
      ),
      data: (liste) => RefreshIndicator(
        onRefresh: () => ref.refresh(historiqueLivreurProvider.future),
        child: liste.isEmpty
            ? ListView(
                padding: Ecran.padding(context, maxWidth: 820),
                children: const [
                  EtatVide(
                    titre: 'Aucune livraison terminée',
                    message: 'Vos livraisons validées apparaîtront ici.',
                    icone: Icons.history,
                  ),
                ],
              )
            : ListView.separated(
                padding: Ecran.padding(context, maxWidth: 820),
                itemCount: liste.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.s),
                itemBuilder: (context, i) {
                  final c = liste[i];
                  return Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.check_circle,
                        color: AppColors.succes,
                      ),
                      title: Text(
                        'N° ${c.numeroFormate} · ${c.nomEtal}'
                        '${c.communeLivraison == null ? '' : ' → ${c.communeLivraison!.libelle}'}',
                      ),
                      subtitle: Text(
                        '${formaterDateCourte(c.creeLe)} · ${c.nomClient}',
                      ),
                      trailing: Text(
                        '+ ${formaterPrix(c.fraisLivraison)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaireFonce,
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
