  @override
  Future<Etal> modifierInformations({
    required String etalId,
    required String nom,
    required String marche,
    required Commune commune,
    required String emplacement,
  }) async {
    await _db.reseau(latence);

    if (nom.trim().isEmpty ||
        marche.trim().isEmpty ||
        emplacement.trim().isEmpty) {
      throw ArgumentError('Tous les champs sont obligatoires.');
    }

    return _remplacer(
      etalId,
      (e) => e.copyWith(
        nom: nom.trim(),
        marche: marche.trim(),
        commune: commune,
        emplacement: emplacement.trim(),
      ),
    );
  }