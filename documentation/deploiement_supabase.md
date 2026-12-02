# Deployer les applications Flutter directement avec Supabase

Supabase fournit Auth, PostgreSQL, les fonctions SQL, RLS et Storage. Les trois frontends Flutter communiquent directement avec Supabase; aucun serveur FastAPI, service Render ou URI PostgreSQL n'est necessaire.

## 1. Configurer Supabase

1. Creer un projet Supabase.
2. Dans SQL Editor, executer `database/migrations/001_initial_schema.sql` a `011_client_payment_declaration.sql` dans l'ordre.
3. Ajouter l'URL de retour apres reinitialisation du mot de passe dans les URL autorisees Supabase. Sur mobile, fournir aussi `PASSWORD_RESET_REDIRECT_TO` avec le lien profond configure dans l'application.
3. Verifier que le bucket `preuves-livraison` existe et reste prive.
4. Creer un compte administrateur avec un mot de passe unique, puis lui attribuer le role `admin` dans `public.profiles` par une procedure reservee a l'administrateur du projet.
5. Ne pas executer `database/seed.sql` en production : il contient des comptes de demonstration avec des mots de passe connus.
6. Configurer les URL de redirection permises dans **Authentication → URL Configuration** pour les frontends web.

## 2. Compiler une application

Depuis le dossier de l'application, compiler avec la **Project URL** et la cle publique `Publishable`/`anon` :

```powershell
flutter build web --release `
  --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=<cle-publique>
```

Pour Android, remplacer `flutter build web --release` par `flutter build apk --release`. Faire la compilation depuis chacun des dossiers `administration`, `client` et `livreur`, puis publier les artefacts correspondants sur un hebergeur statique/mobile.

Ne jamais utiliser une cle `service_role`/`Secret`, un secret JWT ou une URI PostgreSQL dans les commandes Flutter. Les acces directs utilisent les politiques RLS et les RPC de la migration 009.

## 3. Verifier le deploiement

1. Ouvrir les trois applications et se connecter avec des comptes dont le role est actif.
2. Tester les listes et les notifications.
3. Tester la creation et la modification d'une expedition avec le compte admin.
4. Tester une attribution, une preuve de livraison et la confirmation de reception.
5. Verifier les donnees dans Supabase et les journaux Auth/Database/Storage.

En cas d'erreur, verifier les migrations appliquees, le role du profil et les politiques RLS. Ne pas contourner une erreur `403` en desactivant RLS ou en exposant une cle privee.
