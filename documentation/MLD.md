# Modele Logique de Donnees (MLD)

## Conventions

- Identifiants : UUID v4 generes par PostgreSQL via `gen_random_uuid()`.
- Horodatages : `timestamptz`, en UTC.
- Suppression logique : les entites d'activite utilisent `actif` ou `active` lorsque la suppression physique serait dangereuse.
- Chiffrement et secrets : geres par Supabase; aucune cle `service_role` dans les applications.

## Tables

### `profiles`

| Colonne | Type | Contraintes |
|---|---|---|
| `id` | uuid | PK, FK vers `auth.users(id)` |
| `role` | text | NOT NULL, CHECK |
| `nom` | text | NOT NULL |
| `telephone` | text | NULL |
| `avatar_url` | text | NULL |
| `actif` | boolean | NOT NULL, default true |
| `cree_le` | timestamptz | NOT NULL, default now() |
| `modifie_le` | timestamptz | NOT NULL, default now() |

### `clients`

| Colonne | Type | Contraintes |
|---|---|---|
| `id` | uuid | PK |
| `profile_id` | uuid | NOT NULL, UNIQUE, FK vers `profiles(id)` |
| `entreprise` | text | NULL |
| `adresse_facturation` | text | NULL |
| `cree_le` | timestamptz | NOT NULL, default now() |

### `livreurs`

| Colonne | Type | Contraintes |
|---|---|---|
| `id` | uuid | PK |
| `profile_id` | uuid | NOT NULL, UNIQUE, FK vers `profiles(id)` |
| `zone_affectation` | text | NULL |
| `disponible` | boolean | NOT NULL, default true |
| `immatriculation` | text | NULL |
| `cree_le` | timestamptz | NOT NULL, default now() |

### `adresses`

| Colonne | Type | Contraintes |
|---|---|---|
| `id` | uuid | PK |
| `profile_id` | uuid | NULL, FK vers `profiles(id)` |
| `libelle` | text | NULL |
| `ligne1` | text | NOT NULL |
| `ligne2` | text | NULL |
| `ville` | text | NOT NULL |
| `region` | text | NULL |
| `province`, `commune`, `quartier`, `avenue`, `numero_parcelle` | text | NULL |
| `telephone`, `instructions` | text | NULL |
| `code_postal` | text | NULL |
| `pays` | text | NOT NULL |
| `latitude` | numeric(9,6) | NULL |
| `longitude` | numeric(9,6) | NULL |
| `cree_le` | timestamptz | NOT NULL, default now() |

### `statuts`

| Colonne | Type | Contraintes |
|---|---|---|
| `id` | uuid | PK |
| `code` | text | NOT NULL, UNIQUE |
| `libelle` | text | NOT NULL |
| `ordre` | integer | NOT NULL |
| `actif` | boolean | NOT NULL, default true |

### `expeditions`

| Colonne | Type | Contraintes |
|---|---|---|
| `id` | uuid | PK |
| `numero_suivi` | text | NOT NULL, UNIQUE |
| `sender_id` | uuid | NOT NULL, FK vers `clients(id)` |
| `receiver_id` | uuid | FK vers `clients(id)`; NULL seulement pour les anciens dossiers sans destinataire inferable |
| `delivery_person_id` | uuid | FK vers `livreurs(id)`; livreur actuellement affecte |
| `adresse_expedition_id` | uuid | NOT NULL, FK vers `adresses(id)` |
| `adresse_destination_id` | uuid | NOT NULL, FK vers `adresses(id)` |
| `statut_id` | uuid | NOT NULL, FK vers `statuts(id)` |
| `description_contenu` | text | NULL |
| `type_colis` | text | NULL |
| `dimensions` | jsonb | NULL |
| `poids_kg` | numeric(10,3) | NULL, CHECK >= 0 |
| `valeur_declaree` | numeric(12,2) | NULL, CHECK >= 0 |
| `delivery_fee` | numeric(12,2) | NOT NULL, default 0 |
| `amount_paid` | numeric(12,2) | NOT NULL, default 0 |
| `remaining_amount` | numeric(12,2) | GENERATED, `greatest(delivery_fee - amount_paid, 0)` |
| `paiement_statut` | text | NOT NULL; independant du statut de livraison |
| `notes` | text | NULL |
| `date_livraison` | timestamptz | NULL |
| `received_at` | timestamptz | NULL, horodatage de confirmation du destinataire |
| `cree_le` | timestamptz | NOT NULL, default now() |
| `modifie_le` | timestamptz | NOT NULL, default now() |

