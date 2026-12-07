// =====================================================================
//  app_theme.dart : le « style » global de l'application
//
//  Un ThemeData décrit l'apparence par défaut de TOUS les composants
//  Flutter : boutons, cartes, champs de saisie, barres, onglets…
//  Les écrans écrivent simplement `FilledButton(...)` : couleur, hauteur,
//  arrondi et police viennent d'ici. Changer le style d'un composant
//  = le changer UNE fois dans ce fichier.
//
//  Principes du design (version « pro ») :
//   - aplats propres, sans ombres lourdes ; cartes blanches à fine bordure ;
//   - un seul bouton PLEIN par écran pour l'action principale ;
//   - ORANGE = couleur principale (barres, boutons, sélections), texte
//     noir dessus ; VERT = couleur secondaire (validations, onglet choisi) ;
//   - coins arrondis réguliers (14 pour les boutons, 16 pour les cartes) ;
//   - gros boutons (54) et textes lisibles au soleil (UX-06).
// =====================================================================

import 'package:flutter/material.dart';

import 'package:google_fonts/google_fonts.dart';

import '../design/relief.dart';
import 'app_colors.dart';
import 'app_sizes.dart';

/// Police du site : Manrope (proche de celle d'empirique.ci), chargée depuis
/// Google Fonts. Activée par `main()` seulement : les tests restent sur la
/// police par défaut (ils n'ont pas Internet). Sans réseau, l'application
/// retombe toute seule sur la police du téléphone.
abstract final class AppPolice {
  static bool googleFonts = false;
}

abstract final class AppTheme {
  /// Thème clair (le seul pour le MVP : plus lisible en plein soleil).
  static ThemeData get clair {
    // -----------------------------------------------------------------
    // 1. Le jeu de couleurs : quel « rôle » joue chaque couleur.
    // -----------------------------------------------------------------
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primaire,
      onPrimary: AppColors.surPrimaire,
      primaryContainer: AppColors.primaireClair,
      onPrimaryContainer: AppColors.primaireFonce,
      secondary: AppColors.secondaire,
      onSecondary: AppColors.blancDrapeau,
      secondaryContainer: AppColors.secondaireClair,
      onSecondaryContainer: AppColors.secondaireFonce,
      error: AppColors.erreur,
      onError: AppColors.blancDrapeau,
      surface: AppColors.surface,
      onSurface: AppColors.texte,
      onSurfaceVariant: AppColors.texteSecondaire,
      surfaceContainerLowest: AppColors.surface,
      surfaceContainerLow: AppColors.fond,
      surfaceContainer: AppColors.surface,
      surfaceContainerHigh: AppColors.surfaceGrisee,
      outline: AppColors.bordure,
      outlineVariant: AppColors.bordure,
    );

    // -----------------------------------------------------------------
    // 2. Les textes : hiérarchie nette (titres gras, texte courant aéré).
    // -----------------------------------------------------------------
    const textThemeBase = TextTheme(
      // Gros titres serrés et gras (style empirique.ci).
      headlineMedium: TextStyle(
        fontSize: 30,
        height: 1.1,
        fontWeight: FontWeight.w800,
        letterSpacing: -1,
      ),
      headlineSmall: TextStyle(
        fontSize: 25,
        height: 1.15,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      titleSmall: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      bodyLarge: TextStyle(fontSize: 17, height: 1.5),
      bodyMedium: TextStyle(fontSize: 15, height: 1.5),
      bodySmall: TextStyle(fontSize: 13.5, height: 1.45),
      labelLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
      ),
      labelMedium: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    );

    // Police du site (Manrope) si activée, sinon police par défaut.
    final textTheme = AppPolice.googleFonts
        ? GoogleFonts.manropeTextTheme(textThemeBase)
        : textThemeBase;

