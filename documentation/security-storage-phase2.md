# Securite PostgreSQL et Storage

## Principes RLS

- RLS est activee sur toutes les tables sensibles.
- Les fonctions SQL verifient le role actif depuis `public.profiles` et obtiennent l'identite avec `auth.uid()`.
- La cle publique Flutter n'est pas un secret; toutes les autorisations sont enforcees dans PostgreSQL et Storage.
- Les mutations d'expedition, paiement, attribution et reception passent par des RPC transactionnels.
- Les tables sensibles ne sont pas directement modifiables par les roles authentifies.

## Acces aux donnees

- Les profils et comptes specialises ne sont visibles qu'a leur proprietaire, a l'administration ou aux parties d'une expedition autorisee.
- Les expeditions sont limitees aux parties et au livreur ayant une attribution active.
- Les preuves sont visibles au livreur concerne, a l'administration ou aux clients apres l'arrivee a destination.
- Les adresses suivent les droits de l'expedition associee.
- Les notifications ne sont visibles et modifiables que par leur proprietaire (seul le champ `lue` est modifiable).
- Le suivi public expose uniquement le numero, les etats et leur historique; aucune adresse ou coordonnee n'est fournie.

## Storage

Le bucket prive `preuves-livraison` est limite a 10 MiB et aux types MIME prevus. Les preuves sont televersees par le SDK Supabase avec le jeton de l'utilisateur et un chemin contenant son identifiant livreur et l'expedition. RLS Storage verifie l'identite; la table `preuves_livraison` lie le chemin a une expedition active.

Le frontend ne cree une URL signee qu'apres avoir pu lire la ligne de preuve. Les politiques Storage ne permettent la lecture aux clients que si leur expedition est arrivee a destination ou terminee.

Ne pas ajouter une cle `service_role`, une cle `Secret` ou une URI PostgreSQL dans les applications.