### `paiements`

| Colonne | Type | Contraintes |
|---|---|---|
| `id` | uuid | PK |
| `expedition_id` | uuid | NOT NULL, FK vers `expeditions(id)` |
| `montant` | numeric(12,2) | NOT NULL, CHECK >= 0 |
| `devise` | text | NOT NULL, XOF |
| `mode` | text | NOT NULL |
| `reference` | text | NULL |
| `date_paiement` | timestamptz | NOT NULL |
| `confirme` | boolean | NOT NULL |
| `confirme_par` | uuid | FK vers `profiles(id)` |
| `numero_recu` | text | UNIQUE, NULL tant que non confirmé |
| `cree_le` | timestamptz | NOT NULL, default now() |

### `confirmations_reception`

| Colonne | Type | Contraintes |
|---|---|---|
| `id` | uuid | PK |
| `expedition_id` | uuid | NOT NULL, UNIQUE, FK vers `expeditions(id)` |
| `receiver_id` | uuid | NOT NULL, FK vers `clients(id)` |
| `confirme` | boolean | NOT NULL |
| `commentaire` | text | NULL |
| `confirme_le` | timestamptz | NOT NULL |

### `attributions`

| Colonne | Type | Contraintes |
|---|---|---|
| `id` | uuid | PK |
| `expedition_id` | uuid | NOT NULL, FK vers `expeditions(id)` |
| `livreur_id` | uuid | NOT NULL, FK vers `livreurs(id)` |
| `attribuee_par` | uuid | NOT NULL, FK vers `profiles(id)` |
| `date_attribution` | timestamptz | NOT NULL, default now() |
| `date_fin` | timestamptz | NULL |
| `active` | boolean | NOT NULL, default true |
| `motif_reattribution` | text | NULL |

Contrainte partielle : un seul `active = true` par expédition.

### `historiques_suivi`

| Colonne | Type | Contraintes |
|---|---|---|
| `id` | uuid | PK |
| `expedition_id` | uuid | NOT NULL, FK vers `expeditions(id)` |
| `ancien_statut_id` | uuid | NULL, FK vers `statuts(id)` |
| `nouveau_statut_id` | uuid | NOT NULL, FK vers `statuts(id)` |
| `profile_id` | uuid | NOT NULL, FK vers `profiles(id)` |
| `commentaire` | text | NULL |
| `cree_le` | timestamptz | NOT NULL, default now() |

### `preuves_livraison`

| Colonne | Type | Contraintes |
|---|---|---|
| `id` | uuid | PK |
| `expedition_id` | uuid | NOT NULL, FK vers `expeditions(id)` |
| `livreur_id` | uuid | NOT NULL, FK vers `livreurs(id)` |
| `type` | text | NOT NULL, CHECK |
| `storage_bucket` | text | NOT NULL |
| `storage_path` | text | NOT NULL |
| `nom_recepteur` | text | NULL |
| `metadata` | jsonb | NOT NULL, default `{}` |
| `cree_le` | timestamptz | NOT NULL, default now() |

Contrainte unique possible : `(expedition_id, storage_path)`.

### `notifications`

