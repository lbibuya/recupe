# FasoColis

Plateforme de livraison composee de trois applications Flutter connectees directement a Supabase : Auth, PostgreSQL, fonctions SQL et Storage prive.

## Architecture

- `administration/` : application Flutter d'administration.
- `client/` : application Flutter client.
- `livreur/` : application Flutter livreur.
- `shared/` : configuration Supabase et types de données communs aux applications.
- `database/` : schema, migrations SQL, RLS et fonctions metier transactionnelles.
- `documentation/` : modeles, guides et contrats Supabase.

Les applications utilisent uniquement l'URL Supabase et la cle publique `anon`/`publishable`. Les autorisations sont appliquees par RLS; les operations transactionnelles et sensibles passent par des fonctions SQL qui verifient le role et l'identite avec `auth.uid()`. Aucune cle serveur ni connexion PostgreSQL directe ne doit etre integree dans Flutter.

## Prerequis

- Flutter 3.47+
- Un projet Supabase

## Installation Supabase

1. Dans le SQL Editor Supabase, executer les migrations `database/migrations/001_*.sql` a `011_*.sql`, dans l'ordre.
2. N'executer `database/seed.sql` que sur un projet de developpement isole. Il cree des comptes de demonstration avec des mots de passe connus.
3. Creer un compte administrateur Supabase, puis lui attribuer le role `admin` dans `public.profiles`. Ne jamais permettre a l'inscription publique de choisir ce role.
4. Ajouter l'URL de retour de reinitialisation du mot de passe dans les URL autorisees Supabase. Pour une application mobile, definir `PASSWORD_RESET_REDIRECT_TO` avec le lien profond configure pour l'application.
4. Verifier que le bucket prive `preuves-livraison` est configure.

## Lancer les applications

Remplacer les deux valeurs par celles de **Project Settings → API**. La cle doit etre la cle publique `Publishable` ou `anon`, jamais une cle `Secret`/`service_role`.

```powershell
cd administration
flutter pub get
flutter run -d chrome --dart-define-from-file=../supabase.local.json
```

Pour lancer l'application client :

```powershell
cd client
flutter pub get
flutter run -d chrome --dart-define-from-file=../supabase.local.json
```

Pour le livreur, utiliser la meme commande depuis `livreur/`. Sans les bonnes valeurs dans le fichier local, l'application ne peut pas se connecter a Supabase. Copier `supabase.local.json.example` vers `supabase.local.json` et utiliser uniquement les valeurs publiques `SUPABASE_URL` et `SUPABASE_ANON_KEY`.

## Publication

Compiler chaque application avec les memes `SUPABASE_URL` et `SUPABASE_ANON_KEY`, puis publier les fichiers Flutter Web ou les paquets mobiles. Il n'y a pas de serveur FastAPI/Render a deployer. Voir [le guide deploiement Supabase](documentation/deploiement_supabase.md).

## Developpement

Les migrations SQL sont la source de verite pour le schema, les fonctions et les politiques RLS. Toute operation metier multi-table doit rester atomique dans une fonction SQL securisee, jamais etre composee d'ecritures frontend non atomiques.
