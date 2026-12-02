# Application Livreur

## Installation

```bash
cd livreur
flutter pub get
flutter run -d chrome
```

Pour Android :

```bash
flutter run
```

Variables de compilation :

```bash
flutter run --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-anon-key
```

La session Supabase et le role `livreur` sont obligatoires. Les acces aux missions et aux preuves sont proteges par RLS.
