
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/redirection.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_sizes.dart';
import '../../core/widgets/identite.dart';
import '../../data/models/models.dart';
import '../legal/lien_confidentialite.dart';
import 'connexion_controller.dart';
import 'session_provider.dart';

class ConnexionScreen extends ConsumerStatefulWidget {
  const ConnexionScreen({super.key, this.modeInscription = false});

  final bool modeInscription;

  @override
  ConsumerState<ConnexionScreen> createState() => _ConnexionScreenState();
}

class _ConnexionScreenState extends ConsumerState<ConnexionScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nomController = TextEditingController();
  final _emailController = TextEditingController();
  final _motDePasseController = TextEditingController();
  final _confirmationController = TextEditingController();

  Role _role = Role.client;
  Commune? _commune;
  bool _masquerMotDePasse = true;
  bool _masquerConfirmation = true;

  @override
  void dispose() {
    _nomController.dispose();
    _emailController.dispose();
    _motDePasseController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    if (!_formKey.currentState!.validate()) return;

    final controleur = ref.read(connexionControllerProvider.notifier);

    bool succes;

    if (widget.modeInscription) {
      succes = await controleur.inscrire(
        nom: _nomController.text.trim(),
        email: _emailController.text.trim(),
        motDePasse: _motDePasseController.text,
        role: _role,
        commune: _commune,
      );
    } else {
      succes = await controleur.connecter(
        email: _emailController.text.trim(),
        motDePasse: _motDePasseController.text,
      );
    }

    if (!mounted || !succes) return;

    final utilisateur = ref.read(sessionProvider);
    if (utilisateur != null) {
      final retour =
          GoRouterState.of(context).uri.queryParameters['retour'];
      context.go(destinationApresConnexion(utilisateur, retour));
    }
  }

  @override
  Widget build(BuildContext context) {
    final etat = ref.watch(connexionControllerProvider);
    final textes = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.modeInscription ? 'Créer un compte' : 'Connexion',
        ),
        leading: IconButton(
          tooltip: 'Retour aux étals',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(Routes.etals),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.l),
                children: [
                  const Center(child: LogoMarcheConnect(taille: 52)),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    widget.modeInscription
                        ? 'Rejoignez MarchéConnect et profitez de votre marché en ligne.'
                        : 'Connectez-vous à votre compte MarchéConnect.',
                    style: textes.bodyMedium?.copyWith(
                      color: AppColors.texteSecondaire,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.l),

                  if (etat.erreur != null) ...[
                    _BandeauErreur(message: etat.erreur!),
                    const SizedBox(height: AppSpacing.m),
                  ],

                  if (widget.modeInscription) ...[
                    _champ(
                      controller: _nomController,
                      etiquette: 'Nom complet',
                      icone: Icons.person_outline,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Entrez votre nom.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.m),
                  ],

                  _champ(
                    controller: _emailController,
                    etiquette: 'Adresse e-mail',
                    icone: Icons.email_outlined,
                    clavier: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Entrez votre adresse e-mail.';
                      }
                      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                          .hasMatch(value.trim())) {
                        return 'Adresse e-mail invalide.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.m),

                  _champ(
                    controller: _motDePasseController,
                    etiquette: 'Mot de passe',
                    icone: Icons.lock_outline,
                    masquer: _masquerMotDePasse,
                    suffixe: IconButton(
                      onPressed: () {
                        setState(() {
                          _masquerMotDePasse = !_masquerMotDePasse;
                        });
                      },
                      icon: Icon(
                        _masquerMotDePasse
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Entrez votre mot de passe.';
                      }
                      if (value.length < 6) {
                        return '6 caractères minimum.';
                      }
                      return null;
                    },
                  ),

                  if (widget.modeInscription) ...[
                    const SizedBox(height: AppSpacing.m),
                    _champ(
                      controller: _confirmationController,
                      etiquette: 'Confirmer le mot de passe',
                      icone: Icons.lock_reset_outlined,
                      masquer: _masquerConfirmation,
                      suffixe: IconButton(
                        onPressed: () {
                          setState(() {
                            _masquerConfirmation =
                                !_masquerConfirmation;
                          });
                        },
                        icon: Icon(
                          _masquerConfirmation
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Confirmez votre mot de passe.';
                        }
                        if (value != _motDePasseController.text) {
                          return 'Les mots de passe ne correspondent pas.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.m),

                    DropdownButtonFormField<Role>(
                      value: _role,
                      decoration: const InputDecoration(
                        labelText: 'Type de compte',
                        prefixIcon: Icon(Icons.badge_outlined),
                        border: OutlineInputBorder(),
                      ),
                     items: const [
  DropdownMenuItem(
    value: Role.client,
    child: Text('Client'),
  ),
  DropdownMenuItem(
    value: Role.commercant,
    child: Text('Commerçant'),
  ),
  DropdownMenuItem(
    value: Role.livreur,
    child: Text('Livreur'),
  ),
],
                      onChanged: etat.enCours
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() => _role = value);
                              }
                            },
                    ),
                    const SizedBox(height: AppSpacing.m),

                    DropdownButtonFormField<Commune>(
                      value: _commune,
                      decoration: const InputDecoration(
                        labelText: 'Commune',
                        prefixIcon: Icon(Icons.location_on_outlined),
                        border: OutlineInputBorder(),
                      ),
                      items: Commune.values.map((commune) {
                        return DropdownMenuItem(
                          value: commune,
                          child: Text(commune.libelle),
                        );
                      }).toList(),
                      onChanged: etat.enCours
                          ? null
                          : (value) {
                              setState(() => _commune = value);
                            },
                      validator: (value) {
                        if (value == null) {
                          return 'Sélectionnez votre commune.';
                        }
                        return null;
                      },
                    ),
                  ],

                  const SizedBox(height: AppSpacing.l),

                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: etat.enCours ? null : _valider,
                      child: etat.enCours
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              widget.modeInscription
                                  ? 'Créer mon compte'
                                  : 'Se connecter',
                            ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.s),

                  Center(
                    child: TextButton(
                      onPressed: etat.enCours
                          ? null
                          : () {
                              final retour = GoRouterState.of(context)
                                  .uri
                                  .queryParameters['retour'];

                              context.go(
                                Uri(
                                  path: Routes.connexion,
                                  queryParameters: {
                                    if (!widget.modeInscription)
                                      'mode': 'inscription',
                                    if (retour != null) 'retour': retour,
                                  },
                                ).toString(),
                              );
                            },
                      child: Text(
                        widget.modeInscription
                            ? 'Déjà un compte ? Se connecter'
                            : 'Pas encore de compte ? Créer un compte',
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.m),
                  const LienConfidentialite(avecAcceptation: true),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _champ({
    required TextEditingController controller,
    required String etiquette,
    required IconData icone,
    TextInputType? clavier,
    bool masquer = false,
    Widget? suffixe,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: clavier,
      obscureText: masquer,
      validator: validator,
      decoration: InputDecoration(
        labelText: etiquette,
        prefixIcon: Icon(icone),
        suffixIcon: suffixe,
        border: const OutlineInputBorder(),
      ),
    );
  }
}

class _BandeauErreur extends StatelessWidget {
  const _BandeauErreur({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.m),
      decoration: BoxDecoration(
        color: AppColors.erreurClair,
        borderRadius: BorderRadius.circular(AppRadius.moyen),
      ),
      child: Row(
        children: [
          const Icon(Icons.error, color: AppColors.erreur),
          const SizedBox(width: AppSpacing.s),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.erreur,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