    // ---------- Formes communes ----------
    final formeBouton = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.moyen),
    );
    final formeCarte = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.carte),
      side: const BorderSide(color: AppColors.lisereVerre, width: 1),
    );
    OutlineInputBorder bordureChamp(Color couleur, [double epaisseur = 1.2]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.moyen),
          borderSide: BorderSide(color: couleur, width: epaisseur),
        );

    // Bouton : toute la largeur, 54 de haut, pas d'ombre, texte gras.
    const tailleBouton = Size(double.infinity, AppSizes.hauteurBouton);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      // Transition « zoom » douce entre les écrans (au lieu d'un changement sec).
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final plateforme in TargetPlatform.values)
            plateforme: const ZoomPageTransitionsBuilder(),
        },
      ),
      textTheme: textTheme.apply(
        bodyColor: AppColors.texte,
        displayColor: AppColors.texte,
      ),
      // DESIGN « VERRE » : les écrans sont transparents, le fond décoratif
      // (core/design/fond_decoratif.dart) est posé sous chaque page.
      scaffoldBackgroundColor: Colors.transparent,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      splashFactory: InkSparkle.splashFactory,

      // ================= BARRE DU HAUT =================
      // Orange du drapeau, texte NOIR (lisible au soleil), sans ombre (la bande du drapeau
      // au-dessus fait la séparation).
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.primaire,
        foregroundColor: AppColors.surPrimaire,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: 60,
        titleSpacing: AppSpacing.m,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: AppColors.surPrimaire,
        ),
      ),

      // ================= ONGLETS (dans la barre orange) =================
      // Trait VERT sous l'onglet choisi : orange + vert = Côte d'Ivoire.
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.surPrimaire,
        // Onglet non choisi : même couleur foncée (6,6:1), mais texte plus fin.
        unselectedLabelColor: AppColors.surPrimaire,
        indicatorColor: AppColors.orangeDrapeau,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: Colors.transparent,
        labelStyle: textTheme.titleSmall?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: textTheme.titleSmall?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),

      // ================= BOUTON PLEIN (action principale) =================
      filledButtonTheme: FilledButtonThemeData(
        // RELIEF (core/design/relief.dart) : dégradé, reflet, ombre colorée,
        // s'enfonce quand on appuie. Le fond Material reste transparent.
        style: FilledButton.styleFrom(
          minimumSize: tailleBouton,
          shape: formeBouton,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
          textStyle: textTheme.labelLarge,
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: AppColors.surBouton,
          disabledForegroundColor: AppColors.texteDesactive,
          overlayColor: Colors.transparent,
        ).copyWith(backgroundBuilder: Relief.plein()),
      ),

      // ================= BOUTON À CONTOUR (action secondaire) =================
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: tailleBouton,
          shape: formeBouton,
          foregroundColor: AppColors.bouton,
          backgroundColor: Colors.transparent,
          overlayColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
          // Le contour est dessiné par Relief.contour (pas de double trait).
          side: BorderSide.none,
          textStyle: textTheme.labelLarge,
        ).copyWith(backgroundBuilder: Relief.contour()),
      ),

      // ================= BOUTON TEXTE (action discrète) =================
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.bouton,
          minimumSize: const Size(AppSizes.zoneTouchMin, AppSizes.zoneTouchMin),
          shape: formeBouton,
          textStyle: textTheme.titleSmall,
        ),
      ),

      // ================= BOUTON ROND FLOTTANT =================
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.bouton,
        foregroundColor: AppColors.surBouton,
        elevation: 2,
        highlightElevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.carte),
        ),
        extendedTextStyle: textTheme.labelLarge,
      ),

      // ================= CARTES =================
      // Blanches, fine bordure grise, sans ombre : net et moderne.
      // Cartes « verre léger » : blanc translucide + liseré blanc (le vrai
      // flou est réservé aux panneaux principaux, voir Verre).
      cardTheme: CardThemeData(
        color: AppColors.verreCarte,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: formeCarte,
      ),

      // ================= CHAMPS DE SAISIE =================
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.m,
          vertical: 16,
        ),
        border: bordureChamp(AppColors.bordureChamp),
        enabledBorder: bordureChamp(AppColors.bordureChamp),
        focusedBorder: bordureChamp(AppColors.primaireFonce, 2),
        errorBorder: bordureChamp(AppColors.erreur),
        focusedErrorBorder: bordureChamp(AppColors.erreur, 2),
        disabledBorder: bordureChamp(AppColors.surfaceGrisee),
        labelStyle: const TextStyle(
          fontSize: 15,
          color: AppColors.texteSecondaire,
        ),
        floatingLabelStyle: const TextStyle(
          color: AppColors.primaireFonce,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: const TextStyle(color: AppColors.texteDesactive),
        prefixIconColor: AppColors.texteSecondaire,
        suffixIconColor: AppColors.texteSecondaire,
        errorStyle: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
      ),

      // ================= PUCES (filtres, choix) =================
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.primaireClair,
        disabledColor: AppColors.surfaceGrisee,
        labelStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppColors.texte,
        ),
        secondaryLabelStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.primaireFonce,
        ),
        side: WidgetStateBorderSide.resolveWith(
          (etats) => BorderSide(
            color: etats.contains(WidgetState.selected)
                ? AppColors.primaireFonce
                : AppColors.bordureChamp,
            width: etats.contains(WidgetState.selected) ? 1.5 : 1,
          ),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pilule),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s,
          vertical: 10,
        ),
        showCheckmark: false,
        iconTheme: const IconThemeData(
          color: AppColors.primaireFonce,
          size: 18,
        ),
      ),

      // ================= CHOIX SEGMENTÉ (Retrait | Livraison) =================
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, 50)),
          textStyle: WidgetStatePropertyAll(textTheme.titleSmall),
          shape: WidgetStatePropertyAll(formeBouton),
          side: const WidgetStatePropertyAll(
            BorderSide(color: AppColors.bordureChamp),
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (etats) => etats.contains(WidgetState.selected)
                ? AppColors.bouton
                : AppColors.surface,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (etats) => etats.contains(WidgetState.selected)
                ? AppColors.surBouton
                : AppColors.texte,
          ),
        ),
      ),

      // ================= INTERRUPTEUR (Dispo / Épuisé) =================
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(AppColors.blancDrapeau),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        trackColor: WidgetStateProperty.resolveWith(
          (etats) => etats.contains(WidgetState.selected)
              ? AppColors.succes
              : AppColors.texteDesactive,
        ),
      ),

      // ================= BARRE DE NAVIGATION DU BAS =================
      navigationBarTheme: NavigationBarThemeData(
        // Transparent : la barre est posée dans un panneau de verre (BarreNavigationVerre).
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 72,
        indicatorColor: AppColors.primaireClair,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.moyen),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (etats) => IconThemeData(
            color: etats.contains(WidgetState.selected)
                ? AppColors.primaireFonce
                : AppColors.texteSecondaire,
            size: 26,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (etats) => TextStyle(
            fontSize: 13,
            fontWeight: etats.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: etats.contains(WidgetState.selected)
                ? AppColors.primaireFonce
                : AppColors.texteSecondaire,
          ),
        ),
      ),

      // ================= MENU LATÉRAL (back-office sur ordinateur) =================
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.primaireClair,
        selectedIconTheme: const IconThemeData(color: AppColors.primaireFonce),
        unselectedIconTheme: const IconThemeData(
          color: AppColors.texteSecondaire,
        ),
        selectedLabelTextStyle: const TextStyle(
          color: AppColors.primaireFonce,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: const TextStyle(
          color: AppColors.texteSecondaire,
        ),
      ),

      // ================= PASTILLES (nombre sur une icône) =================
      badgeTheme: const BadgeThemeData(
        backgroundColor: AppColors.orangeDrapeau,
        textColor: AppColors.surAccent,
        textStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
      ),

      // ================= FENÊTRES ET FEUILLES =================
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.verreFenetre,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.grand),
        ),
        titleTextStyle: textTheme.titleLarge?.copyWith(color: AppColors.texte),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.texte,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.verreFenetre,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.bordure,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.grand),
          ),
        ),
      ),

      // ================= MESSAGES EN BAS D'ÉCRAN =================
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.texte,
        actionTextColor: AppColors.primaire,
        contentTextStyle: const TextStyle(
          fontSize: 15,
          color: AppColors.blancDrapeau,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.moyen),
        ),
      ),

      // ================= DIVERS =================
      dividerTheme: const DividerThemeData(
        color: AppColors.bordure,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.primaireFonce,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primaireFonce,
      ),
      iconTheme: const IconThemeData(color: AppColors.texte),
      expansionTileTheme: const ExpansionTileThemeData(
        shape: Border(),
        collapsedShape: Border(),
        iconColor: AppColors.primaireFonce,
      ),
    );
  }

  // -------------------------------------------------------------------
  //  Styles de boutons particuliers (à passer dans `style:`)
  // -------------------------------------------------------------------

  /// Bouton d'ACHAT (« Voir le panier », « Continuer », « Payer 1 500 F ») :
  /// vert comme tous les boutons, texte blanc, et un peu plus de relief
  /// (ombre) pour bien le repérer en bas de l'écran.
  static ButtonStyle get boutonAchat => ButtonStyle(
    backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
    shadowColor: const WidgetStatePropertyAll(Colors.transparent),
    foregroundColor: WidgetStateProperty.resolveWith(
      (etats) => etats.contains(WidgetState.disabled)
          ? AppColors.texteDesactive
          : AppColors.surBouton,
    ),
    iconColor: WidgetStateProperty.resolveWith(
      (etats) => etats.contains(WidgetState.disabled)
          ? AppColors.texteDesactive
          : AppColors.surBouton,
    ),
    elevation: const WidgetStatePropertyAll(0),
    backgroundBuilder: Relief.plein(),
  );

  /// Bouton ROUGE en relief : action destructrice (refuser une commande…).
  static ButtonStyle get boutonDanger =>
      FilledButton.styleFrom(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.blancDrapeau,
      ).copyWith(
        backgroundBuilder: Relief.plein(
          couleur: AppColors.erreur,
          couleurAppuyee: const Color(0xFF9E1F1F),
        ),
      );

  /// Bouton ROND (icône seule) en relief, vert.
  static ButtonStyle boutonIcone({Size? taille}) =>
      IconButton.styleFrom(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.surBouton,
        overlayColor: Colors.transparent,
        minimumSize: taille,
      ).copyWith(
        backgroundBuilder: Relief.plein(
          rayon: BorderRadius.circular(AppRadius.pilule),
        ),
      );
}

