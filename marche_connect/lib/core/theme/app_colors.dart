// Palette officielle MARCHÉ_CONNECT — identité ivoirienne premium.
import 'package:flutter/material.dart';

abstract final class AppColors {
  // Drapeau ivoirien
  static const Color orangeDrapeau = Color(0xFFF77F00);
  static const Color blancDrapeau = Color(0xFFFFFFFF);
  static const Color vertDrapeau = Color(0xFF009A44);

  // Identité de marque
  static const Color primaire = Color(0xFF063B25);
  static const Color surPrimaire = blancDrapeau;
  static const Color primaireFonce = Color(0xFF032819);
  static const Color primaireAppuye = Color(0xFF0B5635);
  static const Color primaireClair = Color(0xFFE2F1E8);

  // Accent ivoirien orange et finition dorée
  static const Color accent = orangeDrapeau;
  static const Color surAccent = Color(0xFF211707);
  static const Color accentClair = Color(0xFFFFF0DD);
  static const Color or = Color(0xFFD8A72E);

  // Vert secondaire (assez foncé pour un texte blanc lisible dessus)
  static const Color secondaire = Color(0xFF00753A);
  static const Color secondaireFonce = Color(0xFF064526);
  static const Color secondaireClair = Color(0xFFE8F5EC);

  // Boutons
  static const Color bouton = Color(0xFF0B6B3A);
  static const Color boutonAppuye = Color(0xFF084D2C);
  static const Color surBouton = blancDrapeau;

  // Fonds généraux clairs
  static const Color fond = Color(0xFFF5F2E8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color verreCarte = Color(0xFFFDFCF8);
  static const Color verreFenetre = Color(0xFFFFFFFF);
  static const Color lisereVerre = Color(0xFFE2E6DD);
  static const Color surfaceGrisee = Color(0xFFEAEDE6);

  // Textes
  static const Color texte = Color(0xFF17251D);
  static const Color texteSecondaire = Color(0xFF526458);
  static const Color texteDesactive = Color(0xFF737F76);

  // Bordures
  static const Color bordure = Color(0xFFDDE4DC);
  static const Color bordureChamp = Color(0xFF78877C);

  // États
  static const Color succes = Color(0xFF167A3D);
  static const Color succesClair = Color(0xFFE3F5EA);
  static const Color erreur = Color(0xFFC62828);
  static const Color erreurClair = Color(0xFFFDECEC);
  static const Color attente = Color(0xFF925600);
  static const Color attenteClair = Color(0xFFFFF3E0);
}
