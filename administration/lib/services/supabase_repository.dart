import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:fasocolis_shared/fasocolis_shared.dart';

class SupabaseRepository {
  SupabaseClient get _client => Supabase.instance.client;

  Future<SupabaseRows> _fetchAll(
    Future<dynamic> Function(int from, int to) fetchPage,
  ) async {
    final result = <SupabaseRow>[];
    for (var from = 0;; from += 500) {
      final page = await fetchPage(from, from + 499) as List;
      result.addAll(page.map((row) => Map<String, dynamic>.from(row as Map)));
      if (page.length < 500) return result;
    }
  }

  static const _shipmentRelations = '''
    *,
    statuts:statuts!expeditions_statut_id_fkey(code,libelle),
    expediteur:clients!expeditions_client_id_fkey(
      id,profile_id,profiles!clients_profile_id_fkey(id,nom,telephone)
    ),
    destinataire:clients!expeditions_receiver_id_fkey(
      id,profile_id,profiles!clients_profile_id_fkey(id,nom,telephone)
    ),
    livreur:livreurs!expeditions_delivery_person_id_fkey(
      id,profile_id,profiles!livreurs_profile_id_fkey(id,nom,telephone)
    ),
    adresse_expedition:adresses!expeditions_adresse_expedition_id_fkey(
      libelle,ligne1,ligne2,ville,region,province,commune,quartier,avenue,
      numero_parcelle,telephone,instructions,code_postal,pays
    ),
    adresse_destination:adresses!expeditions_adresse_destination_id_fkey(
      libelle,ligne1,ligne2,ville,region,province,commune,quartier,avenue,
      numero_parcelle,telephone,instructions,code_postal,pays
    )
  ''';

  Future<SupabaseRows> expeditions() async {
    return _fetchAll((from, to) => _client
        .from('expeditions').select(_shipmentRelations)
        .order('cree_le', ascending: false).range(from, to));
  }

  Future<SupabaseRows> livreurs() async {
    return _fetchAll((from, to) => _client.from('livreurs').select('''
          id,profile_id,zone_affectation,disponible,immatriculation,cree_le,
          profiles!livreurs_profile_id_fkey(id,role,nom,telephone,avatar_url,actif)
        ''').order('cree_le', ascending: false).range(from, to));
  }

  Future<SupabaseRows> clients({String? recherche}) async {
    const columns = '''
      id,profile_id,entreprise,adresse_facturation,cree_le,
      profiles!inner(id,role,nom,telephone,avatar_url,actif)
    ''';
    final term = recherche?.trim();
    final safeTerm = term?.replaceAll(RegExp(r'[,().%_*\\]'), ' ').trim();
    if (term != null &&
        term.isNotEmpty &&
        safeTerm!.isEmpty &&
        !RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(term)) {
      return <SupabaseRow>[];
    }
    final matchingProfiles = term == null || term.isEmpty
        ? await _fetchAll((from, to) => _client
            .from('clients')
            .select(columns)
            .eq('profiles.role', 'client')
            .eq('profiles.actif', true)
            .order('cree_le', ascending: false).range(from, to))
        : safeTerm!.isEmpty
            ? await _fetchAll((from, to) => _client
                .from('clients')
                .select(columns)
                .eq('profiles.role', 'client')
                .eq('profiles.actif', true)
                .order('cree_le', ascending: false).range(from, to))
            : await _fetchAll((from, to) => _client
                .from('clients')
                .select(columns)
                .eq('profiles.role', 'client')
                .eq('profiles.actif', true)
                .or('nom.ilike.*$safeTerm*,telephone.ilike.*$safeTerm*',
                    referencedTable: 'profiles')
                .order('cree_le', ascending: false).range(from, to));
    final results = <String, SupabaseRow>{};
    for (final row in matchingProfiles) {
      final value = Map<String, dynamic>.from(row);
      results[value['id'].toString()] = value;
    }
    if (term != null && RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(term)) {
      final matchesById = await _client
          .from('clients')
          .select(columns)
          .eq('profiles.role', 'client')
          .eq('profiles.actif', true)
          .eq('id', term)
          .limit(1);
      for (final row in matchesById) {
        final value = Map<String, dynamic>.from(row);
        results[value['id'].toString()] = value;
      }
      final matchesByProfileId = await _client
          .from('clients')
          .select(columns)
          .eq('profiles.role', 'client')
          .eq('profiles.actif', true)
          .eq('profile_id', term)
          .limit(1);
      for (final row in matchesByProfileId) {
        final value = Map<String, dynamic>.from(row);
        results[value['id'].toString()] = value;
      }
    }
    return results.values.toList();
  }

  Future<SupabaseRows> paiements() async {
    final rows = await _fetchAll((from, to) => _client.from('paiements').select('''
          *,
          expeditions!inner(
            numero_suivi,sender_id,receiver_id,
            expediteur:clients!expeditions_client_id_fkey(
              profiles!clients_profile_id_fkey(nom)
            ),
            destinataire:clients!expeditions_receiver_id_fkey(
              profiles!clients_profile_id_fkey(nom)
            )
          ),
          confirmer:profiles!paiements_confirme_par_fkey(nom)
        ''').order('date_paiement', ascending: false).range(from, to));
    return rows.map((row) {
      final payment = Map<String, dynamic>.from(row);
      final expedition =
          Map<String, dynamic>.from(payment['expeditions'] as Map);
      payment['numero_suivi'] = expedition['numero_suivi'];
      payment['sender_id'] = expedition['sender_id'];
      payment['receiver_id'] = expedition['receiver_id'];
      payment['expediteur_nom'] =
          ((expedition['expediteur'] as Map?)?['profiles'] as Map?)?['nom'];
      payment['destinataire_nom'] =
          ((expedition['destinataire'] as Map?)?['profiles'] as Map?)?['nom'];
      payment['confirme_par_nom'] =
          (payment['confirmer'] as Map?)?['nom'] ?? '';
      return payment;
    }).toList();
  }

