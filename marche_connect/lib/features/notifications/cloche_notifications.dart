// =====================================================================
//  cloche_notifications.dart : LA CLOCHE 🔔 (barre du haut)
//
//   🔔③  ← nombre de notifications non lues
//
//  Touchée, elle ouvre la liste :
//   ┌ Notifications                  [Tout marquer lu] ┐
//   │ ● Livraison refusée                  il y a 2 min │
//   │   Livraison N° 482 913 refusée par Koffi…         │
//   │   Nouvelle commande                  il y a 1 h   │
//   └────────────────────────────────────────────────────┘
// =====================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_sizes.dart';
import '../../core/utils/formatters.dart';
import '../../data/repositories/notifications_service.dart';
import '../auth/session_provider.dart';

/// Mes notifications, en direct.
final notificationsProvider = StreamProvider.autoDispose<List<Notif>>((ref) {
  final id = ref.watch(sessionProvider.select((u) => u?.id));
  if (id == null) return Stream.value(const <Notif>[]);
  return NotificationsService.enDirect(id);
});

/// Nombre de notifications non lues.
final nbNonLuesProvider = Provider.autoDispose<int>((ref) {
  final liste = ref.watch(notificationsProvider).value ?? const <Notif>[];
  return liste.where((n) => !n.lu).length;
});

class Cloche extends ConsumerWidget {
  const Cloche({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nb = ref.watch(nbNonLuesProvider);

    return IconButton(
      tooltip: 'Notifications',
      icon: Badge(
        isLabelVisible: nb > 0,
        label: Text(nb > 9 ? '9+' : '$nb'),
        child: const Icon(Icons.notifications_outlined),
      ),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (_) => const _FeuilleNotifications(),
      ),
    );
  }
}

IconData _icone(String type) => switch (type) {
  'nouvelle_commande' => Icons.shopping_basket,
  'refus_livraison' => Icons.block,
  'livraison_acceptee' => Icons.delivery_dining,
  'commande_en_route' => Icons.local_shipping,
  'commande_livree' => Icons.check_circle,
  'course_proposee' => Icons.bolt,
  'aucun_livreur' => Icons.person_off,
  _ => Icons.notifications,
};

class _FeuilleNotifications extends ConsumerWidget {
  const _FeuilleNotifications();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textes = Theme.of(context).textTheme;
    final notifications = ref.watch(notificationsProvider);
    final hauteur = MediaQuery.sizeOf(context).height * 0.72;

    return SizedBox(
      height: hauteur,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
            child: Row(
              children: [
                Expanded(
                  child: Text('Notifications', style: textes.titleLarge),
                ),
                TextButton(
                  onPressed: () => NotificationsService.toutMarquerLu(
                    notifications.value ?? const <Notif>[],
                  ),
                  child: const Text('Tout marquer lu'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: notifications.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const Center(
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.l),
                  child: Text(
                    'Impossible de charger les notifications. '
                    'Vérifiez votre connexion.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              data: (liste) => liste.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(AppSpacing.l),
                        child: Text(
                          'Aucune notification pour le moment.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.separated(
                      itemCount: liste.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final n = liste[i];
                        return ListTile(
                          tileColor: n.lu ? null : AppColors.primaireClair,
                          leading: Icon(
                            _icone(n.type),
                            color: AppColors.primaireFonce,
                          ),
                          title: Text(
                            n.titre,
                            style: TextStyle(
                              fontWeight: n.lu
                                  ? FontWeight.w500
                                  : FontWeight.w800,
                            ),
                          ),
                          subtitle: Text(n.message),
                          trailing: Text(
                            formaterDepuis(n.creeLe),
                            style: textes.bodySmall?.copyWith(
                              color: AppColors.texteSecondaire,
                            ),
                          ),
                          onTap: () => NotificationsService.marquerLue(n.id),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
