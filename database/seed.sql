begin;

insert into public.statuts (code, libelle, ordre, actif)
values
  ('enregistre', 'Enregistré', 10, true),
  ('en_attente_attribution', 'En attente d’attribution', 20, true),
  ('attribue', 'Attribué', 30, true),
  ('pris_en_charge', 'Pris en charge', 40, true),
  ('en_cours_livraison', 'En cours de livraison', 50, true),
  ('livre', 'Livré', 60, true),
  ('echec_livraison', 'Échec de livraison', 70, true),
  ('retourne', 'Retourné', 80, true)
on conflict (code) do update
set libelle = excluded.libelle,
    ordre = excluded.ordre,
    actif = excluded.actif;

-- Utilisateurs de demonstration.
-- Les mots de passe sont des secrets locaux de demonstration uniquement.
-- Ils sont crees dans Supabase Auth par le seed SQL, jamais par le frontend.
insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, confirmation_token, email_change,
  email_change_token_new, recovery_token, raw_app_meta_data, raw_user_meta_data,
  created_at, updated_at
)
values
  (
    '00000000-0000-0000-0000-000000000000',
    '10000000-0000-4000-8000-000000000001',
    'authenticated', 'authenticated', 'admin@fasocolis.com',
    crypt('Admin123!', gen_salt('bf')),
    now(), '', '', '', '',
    '{"provider":"email","providers":["email"]}'::jsonb,
    '{"nom":"Admin FasoColis","telephone":"70 00 00 00"}'::jsonb,
    now(), now()
  ),
  (
    '00000000-0000-0000-0000-000000000000',
    '10000000-0000-4000-8000-000000000002',
    'authenticated', 'authenticated', 'livreur@fasocolis.com',
    crypt('Livreur123!', gen_salt('bf')),
    now(), '', '', '', '',
    '{"provider":"email","providers":["email"]}'::jsonb,
    '{"nom":"Moussa Traoré","telephone":"70 12 34 56"}'::jsonb,
    now(), now()
  ),
  (
    '00000000-0000-0000-0000-000000000000',
    '10000000-0000-4000-8000-000000000003',
    'authenticated', 'authenticated', 'client@fasocolis.com',
    crypt('Client123!', gen_salt('bf')),
    now(), '', '', '', '',
    '{"provider":"email","providers":["email"]}'::jsonb,
    '{"nom":"Awa Diallo","telephone":"60 98 76 54"}'::jsonb,
    now(), now()
  )
on conflict (id) do update
set email = excluded.email,
    encrypted_password = excluded.encrypted_password,
    email_confirmed_at = coalesce(auth.users.email_confirmed_at, now()),
    confirmation_token = excluded.confirmation_token,
    email_change = excluded.email_change,
    email_change_token_new = excluded.email_change_token_new,
    recovery_token = excluded.recovery_token,
    raw_app_meta_data = excluded.raw_app_meta_data,
    raw_user_meta_data = excluded.raw_user_meta_data,
    updated_at = now();

insert into auth.identities (
  id, provider_id, user_id, identity_data, provider,
  last_sign_in_at, created_at, updated_at
)
values
  (
    '10000000-0000-4000-8000-000000000001',
    '10000000-0000-4000-8000-000000000001',
    '10000000-0000-4000-8000-000000000001',
    '{"sub":"10000000-0000-4000-8000-000000000001","email":"admin@fasocolis.com"}'::jsonb,
    'email', now(), now(), now()
  ),
  (
    '10000000-0000-4000-8000-000000000002',
    '10000000-0000-4000-8000-000000000002',
    '10000000-0000-4000-8000-000000000002',
    '{"sub":"10000000-0000-4000-8000-000000000002","email":"livreur@fasocolis.com"}'::jsonb,
    'email', now(), now(), now()
  ),
  (
    '10000000-0000-4000-8000-000000000003',
    '10000000-0000-4000-8000-000000000003',
    '10000000-0000-4000-8000-000000000003',
    '{"sub":"10000000-0000-4000-8000-000000000003","email":"client@fasocolis.com"}'::jsonb,
    'email', now(), now(), now()
  )