  Future<SupabaseRows> notifications() async {
    return _fetchAll((from, to) => _client.from('notifications')
        .select('id,profile_id,titre,message,type,data,lue,cree_le')
        .order('cree_le', ascending: false).range(from, to));
  }

  Future<void> markNotificationRead(String id) async {
    final row = await _client
        .from('notifications')
        .update({'lue': true})
        .eq('id', id)
        .select('id')
        .maybeSingle();
    if (row == null) throw StateError('Notification introuvable.');
  }

  Future<SupabaseRows> attributions() async {
    return _fetchAll((from, to) => _client.from('attributions')
        .select().order('date_attribution', ascending: false).range(from, to));
  }

  Future<dynamic> createExpedition(Map<String, dynamic> data) =>
      _client.rpc('creer_expedition', params: {'p_payload': data});

  Future<dynamic> createAttribution(Map<String, dynamic> data) =>
      _client.rpc('attribuer_expedition', params: {
        'p_expedition_id': data['expedition_id'],
        'p_livreur_id': data['livreur_id'],
        'p_motif': data['motif_reattribution'],
      });

  Future<dynamic> confirmPayment(
    String id, {
    Map<String, dynamic>? data,
  }) =>
      _client.rpc('confirmer_paiement_expedition', params: {
        'p_expedition_id': id,
        'p_payload': data ?? <String, dynamic>{},
      });

  Future<SupabaseRows> paiementsExpedition(String id) async {
    final rows = await _fetchAll((from, to) => _client
        .from('paiements').select('*,confirmer:profiles!paiements_confirme_par_fkey(nom)')
        .eq('expedition_id', id).order('date_paiement', ascending: false).range(from, to));
    return rows.map((row) {
      final payment = Map<String, dynamic>.from(row);
      payment['confirme_par_nom'] =
          (payment['confirmer'] as Map?)?['nom'] ?? '';
      return payment;
    }).toList();
  }

  Future<dynamic> createLivreur(Map<String, dynamic> data) async {
    final registrationClient = SupabaseClient(
      AppEnvironment.supabaseUrl,
      AppEnvironment.supabaseAnonKey,
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
    );
    try {
      final response = await registrationClient.auth.signUp(
        email: data['email'] as String,
        password: data['password'] as String,
        data: {
          'nom': data['nom'],
          'telephone': data['telephone'],
          'role': 'client',
        },
      );
      final userId = response.user?.id;
      if (userId == null) {
        throw StateError('Supabase n’a pas créé le compte livreur.');
      }
      return await _client.rpc('admin_creer_livreur', params: {
        'p_profile_id': userId,
        'p_nom': data['nom'],
        'p_telephone': data['telephone'],
        'p_zone_affectation': data['zone_affectation'],
        'p_immatriculation': data['immatriculation'],
      });
    } finally {
      await registrationClient.dispose();
    }
  }

  Future<dynamic> updateLivreur(String id, Map<String, dynamic> data) =>
      _client.rpc('admin_modifier_livreur', params: {
        'p_livreur_id': id,
        'p_payload': data,
      });

  Future<dynamic> updateExpedition(
    String id,
    Map<String, dynamic> data,
  ) =>
      _client.rpc('modifier_expedition', params: {
        'p_expedition_id': id,
        'p_payload': data,
      });

  Future<SupabaseRows> historiqueExpedition(String id) async {
    final rows = await _fetchAll((from, to) => _client.from('historiques_suivi').select('''
          id,expedition_id,commentaire,cree_le,
          ancien_statut:statuts!historiques_suivi_ancien_statut_id_fkey(code,libelle),
          nouveau_statut:statuts!historiques_suivi_nouveau_statut_id_fkey(code,libelle),
          responsable:profiles!historiques_suivi_profile_id_fkey(nom)
        ''').eq('expedition_id', id).order('cree_le').range(from, to));
    return rows.map((row) {
      final history = Map<String, dynamic>.from(row);
      history['responsable'] = (history['responsable'] as Map?)?['nom'] ?? '';
      return history;
    }).toList();
  }

  Future<SupabaseRows> preuvesExpedition(String id) async {
    final rows = await _fetchAll((from, to) => _client.from('preuves_livraison')
        .select().eq('expedition_id', id).order('cree_le', ascending: false).range(from, to));
    final proofs = <SupabaseRow>[];
    for (final row in rows) {
      final proof = Map<String, dynamic>.from(row);
      final signedUrl = await _client.storage
          .from(proof['storage_bucket'].toString())
          .createSignedUrl(proof['storage_path'].toString(), 300);
      proof['signed_url'] = signedUrl;
      proofs.add(proof);
    }
    return proofs;
  }
}
