import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/delivery_provider.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DeliveryProvider>();
    final history =
        provider.historique.whereType<Map<String, dynamic>>().toList();
    return RefreshIndicator(
        onRefresh: provider.load,
        child: ListView(
            padding: EdgeInsets.all(
                MediaQuery.sizeOf(context).width < 420 ? 12 : 16),
            children: [
              const Text('Événements récents',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              const Text('Les mises à jour de vos colis attribués.',
                  style: TextStyle(color: Color(0xFF64748B))),
              const SizedBox(height: 16),
              if (provider.loading && history.isEmpty)
                const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()))
              else if (provider.error != null && history.isEmpty)
                _HistoryEmpty(
                    icon: Icons.wifi_off_rounded,
                    title: 'Historique indisponible',
                    subtitle: provider.error!)
              else if (history.isEmpty)
                const _HistoryEmpty(
                    icon: Icons.history_rounded,
                    title: 'Aucun événement',
                    subtitle: 'Les changements de statut apparaîtront ici.')
              else
                ...history.map((item) {
                  final next = item['nouveau_statut'];
                  final old = item['ancien_statut'];
                  final nextLabel =
                      next is Map ? next['libelle']?.toString() : null;
                  final oldLabel =
                      old is Map ? old['libelle']?.toString() : null;
                  final tracking = item['expedition_id']?.toString();
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFFFF1E6),
                        child: Icon(Icons.local_shipping_outlined,
                            color: Color(0xFFFF6B00)),
                      ),
                      title: Text(
                        nextLabel ??
                            item['commentaire']?.toString() ??
                            'Mise à jour du colis',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text([
                          if (tracking != null) tracking,
                          if (oldLabel != null) 'Depuis : $oldLabel',
                          if (item['cree_le'] != null)
                            DateTime.tryParse(item['cree_le'].toString())
                                    ?.toLocal()
                                    .toString()
                                    .substring(0, 16) ??
                                item['cree_le'].toString(),
                        ].join(' · ')),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded,
                          color: Color(0xFF94A3B8)),
                    ),
                  );
                }),
            ]));
  }
}

class _HistoryEmpty extends StatelessWidget {
  const _HistoryEmpty(
      {required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(children: [
        Icon(icon, size: 35, color: const Color(0xFF94A3B8)),
        const SizedBox(height: 10),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 5),
        Text(subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF64748B), fontSize: 13))
      ]));
}