| Colonne | Type | Contraintes |
|---|---|---|
| `id` | uuid | PK |
| `profile_id` | uuid | NOT NULL, FK vers `profiles(id)` |
| `titre` | text | NOT NULL |
| `message` | text | NOT NULL |
| `type` | text | NOT NULL |
| `data` | jsonb | NOT NULL, default `{}` |
| `lue` | boolean | NOT NULL, default false |
| `cree_le` | timestamptz | NOT NULL, default now() |

## Clefs et references

```text
profiles.id -> auth.users.id
clients.profile_id -> profiles.id
livreurs.profile_id -> profiles.id
adresses.profile_id -> profiles.id (nullable)
expeditions.sender_id -> clients.id
expeditions.receiver_id -> clients.id
expeditions.delivery_person_id -> livreurs.id
expeditions.adresse_expedition_id -> adresses.id
expeditions.adresse_destination_id -> adresses.id
expeditions.statut_id -> statuts.id
paiements.expedition_id -> expeditions.id
paiements.confirme_par -> profiles.id
confirmations_reception.expedition_id -> expeditions.id
confirmations_reception.receiver_id -> clients.id
attributions.expedition_id -> expeditions.id
attributions.livreur_id -> livreurs.id
attributions.attribuee_par -> profiles.id
historiques_suivi.expedition_id -> expeditions.id
historiques_suivi.ancien_statut_id -> statuts.id
historiques_suivi.nouveau_statut_id -> statuts.id
historiques_suivi.profile_id -> profiles.id
preuves_livraison.expedition_id -> expeditions.id
preuves_livraison.livreur_id -> livreurs.id
notifications.profile_id -> profiles.id
```

## Suppression et mise a jour

- `profiles.id -> auth.users.id` : `ON DELETE CASCADE`, `ON UPDATE CASCADE`.
- Entites specialisees -> profils : `ON DELETE CASCADE`, `ON UPDATE CASCADE`.
- Expéditions -> clients/adresses/statuts : `ON DELETE RESTRICT`, `ON UPDATE CASCADE`.
- Attributions -> expéditions/livreurs : `ON DELETE RESTRICT`, `ON UPDATE CASCADE`.
- Historique -> expéditions/statuts/profils : `ON DELETE RESTRICT`, `ON UPDATE CASCADE`.
- Preuves -> expéditions/livreurs : `ON DELETE RESTRICT`, `ON UPDATE CASCADE`.
- Notifications -> profils : `ON DELETE CASCADE`, `ON UPDATE CASCADE`.

## Index prevus

- `profiles(role, actif)`
- `clients(profile_id)`
- `livreurs(profile_id, disponible)`
- `expeditions(numero_suivi)` unique
- `expeditions(sender_id, statut_id, cree_le)`
- `expeditions(receiver_id, statut_id, cree_le)`
- `expeditions(delivery_person_id, statut_id, cree_le)`
- `paiements(expedition_id, date_paiement DESC)`
- `expeditions(statut_id, cree_le)`
- `attributions(expedition_id, active)`
- `attributions(livreur_id, active)`
- `historiques_suivi(expedition_id, cree_le DESC)`
- `preuves_livraison(expedition_id)`
- `notifications(profile_id, lue, cree_le DESC)`

## Principes RLS prevus

Les politiques RLS et les fonctions SQL securisees sont la frontiere d'autorisation pour les applications qui accedent directement a Supabase.

- Administrateurs : lecture et mutation autorisees selon les tables.
- Clients : lecture des expéditions où ils sont expéditeur ou destinataire.
- Livreurs : lecture limitee aux expéditions ayant une attribution active vers leur identifiant.
- Seul le destinataire peut confirmer une reception; une fonction SQL garantit l'unicite et le changement atomique a `terminee`.
- Une fonction SQL n'active une mission qu'apres confirmation administrative du paiement integral.
- Chaque profil : lecture/modification limitee de son propre profil.
- Notifications : lecture du seul profil courant.
- Preuves : Storage reste prive et les URL temporaires sont signees par le SDK Supabase apres verification des politiques.
