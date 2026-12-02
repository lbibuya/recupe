# Application Client

## Installation

```bash
cd client
flutter pub get
flutter run -d chrome --dart-define=SUPABASE_URL=https://your-project.supabase.co --dart-define=SUPABASE_ANON_KEY=your-anon-key
```

Application Flutter Client connectee directement a Supabase. L'inscription est publique; les lectures et operations sont protegees par RLS et les RPC de la migration 009.