on conflict (provider, provider_id) do update
set identity_data = excluded.identity_data,
    user_id = excluded.user_id,
    updated_at = now();

insert into public.profiles (id, role, nom, telephone, actif)
values
  ('10000000-0000-4000-8000-000000000001', 'admin', 'Admin FasoColis', '70 00 00 00', true),
  ('10000000-0000-4000-8000-000000000002', 'livreur', 'Moussa Traoré', '70 12 34 56', true),
  ('10000000-0000-4000-8000-000000000003', 'client', 'Awa Diallo', '60 98 76 54', true)
on conflict (id) do update
set role = excluded.role, nom = excluded.nom, telephone = excluded.telephone, actif = true;

delete from public.clients
where profile_id in (
  '10000000-0000-4000-8000-000000000001',
  '10000000-0000-4000-8000-000000000002',
  '10000000-0000-4000-8000-000000000004',
  '10000000-0000-4000-8000-000000000005'
);

insert into public.livreurs (
  id, profile_id, zone_affectation, disponible, immatriculation
)
values (
  '20000000-0000-4000-8000-000000000001',
  '10000000-0000-4000-8000-000000000002',
  'Ouagadougou - Tampouy', true, '1234 BF 01'
)
on conflict (profile_id) do update
set zone_affectation = excluded.zone_affectation,
    disponible = excluded.disponible,
    immatriculation = excluded.immatriculation;

insert into public.clients (id, profile_id, adresse_facturation)
values (
  '30000000-0000-4000-8000-000000000001',
  '10000000-0000-4000-8000-000000000003',
  'Gounghin, Ouagadougou'
)
on conflict (profile_id) do update
set adresse_facturation = excluded.adresse_facturation;

-- Trois livreurs demontres et quatre clients demontres.
insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, confirmation_token, email_change,
  email_change_token_new, recovery_token, raw_app_meta_data, raw_user_meta_data,
  created_at, updated_at
)
values
  ('00000000-0000-0000-0000-000000000000', '10000000-0000-4000-8000-000000000004', 'authenticated', 'authenticated', 'livreur2@fasocolis.com', crypt('Livreur123!', gen_salt('bf')), now(), '', '', '', '', '{"provider":"email","providers":["email"]}'::jsonb, '{"nom":"Fatou Kaboré"}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '10000000-0000-4000-8000-000000000005', 'authenticated', 'authenticated', 'livreur3@fasocolis.com', crypt('Livreur123!', gen_salt('bf')), now(), '', '', '', '', '{"provider":"email","providers":["email"]}'::jsonb, '{"nom":"Ibrahim Ouédraogo"}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '10000000-0000-4000-8000-000000000006', 'authenticated', 'authenticated', 'client2@fasocolis.com', crypt('Client123!', gen_salt('bf')), now(), '', '', '', '', '{"provider":"email","providers":["email"]}'::jsonb, '{"nom":"Jean Sawadogo"}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '10000000-0000-4000-8000-000000000007', 'authenticated', 'authenticated', 'client3@fasocolis.com', crypt('Client123!', gen_salt('bf')), now(), '', '', '', '', '{"provider":"email","providers":["email"]}'::jsonb, '{"nom":"Mariam Koné"}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '10000000-0000-4000-8000-000000000008', 'authenticated', 'authenticated', 'client4@fasocolis.com', crypt('Client123!', gen_salt('bf')), now(), '', '', '', '', '{"provider":"email","providers":["email"]}'::jsonb, '{"nom":"Salif Compaoré"}'::jsonb, now(), now())
