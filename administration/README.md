# Application Administration

## Installation

```bash
cd administration
flutter pub get
flutter run -d chrome --dart-define=SUPABASE_URL=https://your-project.supabase.co --dart-define=SUPABASE_ANON_KEY=your-anon-key
```

Application Flutter Administration connectee directement a Supabase. Elle exige un profil actif `role = admin`. Les RPC SQL verifient le role avant chaque operation sensible.

