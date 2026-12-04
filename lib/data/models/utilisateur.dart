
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
  });

  final String id;
  final String telephone;
  final String? email;
  final String nom;
  final Role role;
  final Commune? commune;
  final String? etalId;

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
  }) {
    return Utilisateur(
      id: id,
      telephone: telephone,
      email: email ?? this.email,
      nom: nom ?? this.nom,
      role: role,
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
      role: Role.values.byName(json['role'] as String),
      commune: json['commune'] == null
          ? null
          : Commune.values.byName(json['commune'] as String),
      etalId: json['etalId'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'telephone': telephone,
        'email': email,
        'nom': nom,
        'role': role.name,
        'commune': commune?.name,
        'etalId': etalId,
      };
}
