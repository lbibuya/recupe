# Guide d'installation

## 1. Configurer Supabase

- Creer un projet Supabase.
- Executer les migrations `database/migrations/001_*.sql` a `011_*.sql` dans l'ordre.
- Autoriser dans Supabase l'URL de retour de reinitialisation. En mobile, compiler avec `--dart-define=PASSWORD_RESET_REDIRECT_TO=<lien-profond-configure>`.
- Charger `database/seed.sql` uniquement dans un environnement de demonstration.
- Verifier que RLS est active et que le bucket prive `preuves-livraison` existe.
- Creer le compte administrateur selon une procedure privee; ne jamais definir le role avec l'inscription publique.

## 2. Configurer les frontends

Dans **Project Settings → API**, recuperer la Project URL et la cle publique `Publishable` ou `anon`. Aucun fichier `.env`, URL d'API ou secret de serveur n'est necessaire dans Flutter.

Depuis le dossier de chaque application :

```powershell
flutter pub get
flutter run -d chrome `
  --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=<cle-publique>
```

Les memes variables sont utilisees pour `administration`, `client` et `livreur`. Pour Android/iOS, lancer `flutter run` avec ces memes definitions.

## 3. Comptes

- Client : inscription depuis l'application Client; le role est toujours `client`.
- Livreur : creation par un administrateur authentifie; selon la configuration Supabase, l'adresse e-mail doit etre confirmee avant connexion.
- Admin : compte cree par un responsable du projet Supabase et role attribue de facon privee.
