# Supabase Auth et Storage

## Authentification

Les trois applications Flutter utilisent le SDK Supabase Auth et uniquement la cle publique du projet. A l'inscription publique, le trigger cree un profil `client`; le role n'est jamais accepte depuis les metadonnees d'inscription.

## Creation des comptes

- **Client** : inscription depuis l'application; le trigger cree automatiquement le profil et l'entite `clients`.
- **Livreur** : l'administration cree le compte via Supabase Auth avec la cle publique, puis appelle le RPC admin qui convertit le profil client initial en livreur. Si la confirmation d'adresse est activee dans Supabase, le nouvel utilisateur doit la faire avant sa premiere connexion.
- **Administrateur** : compte cree dans Supabase par un responsable de projet; son role est attribue par une procedure privee. Aucun formulaire public ne peut promouvoir un compte.

## Configuration des frontends

Chaque app recoit seulement :

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY` (cle publique `Publishable`/`anon`)

Il n'y a pas de cle `service_role`, de secret JWT, de `DATABASE_URL` ou d'URL FastAPI dans Flutter.

## Storage

Bucket : `preuves-livraison`

- prive;
- limite 10 MiB;
- MIME autorises : JPEG, PNG, WebP et PDF;
- chemin : `{livreur_id}/{expedition_id}/{nom-securise}`.

Le SDK televerse avec la session du livreur. Les politiques Storage imposent l'identifiant livreur du chemin; les politiques sur `preuves_livraison` controlent lecture et ajout. Le client obtient une URL signee seulement pour un objet qu'il peut lire selon RLS.
