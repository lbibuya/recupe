-- Schéma complet Supabase : appliquer les migrations avant les données de démonstration.

\i migrations/001_initial_schema.sql
\i migrations/002_supabase_auth_storage.sql
\i migrations/003_rls_et_triggers.sql
\i migrations/004_consolidation_statuts_historique.sql
\i migrations/005_operations_transactionnelles.sql
\i migrations/006_confirmation_reception.sql
\i migrations/007_paiement_et_confirmation.sql
\i migrations/008_livraison_expediteur_destinataire.sql
\i migrations/009_frontend_supabase.sql
\i migrations/010_postgrest_schema_reload.sql
\i seed.sql
