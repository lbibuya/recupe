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

  Future<String> _clientId() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Utilisateur non authentifié.');
    final row = await _client
        .from('clients')
        .select('id')
        .eq('profile_id', userId)
        .maybeSingle();
    final id = row?['id']?.toString();
    if (id == null) throw StateError('Profil client introuvable.');
    return id;
  }

  Future<SupabaseRows> _shipments() async {
    final rows = await _fetchAll((from, to) => _client.from('expeditions')
        .select(_shipmentRelations).order('cree_le', ascending: false).range(from, to));
    return rows.map((row) {
      final shipment = Map<String, dynamic>.from(row);
      shipment['client_id'] = shipment['sender_id'];
      return shipment;
    }).toList();
  }

  Future<SupabaseRows> mesColis() async => _shipments();

  Future<SupabaseRows> mesEnvois() async {
    final clientId = await _clientId();
    final rows = await _fetchAll((from, to) => _client.from('expeditions')
        .select(_shipmentRelations).eq('sender_id', clientId)
        .order('cree_le', ascending: false).range(from, to));
    return rows.map((row) {
      final shipment = Map<String, dynamic>.from(row);
      shipment['client_id'] = shipment['sender_id'];
      return shipment;
    }).toList();
  }

  Future<SupabaseRows> mesReceptions() async {
    final clientId = await _clientId();
    final rows = await _fetchAll((from, to) => _client.from('expeditions')
        .select(_shipmentRelations).eq('receiver_id', clientId)
        .order('cree_le', ascending: false).range(from, to));
    return rows.map((row) {
      final shipment = Map<String, dynamic>.from(row);
      shipment['client_id'] = shipment['sender_id'];
      return shipment;
    }).toList();
  }

  Future<Map<String, dynamic>> profile() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Utilisateur non authentifié.');
    final row = await _client
        .from('clients')
        .select('*, profiles!clients_profile_id_fkey(nom,telephone,avatar_url)')
        .eq('profile_id', userId)
        .maybeSingle();
    if (row == null) throw StateError('Profil client introuvable.');
    return Map<String, dynamic>.from(row);
  }

  Future<void> updateProfile({required String nom, required String telephone, String? adresseFacturation}) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Utilisateur non authentifiÃ©.');
    await _client.rpc('modifier_profil_client', params: {
      'p_nom': nom.trim(),
      'p_telephone': telephone.trim(),
      'p_adresse_facturation': adresseFacturation,
    });
  }

  Future<void> markNotificationRead(String id) async {
    final row = await _client.from('notifications').update({'lue': true})
        .eq('id', id).select('id').maybeSingle();
    if (row == null) throw StateError('Notification introuvable.');
  }

  Future<SupabaseRows> notifications() async {
    return _fetchAll((from, to) => _client.from('notifications')
        .select('id,profile_id,titre,message,type,data,lue,cree_le')
        .order('cree_le', ascending: false).range(from, to));
  }

  Future<Map<String, dynamic>> suivi(String numero) async {
    final result = await _client.rpc(
      'suivi_public',
      params: {'p_numero': numero},
    );
    if (result == null) throw StateError('Expédition introuvable.');
    return Map<String, dynamic>.from(result);
  }

  Future<SupabaseRows> historiqueExpedition(String expeditionId) async {
    final rows = await _fetchAll((from, to) => _client.from('historiques_suivi').select('''
          id,expedition_id,commentaire,cree_le,
          ancien_statut:statuts!historiques_suivi_ancien_statut_id_fkey(code,libelle),
          nouveau_statut:statuts!historiques_suivi_nouveau_statut_id_fkey(code,libelle),
          responsable:profiles!historiques_suivi_profile_id_fkey(nom)
        ''').eq('expedition_id', expeditionId).order('cree_le').range(from, to));
    return rows.map((row) {
      final history = Map<String, dynamic>.from(row);
      history['responsable'] = (history['responsable'] as Map?)?['nom'] ?? '';
      return history;
    }).toList();
  }

  Future<SupabaseRows> preuvesExpedition(String id) async {
    final rows = await _fetchAll((from, to) => _client
        .from('preuves_livraison').select().eq('expedition_id', id)
        .order('cree_le', ascending: false).range(from, to));
    return _withSignedUrls(rows);
  }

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

  Future<void> confirmerReception(
    String expeditionId, {
    String? commentaire,
  }) async {
    await _client.rpc(
      'confirmer_reception_expedition',
      params: {
        'p_expedition_id': expeditionId,
        'p_commentaire': commentaire,
      },
    );
  }

  Future<void> declarerPaiement({
    required String expeditionId,
    required num montant,
    required String mode,
    String? reference,
  }) async {
    await _client.rpc('declarer_paiement_expedition', params: {
      'p_expedition_id': expeditionId,
      'p_montant': montant,
      'p_mode': mode,
      'p_reference': reference,
    });
  }

  Future<AuthResponse> register({
    required String email,
    required String password,
    required String nom,
    String? telephone,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'nom': nom, 'telephone': telephone, 'role': 'client'},
    );
    if (response.user == null) {
      throw StateError('Supabase n’a pas confirmé la création du compte.');
    }
    return response;
  }

  Future<SupabaseRows> _withSignedUrls(SupabaseRows rows) async {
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
