
// =====================================================================
// mock_repositories_test.dart : tests des repositories simulés
//
// Chaque test crée une base neuve (setUp).
// latence: Duration.zero = pas d'attente réseau simulée.
// =====================================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:marche_connect/data/mock/mock_data.dart';
import 'package:marche_connect/data/mock/mock_repositories.dart';
import 'package:marche_connect/data/models/models.dart';

void main() {
  late MockDatabase db;
  late MockAuthRepository auth;
  late MockEtalRepository etals;
  late MockProduitRepository produits;
  late MockCommandeRepository commandes;

  setUp(() {
    db = MockDatabase();
    auth = MockAuthRepository(db, latence: Duration.zero);
    etals = MockEtalRepository(db, latence: Duration.zero);
    produits = MockProduitRepository(db, latence: Duration.zero);
    commandes = MockCommandeRepository(db, latence: Duration.zero);
  });

  // ================================================================
  // INSCRIPTION
  // ================================================================

  group('Inscription simulée', () {
    test('Inscription comme livreur', () async {
      final utilisateur = await auth.inscrire(
        email: 'ibrahim@test.com',
        motDePasse: 'secret123',
        nom: 'Ibrahim Koné',
        role: Role.livreur,
        commune: Commune.abobo,
      );

      expect(utilisateur.role, Role.livreur);
      expect(utilisateur.email, 'ibrahim@test.com');
      expect(utilisateur.nom, 'Ibrahim Koné');
      expect(db.utilisateurs.last.nom, 'Ibrahim Koné');
    });

    test('Inscription comme client', () async {
      final utilisateur = await auth.inscrire(
        email: 'awa@test.com',
        motDePasse: 'secret123',
        nom: 'Awa Traoré',
        role: Role.client,
        commune: Commune.cocody,
      );

      expect(utilisateur.role, Role.client);
      expect(utilisateur.email, 'awa@test.com');
    });

    test('Refus d’une inscription avec un e-mail déjà utilisé', () async {
      await auth.inscrire(
        email: 'awa@test.com',
        motDePasse: 'secret123',
        nom: 'Awa',
        role: Role.client,
        commune: Commune.cocody,
      );

      expect(
        () => auth.inscrire(
          email: 'AWA@test.com',
          motDePasse: 'autre123',
          nom: 'Autre personne',
          role: Role.client,
          commune: Commune.abobo,
        ),
        throwsStateError,
      );
    });

    test('Refus d’inscription sans commune', () {
      expect(
        () => auth.inscrire(
          email: 'test@test.com',
          motDePasse: 'secret123',
          nom: 'Test',
          role: Role.client,
        ),
        throwsArgumentError,
      );
    });

    test('Refus d’inscription comme commerçant ou administrateur', () {
      expect(
        () => auth.inscrire(
          email: 'test@test.com',
          motDePasse: 'secret123',
          nom: 'Test',
          role: Role.admin,
          commune: Commune.cocody,
        ),
        throwsArgumentError,
      );

      expect(
        () => auth.inscrire(
          email: 'test2@test.com',
          motDePasse: 'secret123',
          nom: 'Test',
          role: Role.commercant,
          commune: Commune.cocody,
        ),
        throwsArgumentError,
      );
    });
  });

  // ================================================================
  // ÉTALS
  // ================================================================

  group('Étals', () {
    test('Filtre par commune : Adjamé', () async {
      final liste = await etals.listerEtals(commune: Commune.adjame);

      expect(
        liste.every((e) => e.commune == Commune.adjame),
        isTrue,
      );
      expect(liste, isNotEmpty);
    });

    test('L’étal mis en avant apparaît en premier', () async {
      final liste = await etals.listerEtals();

      expect(liste.first.misEnAvant, isTrue);
    });

    test('Recherche par nom de marché', () async {
      final liste = await etals.listerEtals(
        recherche: 'treichville',
      );

      expect(
        liste.map((e) => e.nom),
        unorderedEquals([
          'Pagnes Akissi',
          'Les Fruits de Fanta',
          'Maquis Chez Ladji',
        ]),
      );
    });

    test('Recherche par nom du commerçant', () async {
      final liste = await etals.listerEtals(
        recherche: 'moussa',
      );

      expect(liste.single.nom, 'Boucherie Moussa');
    });
  });

  // ================================================================
  // PRODUITS
  // ================================================================

  group('Produits', () {
    test(
      'MAR-01 : le client ne voit pas le piment épuisé, le commerçant si',
      () async {
        final client = await produits.listerProduits('e-1');
        final commercant = await produits.listerProduits(
          'e-1',
          inclureEpuises: true,
        );

        expect(
          client.any((p) => p.nom == 'Piment frais'),
          isFalse,
        );
        expect(
          commercant.any((p) => p.nom == 'Piment frais'),
          isTrue,
        );
      },
    );

    test('UX-04 : marquer les tomates épuisées les masque au client', () async {
      await produits.basculerDisponibilite('p-101');

      final client = await produits.listerProduits('e-1');

      expect(
        client.any((p) => p.id == 'p-101'),
        isFalse,
      );
    });
  });

  // ================================================================
  // COMMANDES
  // ================================================================

  group('Commandes', () {
    test('Création : numéro à 6 chiffres et frais de livraison', () async {
      final tomates = (await produits.trouverProduit('p-101'))!;

      final commande = await commandes.creerCommande(
        etalId: 'e-1',
        nomClient: 'Awa',
        telephoneClient: '0701020304',
        lignes: [
          LigneCommande.depuisProduit(
            tomates,
            quantite: 2,
          ),
        ],
        modeLivraison: ModeLivraison.livraison,
        fraisLivraison: 500,
        moyenPaiement: MoyenPaiement.wave,
      );

      expect(commande.numero.length, 6);
      expect(commande.total, 1500);
      expect(commande.statut, StatutCommande.enAttente);
    });

    test('Retrait à l’étal : pas de frais de livraison', () async {
      final tomates = (await produits.trouverProduit('p-101'))!;

      final commande = await commandes.creerCommande(
        etalId: 'e-1',
        nomClient: 'Awa',
        telephoneClient: '0701020304',
        lignes: [
          LigneCommande.depuisProduit(tomates),
        ],
        modeLivraison: ModeLivraison.retrait,
        fraisLivraison: 500,
        moyenPaiement: MoyenPaiement.aLaLivraison,
      );

      expect(commande.fraisLivraison, 0);
    });

    test('Scan du ticket QR par le livreur : la commande passe à Livrée',
        () async {
      final commande = await commandes.validerRemise(
        'MC:CMD:c-1:482913',
      );

      expect(commande?.statut, StatutCommande.livree);
    });

    test('Code à 6 chiffres tapé à la main (client sans smartphone)',
        () async {
      final commande = await commandes.validerRemise('482 913');

      expect(commande?.statut, StatutCommande.livree);
    });

    test('Un QR inconnu est refusé', () async {
      expect(
        await commandes.validerRemise('MC:CMD:x:000000'),
        isNull,
      );
    });

    test('Commandes de l’étal : la plus récente en premier', () async {
      final liste = await commandes.commandesDeLEtal('e-1');

      expect(liste.first.id, 'c-2');
    });
  });
}
