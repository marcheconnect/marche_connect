
import 'enums.dart';

class Utilisateur {
  const Utilisateur({
    required this.id,
    required this.telephone,
    required this.nom,
    required this.role,
    this.email,
    this.commune,
    this.etalId,
    this.roles = const {},
  });

  final String id;
  final String telephone;
  final String? email;
  final String nom;

  /// Le profil ACTIF en ce moment (celui avec lequel on utilise l'appli).
  final Role role;

  /// Les profils créés sur ce compte. Vide pour les anciens comptes :
  /// ils n'ont alors que le profil `role`.
  final Set<Role> roles;

  final Commune? commune;
  final String? etalId;

  /// Les profils RÉELLEMENT créés sur ce compte : le profil actif en fait
  /// toujours partie. Le bouton ⇄ n'apparaît qu'à partir de 2 profils.
  Set<Role> get profils => {role, ...roles};

  String get telephoneFormate {
    final buffer = StringBuffer();
    for (var i = 0; i < telephone.length; i++) {
      if (i > 0 && i.isEven) buffer.write(' ');
      buffer.write(telephone[i]);
    }
    return buffer.toString();
  }

  Utilisateur copyWith({
    String? nom,
    String? email,
    Commune? commune,
    String? etalId,
    bool supprimerEtalId = false,
    Role? role,
    Set<Role>? roles,
  }) {
    return Utilisateur(
      id: id,
      telephone: telephone,
      email: email ?? this.email,
      nom: nom ?? this.nom,
      role: role ?? this.role,
      roles: roles ?? this.roles,
      commune: commune ?? this.commune,
      etalId: supprimerEtalId ? null : (etalId ?? this.etalId),
    );
  }

  factory Utilisateur.fromJson(Map<String, dynamic> json) {
    return Utilisateur(
      id: json['id'] as String,
      telephone: json['telephone'] as String? ?? '',
      email: json['email'] as String?,
      nom: json['nom'] as String,
      role: _roleDepuis(json['role'] as String?),
      // Anciens comptes : pas de liste « roles » → ensemble vide.
      roles: {
        for (final r in (json['roles'] as List? ?? const []))
          _roleDepuis(r as String?),
      },
      commune: json['commune'] == null
          ? null
          : Commune.values.byName(json['commune'] as String),
      etalId: json['etalId'] as String?,
    );
  }

  /// Profil lu dans Firestore. Un rôle inconnu (ancien « admin »…) devient
  /// client : l'application ne plante jamais sur un profil obsolète.
  static Role _roleDepuis(String? nom) {
    for (final role in Role.values) {
      if (role.name == nom) return role;
    }
    return Role.client;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'telephone': telephone,
        'email': email,
        'nom': nom,
        'role': role.name,
        // On n'écrit « roles » que s'il y en a : l'inscription reste
        // exactement comme avant.
        if (roles.isNotEmpty) 'roles': [for (final r in roles) r.name],
        'commune': commune?.name,
        'etalId': etalId,
      };
}
