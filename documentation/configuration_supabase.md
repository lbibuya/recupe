# Configurer Supabase pour les frontends

## Variables requises

Dans **Project Settings → API**, recuperer :

- **Project URL** : `https://<project-ref>.supabase.co`
- **Publishable key** (`sb_publishable_...`) ou ancienne cle publique **anon**

Fournir ces valeurs a chaque build Flutter :

```powershell
flutter run -d chrome `
  --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=<cle-publique>
```

La meme configuration s'applique aux applications client, administration et livreur. `API_URL` n'est plus utilise.

## Cles a ne jamais publier

Les applications Flutter n'ont besoin d'aucune cle serveur, secret JWT ou URI PostgreSQL. Ne jamais mettre dans les frontends, les builds, Git ou un navigateur :

- `SUPABASE_SERVICE_ROLE_KEY` ou une cle `sb_secret_...`;
- `SUPABASE_JWT_SECRET`;
- `DATABASE_URL` ou mot de passe PostgreSQL.

La cle publique est concue pour etre exposee. La securite repose sur RLS et sur les fonctions SQL qui verifient les roles a partir de `auth.uid()`. Ne desactivez pas RLS pour corriger une erreur d'acces.

## Configuration du projet

1. Executer dans l'ordre les migrations `001` a `011` de `database/migrations`.
2. Pour la reinitialisation du mot de passe, ajouter l'URL de l'application dans les URL autorisees Supabase. En mobile, compiler avec `--dart-define=PASSWORD_RESET_REDIRECT_TO=<lien-profond-configure>`.
2. Verifier que le bucket `preuves-livraison` reste prive.
3. Dans **Authentication → URL Configuration**, configurer les URL de redirection correspondant aux applications deployees.
4. Les clients creent leur compte depuis l'ecran de connexion Client. Le declencheur Supabase leur attribue le role `client`; le formulaire ne permet pas de choisir un role.
5. Les comptes livreur sont crees par un administrateur dans la section **Livreurs** de l'application Administration. Le livreur se connecte avec l'adresse e-mail et le mot de passe transmis par l'administrateur.
6. Creer le premier administrateur par une procedure privee et lui attribuer le role `admin` dans `public.profiles`. L'inscription administrateur publique est desactivee.
7. Si les confirmations d'e-mail Supabase sont activees, les nouveaux comptes client/livreur doivent confirmer leur adresse avant la premiere connexion.

## Erreurs courantes

- `401` : URL ou cle publique incorrecte, ou session expiree.
- `403` : role, identite ou politique RLS incorrecte. Verifier la session et appliquer les migrations, ne pas ajouter de cle serveur au frontend.
- Erreur Storage : verifier le bucket prive et les politiques de chemin/propriete.
