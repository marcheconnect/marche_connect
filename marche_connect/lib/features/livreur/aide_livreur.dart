// =====================================================================
//  aide_livreur.dart : AIDE et SIGNALEMENT (livreur)
//
//   Aide
//   [ ⚠ Signaler un problème ]      ← envoyé à l'équipe Marché Connect
//   [ 📞 Appeler l'assistance ]     ← si un numéro est renseigné ci-dessous
//   Questions fréquentes
//    ▸ Comment je reçois les courses ?
//    ▸ Le client ne répond pas, que faire ?
//    ▸ …
// =====================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/design/mise_en_page.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_sizes.dart';
import '../auth/session_provider.dart';

/// ⚠ À REMPLIR : numéro de l'assistance Marché Connect, au format
/// international (ex. '+2250102030405'). Laissez vide pour masquer le bouton.
const String numeroAssistance = '';

const _typesProbleme = [
  'Client injoignable',
  'Adresse introuvable',
  'Commande incomplète ou abîmée',
  'Problème de paiement',
  'Problème avec l’application',
  'Autre',
];

class AideOnglet extends ConsumerWidget {
  const AideOnglet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textes = Theme.of(context).textTheme;

    return ListView(
      padding: Ecran.padding(context, maxWidth: 820),
      children: [
        FilledButton.icon(
          onPressed: () => _signaler(context, ref),
          icon: const Icon(Icons.report_problem_outlined),
          label: const Text('Signaler un problème'),
        ),
        if (numeroAssistance.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s),
          OutlinedButton.icon(
            onPressed: () =>
                launchUrl(Uri(scheme: 'tel', path: numeroAssistance)),
            icon: const Icon(Icons.call),
            label: const Text('Appeler l’assistance'),
          ),
        ],
        const SizedBox(height: AppSpacing.l),
        Text('Questions fréquentes', style: textes.titleLarge),
        const SizedBox(height: AppSpacing.s),
        const _Question(
          question: 'Comment je reçois les courses ?',
          reponse:
              'Passez « En ligne » dans l’onglet Courses. Vous voyez alors '
              'les courses disponibles de toutes les communes, de la plus '
              'proche à la plus éloignée. Une course peut aussi vous être '
              'proposée en priorité : vous recevez une notification 🔔.',
        ),
        const _Question(
          question: 'Que se passe-t-il si je refuse une course ?',
          reponse:
              'Le refus est enregistré, la course disparaît de votre liste et '
              'le commerçant est prévenu. Elle est proposée à un autre '
              'livreur. Le bouton « Annuler » du message permet de revenir '
              'en arrière.',
        ),
        const _Question(
          question: 'Le client ne répond pas, que faire ?',
          reponse:
              'Appelez-le avec le bouton « Client ». S’il reste injoignable, '
              'utilisez « Signaler un problème » : l’équipe Marché Connect '
              'vous répondra.',
        ),
        const _Question(
          question: 'Comment valider la remise de la commande ?',
          reponse:
              'Scannez le ticket QR du client avec le bouton « Scanner », ou '
              'saisissez son code à 6 chiffres avec « Code ». La commande '
              'passe alors « Livrée » et la livraison est comptée dans vos '
              'gains.',
        ),
        const _Question(
          question: 'Paiement à la livraison : que dois-je faire ?',
          reponse:
              'Encaissez le montant total indiqué sur la course. Vos gains '
              'sont les frais de livraison ; le reste doit être reversé. '
              'L’onglet Gains affiche les espèces encaissées.',
        ),
        const _Question(
          question: 'L’itinéraire ne marche pas.',
          reponse:
              'Vérifiez que le GPS du téléphone est activé et que '
              'l’application a le droit d’utiliser votre position. Si '
              'l’adresse du client est introuvable, appelez-le pour avoir un '
              'point de repère.',
        ),
      ],
    );
  }

  /// Fenêtre « Signaler un problème » : le message est enregistré pour
  /// l'équipe (collection « signalements »).
  Future<void> _signaler(BuildContext context, WidgetRef ref) async {
    final livreur = ref.read(sessionProvider);
    if (livreur == null) return;
    final messages = ScaffoldMessenger.of(context);

    var type = _typesProbleme.first;
    final message = TextEditingController();

    final envoyer = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, majDialogue) => AlertDialog(
          title: const Text('Signaler un problème'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: [
                    for (final t in _typesProbleme)
                      DropdownMenuItem(value: t, child: Text(t)),
                  ],
                  onChanged: (v) => majDialogue(() => type = v ?? type),
                ),
                const SizedBox(height: AppSpacing.s),
                TextField(
                  controller: message,
                  maxLines: 4,
                  maxLength: 400,
                  decoration: const InputDecoration(
                    labelText: 'Décrivez le problème',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Envoyer'),
            ),
          ],
        ),
      ),
    );

    final texte = message.text.trim();
    message.dispose();
    if (envoyer != true) return;
    if (texte.length < 5) {
      messages.showSnackBar(
        const SnackBar(content: Text('Décrivez le problème en quelques mots.')),
      );
      return;
    }

    try {
      await FirebaseFirestore.instance.collection('signalements').add({
        'auteurId': FirebaseAuth.instance.currentUser?.uid ?? livreur.id,
        'nomAuteur': livreur.nom,
        'role': 'livreur',
        'type': type,
        'message': texte,
        'commandeId': null,
        'creeLe': FieldValue.serverTimestamp(),
      });
      messages.showSnackBar(
        const SnackBar(
          content: Text('Signalement envoyé. Merci, nous revenons vers vous.'),
        ),
      );
    } catch (_) {
      messages.showSnackBar(
        const SnackBar(
          content: Text('Envoi impossible. Vérifiez votre connexion.'),
        ),
      );
    }
  }
}

class _Question extends StatelessWidget {
  const _Question({required this.question, required this.reponse});

  final String question;
  final String reponse;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(
          question,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(
          AppSpacing.m,
          0,
          AppSpacing.m,
          AppSpacing.m,
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            reponse,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.texteSecondaire,
            ),
          ),
        ],
      ),
    );
  }
}
