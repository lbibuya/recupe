part of 'admin_shell.dart';

class _Payments extends StatelessWidget {
  const _Payments({required this.items});
  final SupabaseRows items;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Paiements et reçus',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: Text('Aucun paiement enregistré'),
              ),
            )
          else
            for (final item in items)
              Card(
                child: ListTile(
                  leading: Icon(
                    item['confirme'] == true
                        ? Icons.receipt_long_outlined
                        : Icons.hourglass_bottom_outlined,
                    color: const Color(0xFFFF6B00),
                  ),
                  title: Text(
                    '${item['numero_suivi'] ?? 'Expédition'} · ${item['montant'] ?? 0} ${item['devise'] ?? 'XOF'}',
                  ),
                  subtitle: Text(
                    '${item['mode'] ?? '—'} · ${item['date_paiement'] ?? ''}\n'
                    'Expéditeur : ${item['expediteur_nom'] ?? '—'} · Destinataire : ${item['destinataire_nom'] ?? '—'}\n'
                    '${item['confirme'] == true ? 'Confirmé · Reçu ${item['numero_recu'] ?? '—'}' : 'À confirmer'}',
                  ),
                  isThreeLine: true,
                ),
              ),
        ],
      );
}

class _AdminNotifications extends StatelessWidget {
  const _AdminNotifications({
    required this.items,
    required this.api,
    required this.onChanged,
  });
  final SupabaseRows items;
  final SupabaseRepository api;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Notifications',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: Text('Aucune notification'),
              ),
            )
          else
            for (final item in items)
              Card(
                child: ListTile(
                  leading: Icon(
                    item['lue'] == true
                        ? Icons.notifications_none
                        : Icons.notifications_active_outlined,
                    color: const Color(0xFFFF6B00),
                  ),
                  title: Text(item['titre']?.toString() ?? 'Notification'),
                  subtitle: Text(
                    '${item['message'] ?? ''}\n${item['cree_le'] ?? ''}',
                  ),
                  isThreeLine: true,
                  onTap: item['lue'] == true
                      ? null
                      : () async {
                          try {
                            await api
                                .markNotificationRead(item['id'].toString());
                            await onChanged();
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Impossible de marquer la notification comme lue.'),
                                ),
                              );
                            }
                          }
                        },
                ),
              ),
        ],
      );
}

class _ListPage extends StatelessWidget {
  const _ListPage({required this.title, required this.items});
  final String title;
  final SupabaseRows items;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        if (items.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(30),
              child: Text('Aucun élément'),
            ),
          )
        else
          for (final item in items)
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFFFF1E6),
                  child: Icon(
                    Icons.person_outline,
                    color: const Color(0xFFFF6B00),
                  ),
                ),
                title: Text(
                  (item['profiles'] as Map?)?['nom']?.toString() ??
                      (item['nom']?.toString()) ??
                      title,
                ),
                subtitle: Text(
                  item['adresse_facturation']?.toString() ??
                      'Client enregistré',
                ),
              ),
            ),
      ],
    );
  }
}
