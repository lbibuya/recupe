# Architecture de l'application

## Vue generale

```text
+-------------------+     +--------------------------------------+
| Administration    |---->| Supabase Auth / API PostgreSQL       |
| Flutter           |     | RLS / fonctions SQL / Storage prive  |
+-------------------+     +--------------------------------------+
| Client            |---->|                                      |
| Flutter           |     |                                      |
+-------------------+     +--------------------------------------+
| Livreur           |---->|                                      |
| Flutter           |     |                                      |
+-------------------+     +--------------------------------------+
```

Les frontends communiquent directement avec les API Supabase avec la cle publique. Aucun serveur FastAPI ou connexion PostgreSQL directe n'est requis.

## Responsabilites

- **Flutter** : interface, session utilisateur et appels Supabase avec la cle publique.
- **Supabase Auth** : inscription et authentification.
- **PostgreSQL / RLS** : acces aux lignes selon le profil authentifie et son role.
- **Fonctions SQL RPC** : transactions metier, attribution, paiements, changements de statut et confirmation de reception. Chaque fonction derive l'acteur de `auth.uid()` et controle le role/proprietaire.
- **Supabase Storage** : preuves privees, acces autorise par les politiques du bucket et URL signee generee depuis le frontend pour les objets lisibles par RLS.

La cle `service_role`, les cles `Secret`, le secret JWT et les URI PostgreSQL ne doivent jamais etre fournis aux frontends.

## Operations transactionnelles

- Creation d'une expedition, des adresses, de l'historique, du paiement et des notifications : RPC unique `creer_expedition`.
- Attribution et reattribution apres paiement integral : `attribuer_expedition`.
- Confirmation d'un paiement : `confirmer_paiement_expedition`.
- Changement d'etat par un livreur autorise : `changer_statut_expedition`.
- Confirmation de reception par le destinataire : `confirmer_reception_expedition`.
- Mise a jour des expeditions et livreurs : `modifier_expedition`, `admin_modifier_livreur`.

Les RPC verifient role, etat courant, montant et identite; les tables sensibles ne sont pas directement modifiables par les clients.

## Securite

1. Utiliser uniquement la cle publique Supabase dans les builds Flutter.
2. Maintenir RLS active sur toutes les tables et appliquer le principe du moindre privilege.
3. Ne jamais accepter le role depuis les metadonnees d'inscription publique.
4. Deriver les identifiants de profil de `auth.uid()` dans les fonctions sensibles.
5. Garder les preuves privees et verifier leur association a une expedition et a un livreur actif.
6. Faire passer les tests de migrations et analyser les trois applications apres tout changement.

## Flux principaux

### Creation et paiement

1. L'administrateur authentifie choisit l'expediteur, le destinataire et le livreur.
2. La RPC cree l'expedition et ses donnees dependantes dans une seule transaction.
3. Le livreur n'est affecte qu'apres confirmation du paiement integral.

### Livraison et reception

1. Le livreur consulte ses affectations actives par RLS.
2. Il televerse une preuve dans le bucket prive et l'enregistre.
3. La RPC valide la transition et exige une preuve nominative avant l'arrivee.
4. Seul le compte destinataire confirme la reception; la RPC marque l'expedition `terminee`.

### Suivi public

La fonction `suivi_public` renvoie uniquement le numero, le contenu descriptif, le statut et l'historique de statut. Elle ne renvoie aucune adresse, coordonnee, ni donnee personnelle.