on conflict (id) do update
set email = excluded.email,
    encrypted_password = excluded.encrypted_password,
    email_confirmed_at = coalesce(auth.users.email_confirmed_at, excluded.email_confirmed_at),
    confirmation_token = excluded.confirmation_token,
    email_change = excluded.email_change,
    email_change_token_new = excluded.email_change_token_new,
    recovery_token = excluded.recovery_token,
    raw_app_meta_data = excluded.raw_app_meta_data,
    raw_user_meta_data = excluded.raw_user_meta_data,
    updated_at = now();

insert into auth.identities (
  id, provider_id, user_id, identity_data, provider,
  last_sign_in_at, created_at, updated_at
)
values
  ('10000000-0000-4000-8000-000000000004', '10000000-0000-4000-8000-000000000004', '10000000-0000-4000-8000-000000000004', '{"sub":"10000000-0000-4000-8000-000000000004","email":"livreur2@fasocolis.com"}'::jsonb, 'email', now(), now(), now()),
  ('10000000-0000-4000-8000-000000000005', '10000000-0000-4000-8000-000000000005', '10000000-0000-4000-8000-000000000005', '{"sub":"10000000-0000-4000-8000-000000000005","email":"livreur3@fasocolis.com"}'::jsonb, 'email', now(), now(), now()),
  ('10000000-0000-4000-8000-000000000006', '10000000-0000-4000-8000-000000000006', '10000000-0000-4000-8000-000000000006', '{"sub":"10000000-0000-4000-8000-000000000006","email":"client2@fasocolis.com"}'::jsonb, 'email', now(), now(), now()),
  ('10000000-0000-4000-8000-000000000007', '10000000-0000-4000-8000-000000000007', '10000000-0000-4000-8000-000000000007', '{"sub":"10000000-0000-4000-8000-000000000007","email":"client3@fasocolis.com"}'::jsonb, 'email', now(), now(), now()),
  ('10000000-0000-4000-8000-000000000008', '10000000-0000-4000-8000-000000000008', '10000000-0000-4000-8000-000000000008', '{"sub":"10000000-0000-4000-8000-000000000008","email":"client4@fasocolis.com"}'::jsonb, 'email', now(), now(), now())
on conflict (provider, provider_id) do update
set identity_data = excluded.identity_data,
    user_id = excluded.user_id,
    updated_at = now();

insert into public.profiles (id, role, nom, telephone, actif)
values
  ('10000000-0000-4000-8000-000000000004', 'livreur', 'Fatou Kaboré', '65 11 22 33', true),
  ('10000000-0000-4000-8000-000000000005', 'livreur', 'Ibrahim Ouédraogo', '55 44 33 22', true),
  ('10000000-0000-4000-8000-000000000006', 'client', 'Jean Sawadogo', '70 22 33 44', true),
  ('10000000-0000-4000-8000-000000000007', 'client', 'Mariam Koné', '60 33 44 55', true),
  ('10000000-0000-4000-8000-000000000008', 'client', 'Salif Compaoré', '58 44 55 66', true)
on conflict (id) do update
set role = excluded.role, nom = excluded.nom, telephone = excluded.telephone, actif = true;

insert into public.livreurs (id, profile_id, zone_affectation, disponible, immatriculation)
values
  ('20000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000004', 'Ouagadougou - Karpala', true, '2345 BF 01'),
  ('20000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000005', 'Ouagadougou - Patte d’Oie', true, '3456 BF 01')
on conflict (profile_id) do update
set zone_affectation = excluded.zone_affectation,
    disponible = excluded.disponible,
    immatriculation = excluded.immatriculation;

insert into public.clients (id, profile_id, adresse_facturation)
values
  ('30000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000006', 'Somgandé, Ouagadougou'),
  ('30000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000007', 'Zone du Bois, Ouagadougou'),
  ('30000000-0000-4000-8000-000000000004', '10000000-0000-4000-8000-000000000008', 'Zogona, Ouagadougou')
on conflict (profile_id) do update
set adresse_facturation = excluded.adresse_facturation;

