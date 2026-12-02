# Acces Supabase depuis les frontends

Les frontends n'appellent plus l'API FastAPI. Ils utilisent le SDK Flutter Supabase avec la cle publique du projet. Les lectures sont faites sur les tables/vues PostgREST et filtrees par RLS. Les ecritures metier atomiques utilisent les RPC ci-dessous.

## RPC

| Fonction | Acces | Role et comportement |
|---|---|---|
| `suivi_public(p_numero)` | public/authentifie | Renvoie statut et historique sans adresse ni information personnelle. |
| `creer_expedition(p_payload)` | authentifie | Admin seulement; cree expedition, adresses, paiement, historique et notifications dans une transaction. |
| `attribuer_expedition(p_expedition_id, p_livreur_id, p_motif)` | authentifie | Admin seulement; exige le paiement integral et un livreur actif/disponible. |
| `modifier_expedition(p_expedition_id, p_payload)` | authentifie | Admin seulement; met a jour les champs permis et les adresses. |
| `confirmer_paiement_expedition(p_expedition_id, p_payload)` | authentifie | Admin seulement; valide le solde et journalise le paiement. |
| `admin_creer_livreur(p_profile_id, p_nom, p_telephone, p_zone_affectation, p_immatriculation)` | authentifie | Admin seulement; convertit un compte Auth cree avec la cle publique en profil livreur. |
| `admin_modifier_livreur(p_livreur_id, p_payload)` | authentifie | Admin seulement; met a jour le livreur et son profil actif. |
| `changer_statut_expedition(p_expedition_id, p_nouveau_code, p_commentaire)` | authentifie | Livreur affecte ou admin; valide les transitions et la preuve requise. |
| `confirmer_reception_expedition(p_expedition_id, p_commentaire)` | authentifie | Destinataire seulement; enregistre une confirmation unique et termine l'expedition. |

Les fonctions ne font pas confiance a un role ou a un identifiant d'acteur passe par l'application : elles derivent l'utilisateur de `auth.uid()`. Les erreurs PostgreSQL/PostgREST sont renvoyees par le SDK; l'interface doit les traiter comme des erreurs, pas comme un succes.

## Tables et RLS

- `expeditions`, `adresses`, `historiques_suivi`, `preuves_livraison`, `paiements`, `notifications`, `clients` et `livreurs` ne sont visibles qu'aux roles et utilisateurs autorises.
- Les tables sensibles de paiement, attribution, expedition et confirmation ne sont pas modifiables directement par les roles authentifies; utiliser les RPC.
- Une notification appartient a son `profile_id`; le client peut uniquement marquer `lue`.
- Le bucket `preuves-livraison` est prive. Les preuves peuvent etre televersees par le livreur affecte et lues par les utilisateurs autorises par RLS.

## Inscription

L'inscription publique cree uniquement un profil `client`; le role est fixe par le trigger SQL et ne provient pas des metadonnees envoyees par Flutter. Les comptes livreurs sont crees via Supabase Auth puis convertis par le RPC admin. Aucun frontend ne recoit de capacite `service_role`.
