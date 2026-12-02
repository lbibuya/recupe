import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fasocolis_shared/fasocolis_shared.dart';

import '../providers/client_auth.dart';
import '../services/supabase_repository.dart';

part 'client_pages.dart';
part 'client_parcel_detail.dart';

class ClientShell extends StatefulWidget {
  const ClientShell({super.key});

  @override
  State<ClientShell> createState() => _ClientShellState();
}

class _ClientShellState extends State<ClientShell> {
  int index = 0;
  final api = SupabaseRepository();
  SupabaseRows sentParcels = [];
  SupabaseRows receivedParcels = [];
  SupabaseRows notifications = [];
  Map<String, dynamic>? profile;
  Map<String, dynamic>? selectedParcel;
  bool loading = true;
  String? error;
  RealtimeChannel? realtimeChannel;

  final titles = const [
    'Vue d’ensemble',
    'Mes envois',
    'Mes réceptions',
    'Historique',
    'Notifications',
    'Mon profil',
  ];

  @override
  void initState() {
    super.initState();
    load();
    realtimeChannel = Supabase.instance.client
        .channel('client-delivery-updates')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'expeditions',
          callback: (_) {
            if (mounted) load();
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'notifications',
          callback: (_) {
            if (mounted) load();
          },
        )
        .subscribe();
  }

  @override
  void dispose() {
    final channel = realtimeChannel;
    if (channel != null) {
      Supabase.instance.client.removeChannel(channel);
    }
    super.dispose();
  }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final results = await Future.wait([
        api.mesEnvois(),
        api.mesReceptions(),
        api.profile(),
        api.notifications(),
      ]);
      sentParcels = results[0] as SupabaseRows;
      receivedParcels = results[1] as SupabaseRows;
      profile = results[2] as Map<String, dynamic>;
      notifications = results[3] as SupabaseRows;
      if (selectedParcel != null) {
        final latest = allParcels.where(
          (item) => item['id']?.toString() == selectedParcel!['id']?.toString(),
        );
        if (latest.isNotEmpty) {
          selectedParcel = Map<String, dynamic>.from(latest.first);
        }
      }
      error = null;
    } catch (_) {
      error = 'Impossible de charger vos données.';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> markNotificationRead(String id) async {
    await api.markNotificationRead(id);
    if (!mounted) return;
    setState(() {
      notifications = notifications.map((item) => item['id']?.toString() == id
          ? {...item, 'lue': true}
          : item).toList();
    });
  }

  Future<void> saveProfile(String nom, String telephone, String adresse) async {
    await api.updateProfile(nom: nom, telephone: telephone, adresseFacturation: adresse);
    await load();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final completedParcels = allParcels.where((item) {
      final code = (item['statuts'] as Map?)?['code'];
      return code == 'terminee' || code == 'livre' || code == 'annulee';
    }).toList();
    final pages = [
      _Dashboard(parcels: allParcels, loading: loading),
      _Parcels(
        title: 'Mes envois',
        parcels: sentParcels,
        loading: loading,
        onSelect: (parcel) => setState(() {
          selectedParcel = parcel;
        }),
      ),
      _Parcels(
        title: 'Mes réceptions',
        parcels: receivedParcels,
        loading: loading,
        onSelect: (parcel) => setState(() {
          selectedParcel = parcel;
        }),
      ),
      _Parcels(
        title: 'Historique',
        parcels: completedParcels,
        loading: loading,
        onSelect: (parcel) => setState(() {
          selectedParcel = parcel;
        }),
      ),
      _Notifications(items: notifications, onRead: markNotificationRead),
      _Profile(profile: profile, onSave: saveProfile),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          selectedParcel != null && index >= 1 && index <= 3
              ? 'Détail du colis'
              : titles[index],
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        leading: selectedParcel != null && index >= 1 && index <= 3
            ? IconButton(
                tooltip: 'Retour aux colis',
                onPressed: () => setState(() => selectedParcel = null),
                icon: const Icon(Icons.arrow_back),
              )
            : null,
        actions: [
          IconButton(
            onPressed: loading ? null : load,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Déconnexion',
            onPressed: () => context.read<ClientAuth>().signOut(),
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: wide
          ? null
          : _ClientDrawer(index: index, titles: titles, onTap: _selectPage),
      body: Row(
        children: [
          if (wide)
            _ClientDrawer(index: index, titles: titles, onTap: _selectPage),
          Expanded(
            child: error != null
                ? Center(
                    child: Text(
                      error!,
                      style: const TextStyle(color: Color(0xFFFF3B30)),
                    ),
                  )
                : selectedParcel != null && index >= 1 && index <= 3
                    ? _ParcelDetail(
                        key: ValueKey(selectedParcel!['id']),
                        api: api,
                        parcel: selectedParcel!,
                        clientId: profile?['id']?.toString() ?? '',
                        onChanged: load,
                      )
                    : pages[index],
          ),
        ],
      ),
    );
  }

  SupabaseRows get allParcels {
    final byId = <String, Map<String, dynamic>>{};
    for (final item in [...sentParcels, ...receivedParcels]) {
      final parcel = Map<String, dynamic>.from(item);
      byId[parcel['id']?.toString() ?? parcel['numero_suivi'].toString()] =
          parcel;
    }
    return byId.values.toList()
      ..sort((a, b) {
        final first = DateTime.tryParse(a['cree_le']?.toString() ?? '');
        final second = DateTime.tryParse(b['cree_le']?.toString() ?? '');
        if (first == null || second == null) return 0;
        return second.compareTo(first);
      });
  }

  void _selectPage(int value) {
    setState(() {
      index = value;
      selectedParcel = null;
    });
    if (Navigator.canPop(context)) Navigator.pop(context);
  }
}