insert into public.adresses (id, profile_id, libelle, ligne1, ville, region, pays)
values
  ('40000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000003', 'Domicile Awa', 'Rue 12.34, Guinghin', 'Ouagadougou', 'Centre', 'Burkina Faso'),
  ('40000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000003', 'Destination Awa', 'Avenue Kadiogo', 'Ouagadougou', 'Centre', 'Burkina Faso'),
  ('40000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000006', 'Domicile Jean', 'Secteur 15', 'Ouagadougou', 'Centre', 'Burkina Faso'),
  ('40000000-0000-4000-8000-000000000004', '10000000-0000-4000-8000-000000000007', 'Domicile Mariam', 'Zone du Bois', 'Ouagadougou', 'Centre', 'Burkina Faso')
on conflict (id) do update
set libelle = excluded.libelle, ligne1 = excluded.ligne1, ville = excluded.ville;

insert into public.expeditions (
  id, numero_suivi, sender_id, receiver_id, delivery_person_id,
  adresse_expedition_id, adresse_destination_id, statut_id,
  description_contenu, poids_kg, notes, delivery_fee, amount_paid, paiement_statut
)
values
  ('50000000-0000-4000-8000-000000000001', 'FC-DEMO-0001', (select id from public.clients where profile_id = '10000000-0000-4000-8000-000000000003'::uuid), (select id from public.clients where profile_id = '10000000-0000-4000-8000-000000000003'::uuid), '20000000-0000-4000-8000-000000000001', '40000000-0000-4000-8000-000000000001', '40000000-0000-4000-8000-000000000002', (select id from public.statuts where code = 'en_cours_livraison'), 'Colis électronique', 2.500, 'Démo Awa', 1500, 1500, 'paiement_confirme'),
  ('50000000-0000-4000-8000-000000000002', 'FC-DEMO-0002', (select id from public.clients where profile_id = '10000000-0000-4000-8000-000000000003'::uuid), (select id from public.clients where profile_id = '10000000-0000-4000-8000-000000000003'::uuid), '20000000-0000-4000-8000-000000000001', '40000000-0000-4000-8000-000000000001', '40000000-0000-4000-8000-000000000002', (select id from public.statuts where code = 'terminee'), 'Documents', 0.800, 'Démo Awa livrée', 1500, 1500, 'paiement_confirme'),
  ('50000000-0000-4000-8000-000000000003', 'FC-DEMO-0003', (select id from public.clients where profile_id = '10000000-0000-4000-8000-000000000006'::uuid), (select id from public.clients where profile_id = '10000000-0000-4000-8000-000000000007'::uuid), '20000000-0000-4000-8000-000000000001', '40000000-0000-4000-8000-000000000003', '40000000-0000-4000-8000-000000000004', (select id from public.statuts where code = 'en_attente_prise_en_charge'), 'Produits alimentaires', 5.000, 'Démo Moussa attribué', 1500, 1500, 'paiement_confirme'),
  ('50000000-0000-4000-8000-000000000004', 'FC-DEMO-0004', (select id from public.clients where profile_id = '10000000-0000-4000-8000-000000000007'::uuid), (select id from public.clients where profile_id = '10000000-0000-4000-8000-000000000003'::uuid), '20000000-0000-4000-8000-000000000001', '40000000-0000-4000-8000-000000000004', '40000000-0000-4000-8000-000000000001', (select id from public.statuts where code = 'en_cours_livraison'), 'Vêtements', 3.200, 'Démo Moussa pris en charge', 1500, 1500, 'paiement_confirme'),
  ('50000000-0000-4000-8000-000000000005', 'FC-DEMO-0005', (select id from public.clients where profile_id = '10000000-0000-4000-8000-000000000008'::uuid), (select id from public.clients where profile_id = '10000000-0000-4000-8000-000000000003'::uuid), '20000000-0000-4000-8000-000000000001', '40000000-0000-4000-8000-000000000003', '40000000-0000-4000-8000-000000000002', (select id from public.statuts where code = 'en_attente_prise_en_charge'), 'Pièces détachées', 1.700, 'Démo Moussa dernière tournée', 1500, 1500, 'paiement_confirme')
