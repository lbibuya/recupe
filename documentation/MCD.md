# Modele Conceptuel de Donnees (MCD)

## Vue d'ensemble

La plateforme repose sur une base PostgreSQL Supabase partagee par les applications Flutter Administration, Livreur et Client. Elles y accedent directement avec les API Supabase, RLS et des fonctions SQL securisees.

## Entites

### USER

Representant conceptuel de `auth.users` fourni par Supabase Auth.

- `id` : UUID, obligatoire, identifiant Supabase Auth
- Cette entite n'est pas dupliquee dans une table applicative; elle est referencee par `profiles.id`.

### PROFILE

- `id` : UUID, obligatoire, identifiant et cle primaire, reference `auth.users(id)`
- `role` : enumeration obligatoire (`admin`, `livreur`, `client`)
- `nom` : texte obligatoire
- `telephone` : texte facultatif
- `avatar_url` : texte facultatif
- `actif` : booleen obligatoire, par defaut `true`
- `cree_le` : horodatage obligatoire
- `modifie_le` : horodatage obligatoire

### CLIENT

- `id` : UUID, cle primaire
- `profile_id` : UUID obligatoire, relation 1:1 vers `profiles`
- `entreprise` : texte facultatif
- `adresse_facturation` : texte facultatif
- `cree_le` : horodatage obligatoire

### LIVREUR

- `id` : UUID, cle primaire
- `profile_id` : UUID obligatoire, relation 1:1 vers `profiles`
- `zone_affectation` : texte facultatif
- `disponible` : booleen obligatoire
- `immatriculation` : texte facultatif
- `cree_le` : horodatage obligatoire

### EXPEDITION

- `id` : UUID, cle primaire
- `numero_suivi` : texte unique obligatoire
- `sender_id` : UUID obligatoire, reference vers `clients`
- `receiver_id` : UUID du destinataire client, nullable uniquement pour d'anciens dossiers sans destinataire inferable
- `delivery_person_id` : UUID du livreur actuellement affecte
- `adresse_expedition_id` : UUID obligatoire, reference vers `adresses`
- `adresse_destination_id` : UUID obligatoire, reference vers `adresses`
- `statut_id` : UUID obligatoire, reference vers `statuts`
- `description_contenu` : texte facultatif
- `type_colis` et `dimensions` : type et dimensions facultatifs
- `poids_kg` : decimal facultatif
- `valeur_declaree` : montant facultatif
- `delivery_fee`, `amount_paid`, `remaining_amount` : frais, paiements confirmes et solde
- `paiement_statut` : etat de paiement independant du statut de livraison
- `notes` : texte facultatif
- `date_livraison` : horodatage facultatif
- `received_at` : horodatage de confirmation par le destinataire
- `cree_le` : horodatage obligatoire
- `modifie_le` : horodatage obligatoire

Chaque expedition relie un expéditeur, un destinataire et un livreur; les deux clients sont des comptes existants.

### PAIEMENT

- `id` : UUID, cle primaire
- `expedition_id` : UUID obligatoire, reference vers `expeditions`
- `montant`, `devise`, `mode`, `reference`, `date_paiement`
- `confirme`, `confirme_par`, `numero_recu`

Les paiements sont conserves comme événements séparés. Une livraison n'est attribuée qu'après confirmation du paiement intégral.

### CONFIRMATION_RECEPTION

- `expedition_id` : UUID unique, reference vers `expeditions`
- `receiver_id` : UUID du client destinataire
- `confirme_le` et commentaire facultatif

La confirmation est unique et réservée au compte destinataire.

### ADRESSE

- `id` : UUID, cle primaire
- `profile_id` : UUID facultatif, reference vers `profiles`
- `libelle` : texte facultatif
- `ligne1` : texte obligatoire
- `ligne2` : texte facultatif
- `ville` : texte obligatoire
- `region` : texte facultatif
- `province`, `commune`, `quartier`, `avenue`, `numero_parcelle` : composants facultatifs
- `telephone`, `instructions` : informations de contact facultatives
- `code_postal` : texte facultatif
- `pays` : texte obligatoire
- `latitude` : decimal facultatif
- `longitude` : decimal facultatif
- `cree_le` : horodatage obligatoire

### ATTRIBUTION

- `id` : UUID, cle primaire
- `expedition_id` : UUID obligatoire, reference vers `expeditions`
- `livreur_id` : UUID obligatoire, reference vers `livreurs`
- `attribuee_par` : UUID obligatoire, reference vers `profiles`
- `date_attribution` : horodatage obligatoire
- `date_fin` : horodatage facultatif
- `active` : booleen obligatoire
- `motif_reattribution` : texte facultatif

Une seule attribution active est autorisee pour une expédition. Toute nouvelle attribution ferme l'attribution active precedente.

### STATUT

