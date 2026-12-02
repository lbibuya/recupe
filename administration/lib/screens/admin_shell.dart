import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fasocolis_shared/fasocolis_shared.dart';

import '../providers/admin_auth.dart';
import '../services/supabase_repository.dart';
import '../widgets/animated_button.dart';

part 'admin_navigation_dashboard.dart';
part 'admin_create_expedition.dart';
part 'admin_operations.dart';
part 'admin_payment_pages.dart';
part 'admin_expeditions.dart';
part 'admin_expedition_detail.dart';
part 'admin_statistics.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int index = 0;
  final api = SupabaseRepository();
  SupabaseRows expeditions = [];
  SupabaseRows livreurs = [];
  SupabaseRows clients = [];
  SupabaseRows paiements = [];
  SupabaseRows notifications = [];
  bool loading = true;
  String? error;
  RealtimeChannel? realtimeChannel;

  final titles = const [
    'Tableau de bord',
    'Expéditions',
    'Attributions',
    'Livreurs',
    'Clients',
    'Paiements',
    'Notifications',
    'Statistiques',
  ];

  @override
  void initState() {
    super.initState();
    load();
    realtimeChannel = Supabase.instance.client
        .channel('admin-delivery-updates')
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
          table: 'paiements',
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
        api.expeditions(),
        api.livreurs(),
        api.clients(),
        api.paiements(),
        api.notifications(),
      ]);
      expeditions = results[0];
      livreurs = results[1];
      clients = results[2];
      paiements = results[3];
      notifications = results[4];
      error = null;
    } catch (_) {
      error = 'Les données n’ont pas pu être chargées.';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final pages = [
      _Dashboard(
        expeditions: expeditions,
        livreurs: livreurs,
        clients: clients,
        loading: loading,
      ),
      _Expeditions(
        api: api,
        items: expeditions,
        clients: clients,
        livreurs: livreurs,
        loading: loading,
        onChanged: load,
      ),
      _Attributions(
        api: api,
        expeditions: expeditions,
        livreurs: livreurs,
        onChanged: load,
      ),
      _Couriers(api: api, items: livreurs, onChanged: load),
      _ListPage(title: 'Clients', items: clients),
      _Payments(items: paiements),
      _AdminNotifications(
        items: notifications,
        api: api,
        onChanged: load,
      ),
      _Statistics(
        expeditions: expeditions,
        livreurs: livreurs,
        clients: clients,
        paiements: paiements,
        loading: loading,
      ),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          titles[index],
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: loading ? null : load,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Déconnexion',
            onPressed: () => context.read<AdminAuth>().signOut(),
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: wide
          ? null
          : _AdminDrawer(
              index: index,
              titles: titles,
              onTap: (value) {
                setState(() => index = value);
                Navigator.pop(context);
              },
            ),
      body: Row(
        children: [
          if (wide)
            _AdminDrawer(
              index: index,
              titles: titles,
              onTap: (value) => setState(() => index = value),
            ),
          Expanded(
            child: error == null
                ? pages[index]
                : Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          error!,
                          style: const TextStyle(color: Color(0xFFFF3B30)),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: load,
                          child: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