on conflict (numero_suivi) do update
set sender_id = excluded.sender_id,
    receiver_id = excluded.receiver_id,
    delivery_person_id = excluded.delivery_person_id,
    adresse_expedition_id = excluded.adresse_expedition_id,
    adresse_destination_id = excluded.adresse_destination_id,
    statut_id = excluded.statut_id,
    description_contenu = excluded.description_contenu,
    poids_kg = excluded.poids_kg,
    notes = excluded.notes,
    delivery_fee = excluded.delivery_fee,
    amount_paid = excluded.amount_paid,
    paiement_statut = excluded.paiement_statut;

delete from public.historiques_suivi h
using public.expeditions e
where h.expedition_id = e.id
  and e.numero_suivi like 'FC-DEMO-%';

insert into public.historiques_suivi (
  expedition_id, ancien_statut_id, nouveau_statut_id, profile_id, commentaire
)
select
  e.id,
  null,
  e.statut_id,
  '10000000-0000-4000-8000-000000000001',
  'Expedition de demonstration initialisee'
from public.expeditions e
where e.numero_suivi like 'FC-DEMO-%'
;

insert into public.attributions (expedition_id, livreur_id, attribuee_par, active)
select expedition_id, livreur_id, '10000000-0000-4000-8000-000000000001', true
from (
  values
    ('50000000-0000-4000-8000-000000000001'::uuid, '20000000-0000-4000-8000-000000000001'::uuid),
    ('50000000-0000-4000-8000-000000000002'::uuid, '20000000-0000-4000-8000-000000000001'::uuid),
    ('50000000-0000-4000-8000-000000000003'::uuid, '20000000-0000-4000-8000-000000000001'::uuid),
    ('50000000-0000-4000-8000-000000000004'::uuid, '20000000-0000-4000-8000-000000000001'::uuid),
    ('50000000-0000-4000-8000-000000000005'::uuid, '20000000-0000-4000-8000-000000000001'::uuid)
) as demo(expedition_id, livreur_id)
on conflict (expedition_id) where active do nothing;

insert into public.paiements (
  expedition_id, montant, devise, mode, reference, date_paiement,
  confirme, confirme_par, numero_recu
)
select e.id, e.delivery_fee, 'XOF', 'mobile_money', e.numero_suivi, now(),
       true, '10000000-0000-4000-8000-000000000001',
       'REC-' || e.numero_suivi
from public.expeditions e
where e.numero_suivi like 'FC-DEMO-%'
on conflict (numero_recu) do update
set expedition_id = excluded.expedition_id,
    montant = excluded.montant,
    confirme = excluded.confirme,
    confirme_par = excluded.confirme_par;

insert into public.confirmations_reception (
  expedition_id, receiver_id, confirme, commentaire
)
select e.id, e.receiver_id, true, 'Confirmation de réception de démonstration'
from public.expeditions e
where e.numero_suivi = 'FC-DEMO-0002'
on conflict (expedition_id) do update
set receiver_id = excluded.receiver_id,
    confirme = excluded.confirme,
    commentaire = excluded.commentaire;

update public.expeditions e
set received_at = coalesce(e.received_at, now())
where e.numero_suivi = 'FC-DEMO-0002';

insert into public.preuves_livraison (
  expedition_id, livreur_id, type, storage_bucket, storage_path,
  nom_recepteur, metadata
)
values (
  '50000000-0000-4000-8000-000000000002',
  '20000000-0000-4000-8000-000000000001',
  'photo',
  'preuves-livraison',
  '20000000-0000-4000-8000-000000000001/50000000-0000-4000-8000-000000000002/demo-remise.jpg',
  'Awa Diallo',
  '{"demo":true,"mime_type":"image/jpeg"}'::jsonb
)
on conflict (expedition_id, storage_path) do update
set nom_recepteur = excluded.nom_recepteur,
    metadata = excluded.metadata;

commit;
