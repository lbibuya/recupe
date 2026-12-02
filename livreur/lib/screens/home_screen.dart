import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../providers/auth_provider.dart';
import '../providers/delivery_provider.dart';
import 'delivery_detail_screen.dart';
import 'history_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';

const _orange = Color(0xFFFF6B00);
const _statusLabels = <String, String>{
  'en_attente_prise_en_charge': 'Nouvelle mission',
  'attribue': 'À récupérer',
  'pris_en_charge': 'Colis récupéré',
  'en_cours_livraison': 'En route',
  'arrivee_destination': 'Arrivé à destination',
  'terminee': 'Réception confirmée',
  'livre': 'Livré',
  'annulee': 'Annulée',
  'echec_livraison': 'Échec de livraison',
  'retourne': 'Retourné',
};

String deliveryStatus(Map<String, dynamic> item) {
  final status = item['statuts'];
  final code = status is Map ? status['code']?.toString() : null;
  return _statusLabels[code] ??
      (status is Map ? status['libelle']?.toString() : null) ??
      'Statut inconnu';
}

Color statusColor(String label) {
  if (label == 'Livré' || label == 'Réception confirmée') {
    return const Color(0xFF00C853);
  }
  if (label.contains('Échec') || label == 'Retourné') {
    return const Color(0xFFFF3B30);
  }
  if (label == 'En route') return _orange;
  return const Color(0xFFB45309);
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;
  RealtimeChannel? realtimeChannel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => context.read<DeliveryProvider>().load());
    realtimeChannel = Supabase.instance.client
        .channel('courier-delivery-updates')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'expeditions',
          callback: (_) {
            if (mounted) context.read<DeliveryProvider>().load();
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'notifications',
          callback: (_) {
            if (mounted) context.read<DeliveryProvider>().load();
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

  @override
  Widget build(BuildContext context) {
    final delivery = context.watch<DeliveryProvider>();
    final pages = [
      _DeliveryList(delivery: delivery),
      const HistoryScreen(),
      const NotificationsScreen(),
      const ProfileScreen(),
    ];
    final titles = ['Ma tournée', 'Historique', 'Notifications', 'Mon profil'];
    return Scaffold(
      appBar: AppBar(
          title: Text(titles[selectedIndex],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            IconButton(
                tooltip: 'Actualiser',
                onPressed: delivery.loading ? null : delivery.load,
                icon: const Icon(Icons.refresh_rounded)),
            IconButton(
                tooltip: 'Déconnexion',
                onPressed: () => context.read<AuthProvider>().signOut(),
                icon: const Icon(Icons.logout_rounded)),
            const SizedBox(width: 8)
          ]),
      body: Column(
        children: [
          Expanded(
            child: IndexedStack(index: selectedIndex, children: pages),
          ),
          SafeArea(
            top: false,
            child: NavigationBar(
                height: 72,
                selectedIndex: selectedIndex,
                onDestinationSelected: (index) =>
                    setState(() => selectedIndex = index),
                destinations: const [
                  NavigationDestination(
                      icon: Icon(Icons.local_shipping_outlined),
                      selectedIcon: Icon(Icons.local_shipping_rounded),
                      label: 'Tournée'),
                  NavigationDestination(
                      icon: Icon(Icons.history_rounded), label: 'Historique'),
                  NavigationDestination(
                      icon: Icon(Icons.notifications_outlined),
                      selectedIcon: Icon(Icons.notifications_rounded),
                      label: 'Alertes'),
                  NavigationDestination(
                      icon: Icon(Icons.person_outline_rounded),
                      selectedIcon: Icon(Icons.person_rounded),
                      label: 'Profil'),
                ]),
          ),
        ],
      ),
    );
  }
}

class _DeliveryList extends StatefulWidget {
  const _DeliveryList({required this.delivery});
  final DeliveryProvider delivery;
  @override
  State<_DeliveryList> createState() => _DeliveryListState();
}

class _DeliveryListState extends State<_DeliveryList> {
  String filter = 'Tous';
  String search = '';
  @override
  Widget build(BuildContext context) {
    final delivery = widget.delivery;
    final compact = MediaQuery.sizeOf(context).width < 420;
    final items =
        delivery.livraisons.whereType<Map<String, dynamic>>().toList();
    final active = items.where((item) {
      final code = (item['statuts'] as Map?)?['code'];
      return ![
        'livre',
        'terminee',
        'arrivee_destination',
        'retourne',
        'annulee',
      ].contains(code);
    }).length;
    final delivered = items.where((item) {
      final code = (item['statuts'] as Map?)?['code'];
      return code == 'terminee' || code == 'livre';
    }).length;
    final filtered = items.where((item) {
      final code = (item['statuts'] as Map?)?['code']?.toString() ?? '';
      final matches = filter == 'Tous' ||
          (filter == 'Nouvelles' &&
              ['en_attente_prise_en_charge', 'attribue'].contains(code)) ||
          (filter == 'En cours' &&
              ['pris_en_charge', 'en_cours_livraison'].contains(code)) ||
          (filter == 'À confirmer' && code == 'arrivee_destination') ||
          (filter == 'Terminées' &&
              ['terminee', 'livre', 'retourne', 'annulee'].contains(code)) ||
          (filter == 'Terminés' && ['livre', 'retourne'].contains(code)) ||
          (filter == 'À résoudre' && code == 'echec_livraison');
      final term = search.toLowerCase();
      return matches &&
          ('${item['numero_suivi']} ${item['description_contenu'] ?? ''}')
              .toLowerCase()
              .contains(term);
    }).toList();
    return RefreshIndicator(
        onRefresh: delivery.load,
        child: ListView(
            padding: EdgeInsets.fromLTRB(
                compact ? 12 : 16, 6, compact ? 12 : 16, 24),
            children: [
              Container(
                padding: EdgeInsets.all(compact ? 18 : 22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFF6B00), Color(0xFF111111)],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('VOTRE JOURNÉE',
                        style: TextStyle(
                            color: Color(0xFFFFF1E6),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.3)),
                    const SizedBox(height: 8),
                    const Text('Prêt pour la tournée ?',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 5),
                    Text('$active livraison${active == 1 ? '' : 's'} à traiter',
                        style: const TextStyle(color: Color(0xFFFFF1E6))),
                    const SizedBox(height: 18),
                    Row(children: [
                      _Metric(
                          label: 'À traiter',
                          value: active,
                          icon: Icons.route_rounded),
                      const SizedBox(width: 10),
                      _Metric(
                          label: 'Livrés',
                          value: delivered,
                          icon: Icons.check_circle_outline_rounded),
                    ]),
                  ],
                ),
              ),
              if (delivery.error != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(children: [
                    const Icon(Icons.wifi_off_rounded,
                        color: Color(0xFFB91C1C)),
                    const SizedBox(width: 10),
                    Expanded(
                        child: Text(delivery.error!,
                            style: const TextStyle(color: Color(0xFF991B1B)))),
                    TextButton(
                        onPressed: delivery.load,
                        child: const Text('Réessayer')),
                  ]),
                ),
              ],
              const SizedBox(height: 22),
              TextField(
                  onChanged: (value) => setState(() => search = value),
                  decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search_rounded),
                      hintText: 'Rechercher un numéro de suivi')),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  'Tous',
                  'Nouvelles',
                  'En cours',
                  'À confirmer',
                  'Terminées',
                  'À résoudre',
                ]
                    .map(
                      (label) => ChoiceChip(
                        label: Text(label),
                        selected: filter == label,
                        onSelected: (_) => setState(() => filter = label),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 14),
              if (delivery.loading && items.isEmpty)
                const Padding(
                    padding: EdgeInsets.all(36),
                    child: Center(child: CircularProgressIndicator()))
              else if (filtered.isEmpty)
                _EmptyDeliveries(hasAny: items.isNotEmpty)
              else
                ...filtered.map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _DeliveryCard(item: item))),
            ]));
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, required this.icon});
  final String label;
  final int value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Expanded(
      child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            Icon(icon, color: Colors.white, size: 19),
            const SizedBox(width: 9),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$value',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 18)),
              Text(label,
                  style:
                      const TextStyle(color: Color(0xFFFFF1E6), fontSize: 11))
            ])
          ])));
}

