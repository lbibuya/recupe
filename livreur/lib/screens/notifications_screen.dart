import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/delivery_provider.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DeliveryProvider>();
    final notifications =
        provider.notifications.whereType<Map<String, dynamic>>().toList();
    return RefreshIndicator(
        onRefresh: provider.load,
        child: ListView(
            padding: EdgeInsets.all(
                MediaQuery.sizeOf(context).width < 420 ? 12 : 16),
            children: [
              const Text('Centre de notifications',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              const Text(
                  'Les nouvelles affectations et informations de livraison.',
                  style: TextStyle(color: Color(0xFF64748B))),
              const SizedBox(height: 16),
              if (provider.loading && notifications.isEmpty)
                const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()))
              else if (provider.error != null && notifications.isEmpty)
                _NotificationEmpty(
                    icon: Icons.wifi_off_rounded,
                    title: 'Notifications indisponibles',
                    subtitle: provider.error!)
              else if (notifications.isEmpty)
                const _NotificationEmpty(
                    icon: Icons.notifications_none_rounded,
                    title: 'Vous êtes à jour',
                    subtitle: 'Aucune nouvelle notification pour le moment.')
              else
                ...notifications.map((item) {
                  final isRead = item['lue'] == true;
                  final type = item['type']?.toString();
                  final icon = type == 'livraison'
                      ? Icons.check_circle_outline_rounded
                      : Icons.local_shipping_outlined;
                  return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                          onTap: isRead
                              ? null
                              : () => provider
                                  .markNotificationRead(item['id'].toString()),
                          leading: CircleAvatar(
                              backgroundColor: isRead
                                  ? const Color(0xFFF1F5F9)
                                  : const Color(0xFFFFF1E6),
                              child: Icon(icon,
                                  color: isRead
                                      ? const Color(0xFF64748B)
                                      : const Color(0xFFFF6B00))),
                          title: Row(children: [
                            Expanded(
                                child: Text(
                                    item['titre']?.toString() ?? 'Notification',
                                    style: TextStyle(
                                        fontWeight: isRead
                                            ? FontWeight.w600
                                            : FontWeight.w800))),
                            if (!isRead)
                              Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                      color: Color(0xFFFF6B00),
                                      shape: BoxShape.circle))
                          ]),
                          subtitle: Padding(
                              padding: const EdgeInsets.only(top: 5),
                              child: Text(
                                  '${item['message'] ?? ''}${item['cree_le'] == null ? '' : ' · ${DateTime.tryParse(item['cree_le'].toString())?.toLocal().toString().substring(0, 16) ?? item['cree_le']}'}'))));
                }),
            ]));
  }
}

class _NotificationEmpty extends StatelessWidget {
  const _NotificationEmpty(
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
