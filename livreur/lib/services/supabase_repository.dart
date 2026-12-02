import 'dart:typed_data';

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
      id,profiles!clients_profile_id_fkey(nom,telephone)
    ),
    destinataire:clients!expeditions_receiver_id_fkey(
      id,profiles!clients_profile_id_fkey(nom,telephone)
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

  Future<String> _livreurId() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Utilisateur non authentifié.');
    final row = await _client
        .from('livreurs')
        .select('id')
        .eq('profile_id', userId)
        .maybeSingle();
    final id = row?['id']?.toString();
    if (id == null) throw StateError('Profil livreur introuvable.');
    return id;
  }

  Future<Map<String, dynamic>> monProfilLivreur() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Utilisateur non authentifié.');
    final profile = await _client
        .from('profiles')
        .select('nom,telephone,actif')
        .eq('id', userId)
        .single();
    final courier = await _client
        .from('livreurs')
        .select('zone_affectation,immatriculation,disponible')
        .eq('profile_id', userId)
        .maybeSingle();
    return {...Map<String, dynamic>.from(profile), ...?courier};
  }

  Future<SupabaseRows> mesLivraisons() async {
    final courierId = await _livreurId();
    return _fetchAll((from, to) => _client.from('expeditions')
        .select(_shipmentRelations).eq('delivery_person_id', courierId)
        .order('cree_le', ascending: false).range(from, to));
  }

  Future<SupabaseRows> historique() async {
    return _fetchAll((from, to) => _client.from('historiques_suivi').select('''
          *,
          nouveau_statut:statuts!historiques_suivi_nouveau_statut_id_fkey(code,libelle),
          ancien_statut:statuts!historiques_suivi_ancien_statut_id_fkey(code,libelle)
        ''').order('cree_le', ascending: false).range(from, to));
  }

  Future<SupabaseRows> notifications() async {
    return _fetchAll((from, to) => _client.from('notifications')
        .select('id,profile_id,titre,message,type,data,lue,cree_le')
        .order('cree_le', ascending: false).range(from, to));
  }

  Future<void> markNotificationRead(String notificationId) async {
    final row = await _client
        .from('notifications')
        .update({'lue': true})
        .eq('id', notificationId)
        .select('id')
        .maybeSingle();
    if (row == null) throw StateError('Notification introuvable.');
  }

  Future<dynamic> changerStatut(
    String expeditionId,
    String nouveauStatut,
    String? commentaire,
  ) =>
      _client.rpc('changer_statut_expedition', params: {
        'p_expedition_id': expeditionId,
        'p_nouveau_code': nouveauStatut,
        'p_commentaire': commentaire,
      });

  Future<dynamic> enregistrerPreuve({
    required String expeditionId,
    required String type,
    required String storagePath,
    String? nomRecepteur,
  }) async {
    final courierId = await _livreurId();
    final row = await _client
        .from('preuves_livraison')
        .insert({
          'expedition_id': expeditionId,
          'livreur_id': courierId,
          'type': type,
          'storage_bucket': 'preuves-livraison',
          'storage_path': storagePath,
          'nom_recepteur': nomRecepteur,
          'metadata': <String, dynamic>{},
        })
        .select()
        .single();
    return row;
  }

  Future<String> televerserPreuve({
    required String expeditionId,
    required Uint8List bytes,
    required String fileName,
    String mimeType = 'image/jpeg',
  }) async {
    final courierId = await _livreurId();
    final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final storagePath =
        '$courierId/$expeditionId/${DateTime.now().millisecondsSinceEpoch}_$safeName';
    await _client.storage.from('preuves-livraison').uploadBinary(
          storagePath,
          bytes,
          fileOptions: FileOptions(
            contentType: mimeType,
            upsert: false,
          ),
        );
    return storagePath;
  }
}