class _DeliveryCard extends StatelessWidget {
  const _DeliveryCard({required this.item});
  final Map<String, dynamic> item;
  @override
  Widget build(BuildContext context) {
    final label = deliveryStatus(item);
    final color = statusColor(label);
    final destination = item['adresse_destination'];
    final city = destination is Map ? destination['ville']?.toString() : null;
    final receiver = item['destinataire'] as Map? ?? {};
    return Card(
        child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => DeliveryDetailScreen(expedition: item))),
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                                color: const Color(0xFFFFF1E6),
                                borderRadius: BorderRadius.circular(13)),
                            child: const Icon(Icons.inventory_2_outlined,
                                color: _orange)),
                        const SizedBox(width: 12),
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text(item['numero_suivi']?.toString() ?? 'Colis',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15)),
                              Text(
                                  item['description_contenu']?.toString() ??
                                      'Expédition',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      color: Colors.blueGrey.shade600,
                                      fontSize: 12))
                            ])),
                        Flexible(
                            child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                    color: color.withValues(alpha: .1),
                                    borderRadius: BorderRadius.circular(30)),
                                child: Text(label,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        color: color,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800))))
                      ]),
                      const SizedBox(height: 14),
                      Row(children: [
                        const Icon(Icons.location_on_outlined,
                            size: 17, color: Color(0xFF64748B)),
                        const SizedBox(width: 5),
                        Expanded(
                            child: Text(
                                city == null
                                    ? 'Adresse de destination'
                                    : 'Destination · $city',
                                style: const TextStyle(
                                    color: Color(0xFF475569), fontSize: 12))),
                        const Icon(Icons.chevron_right_rounded,
                            color: Color(0xFF94A3B8))
                      ]),
                      if (receiver['nom'] != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Destinataire · ${receiver['nom']}'
                          '${receiver['telephone'] == null ? '' : ' · ${receiver['telephone']}'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Color(0xFF64748B), fontSize: 12),
                        ),
                      ],
                    ]))));
  }
}

class _EmptyDeliveries extends StatelessWidget {
  const _EmptyDeliveries({required this.hasAny});
  final bool hasAny;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Column(children: [
        Icon(hasAny ? Icons.filter_alt_off_rounded : Icons.inbox_outlined,
            size: 36, color: const Color(0xFF94A3B8)),
        const SizedBox(height: 10),
        Text(
            hasAny
                ? 'Aucun colis dans ce filtre'
                : 'Aucune livraison attribuée',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(
            hasAny
                ? 'Essayez une autre catégorie.'
                : 'Vos nouvelles missions apparaîtront ici.',
            style: const TextStyle(color: Color(0xFF64748B), fontSize: 13))
      ]));
}
