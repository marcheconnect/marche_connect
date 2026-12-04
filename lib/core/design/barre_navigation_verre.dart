// =====================================================================
// barre_navigation_verre.dart — barre basse vert profond MARCHE_CONNECT
// =====================================================================

import 'package:flutter/material.dart';

import '../theme/app_sizes.dart';

class BarreNavigationVerre extends StatelessWidget {
  const BarreNavigationVerre({super.key, required this.barre});

  final NavigationBar barre;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: AppSpacing.s),
      child: Container(
        margin: const EdgeInsets.fromLTRB(
          AppSpacing.m,
          AppSpacing.xs,
          AppSpacing.m,
          0,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.grand),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF00351E), Color(0xFF001F12)],
          ),
          border: Border.all(color: const Color(0xFF16834B), width: 1),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF001A0E).withValues(alpha: 0.28),
              blurRadius: 16,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Theme(
          data: theme.copyWith(
            navigationBarTheme: NavigationBarThemeData(
              backgroundColor: Colors.transparent,
              indicatorColor: Colors.transparent,
              elevation: 0,
              labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((states) {
                final selected = states.contains(WidgetState.selected);
                return TextStyle(
                  color: selected ? const Color(0xFFFFB52E) : Colors.white,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                );
              }),
              iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>((states) {
                final selected = states.contains(WidgetState.selected);
                return IconThemeData(
                  color: selected ? const Color(0xFFFFB52E) : Colors.white,
                  size: 25,
                );
              }),
            ),
          ),
          child: MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: barre,
          ),
        ),
      ),
    );
  }
}