- `id` : UUID, cle primaire
- `code` : texte unique obligatoire
- `libelle` : texte obligatoire
- `ordre` : entier obligatoire
- `actif` : booleen obligatoire

Nouveaux dossiers : `en_attente_paiement`, `en_attente_prise_en_charge`, `en_cours_livraison`, `arrivee_destination`, `terminee`, `annulee`. Les anciens codes restent présents pour l'historique.

Les libelles metiers peuvent inclure les accents demandes, mais les codes internes restent normalises en minuscules avec underscores.

### HISTORIQUE_SUIVI

- `id` : UUID, cle primaire
- `expedition_id` : UUID obligatoire
- `ancien_statut_id` : UUID facultatif
- `nouveau_statut_id` : UUID obligatoire
- `profile_id` : UUID obligatoire, utilisateur responsable
- `commentaire` : texte facultatif
- `cree_le` : horodatage obligatoire

### PREUVE_LIVRAISON

- `id` : UUID, cle primaire
- `expedition_id` : UUID obligatoire
- `livreur_id` : UUID obligatoire
- `type` : enumeration obligatoire (`photo`, `signature`, `document`)
- `storage_bucket` : texte obligatoire
- `storage_path` : texte obligatoire
- `nom_recepteur` : texte facultatif
- `metadata` : JSONB facultatif
- `cree_le` : horodatage obligatoire

Les preuves sont accessibles aux clients expéditeur et destinataire après `arrivee_destination`; l'arrivée ne termine pas le dossier. Seul le destinataire peut le faire passer à `terminee`.

### NOTIFICATION

- `id` : UUID, cle primaire
- `profile_id` : UUID obligatoire
- `titre` : texte obligatoire
- `message` : texte obligatoire
- `type` : texte obligatoire
- `data` : JSONB facultatif
- `lue` : booleen obligatoire
- `cree_le` : horodatage obligatoire

## Relations

- `auth.users` 1:1 `PROFILES`
- `PROFILES` 1:1 `CLIENTS`
- `PROFILES` 1:1 `LIVREURS`
- `CLIENTS` 1:N `EXPEDITIONS` comme expéditeur
- `CLIENTS` 1:N `EXPEDITIONS` comme destinataire
- `LIVREURS` 1:N `EXPEDITIONS` affectées
- `EXPEDITIONS` 1:N `PAIEMENTS`
- `EXPEDITIONS` 0..1 `CONFIRMATION_RECEPTION`
- `ADRESSES` 1:N `EXPEDITIONS` en tant qu'adresse d'expédition
- `ADRESSES` 1:N `EXPEDITIONS` en tant qu'adresse de destination
- `EXPEDITIONS` 1:N `ATTRIBUTIONS`
- `LIVREURS` 1:N `ATTRIBUTIONS`
- `EXPEDITIONS` N:1 `STATUTS`
- `EXPEDITIONS` 1:N `HISTORIQUES_SUIVI`
- `EXPEDITIONS` 1:N `PREUVES_LIVRAISON`
- `LIVREURS` 1:N `PREUVES_LIVRAISON`
- `PROFILES` 1:N `NOTIFICATIONS`
- `PROFILES` 1:N `ADRESSES`

## Cardinalites principales

```text
USER 1--1 PROFILE
PROFILE 1--0..1 CLIENT
PROFILE 1--0..1 LIVREUR
CLIENT (expéditeur) 1--0..N EXPEDITION
CLIENT (destinataire) 1--0..N EXPEDITION
LIVREUR 1--0..N EXPEDITION
EXPEDITION 1--0..N PAIEMENT
EXPEDITION 1--0..1 CONFIRMATION_RECEPTION
ADRESSE 1--0..N EXPEDITION (expedition)
ADRESSE 1--0..N EXPEDITION (destination)
EXPEDITION 1--0..N ATTRIBUTION
LIVREUR 1--0..N ATTRIBUTION
STATUT 1--0..N EXPEDITION
EXPEDITION 1--0..N HISTORIQUE_SUIVI
EXPEDITION 1--0..N PREUVE_LIVRAISON
LIVREUR 1--0..N PREUVE_LIVRAISON
PROFILE 1--0..N NOTIFICATION
```

## Contraintes conceptuelles

- Le role doit correspondre a la table specialisee : un profil `client` possede une ligne dans `clients`, un profil `livreur` possede une ligne dans `livreurs`, un profil `admin` ne possede aucune table specialisee obligatoire.
- Une attribution est unique lorsqu'elle est active.
- Seule l'administration cree les expéditions et enregistre les paiements.
- Le paiement intégral confirmé est requis avant l'attribution au livreur.
- Seul le destinataire confirme la réception, une seule fois.
- Le statut officiel ne peut etre modifie que par les fonctions SQL autorisees.
- Les preuves ne doivent pas contenir de blob; elles stockent uniquement les metadonnees et le chemin Storage.
- Le suivi doit conserver tout changement de statut de façon append-only.
