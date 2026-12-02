part of 'admin_shell.dart';

class _Statistics extends StatelessWidget {
  const _Statistics({
    required this.expeditions,
    required this.livreurs,
    required this.clients,
    required this.paiements,
    required this.loading,
  });

  final SupabaseRows expeditions;
  final SupabaseRows livreurs;
  final SupabaseRows clients;
  final SupabaseRows paiements;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final statusCounts = <String, int>{};
    for (final item in expeditions) {
      final label = (item['statuts'] as Map?)?['libelle']?.toString() ?? 'Inconnu';
      statusCounts[label] = (statusCounts[label] ?? 0) + 1;
    }
    final totalPaid = paiements.where((row) => row['confirme'] == true).fold<num>(
      0,
      (sum, row) => sum + (num.tryParse(row['montant']?.toString() ?? '') ?? 0),
    );
    final pendingPayments = paiements.where((row) => row['confirme'] != true).length;
    Widget metric(String title, String value, IconData icon) => SizedBox(
      width: 230,
      child: Card(child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Color(0xFF64748B))),
            const SizedBox(height: 8),
            Text(loading ? '—' : value, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800)),
          ])),
          Icon(icon, color: const Color(0xFFFF6B00)),
        ]),
      )),
    );

    return ListView(padding: const EdgeInsets.all(24), children: [
      const Text('Statistiques', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      const Text('Indicateurs calculés à partir des données Supabase chargées.', style: TextStyle(color: Color(0xFF64748B))),
      const SizedBox(height: 18),
      Wrap(spacing: 12, runSpacing: 12, children: [
        metric('Expéditions', '${expeditions.length}', Icons.inventory_2_outlined),
        metric('Clients', '${clients.length}', Icons.people_outline),
        metric('Livreurs', '${livreurs.length}', Icons.delivery_dining_outlined),
        metric('Paiements confirmés', '${totalPaid.toStringAsFixed(0)} XOF', Icons.payments_outlined),
        metric('Paiements à vérifier', '$pendingPayments', Icons.pending_actions_outlined),
      ]),
      const SizedBox(height: 20),
      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Expéditions par statut', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          if (loading) const LinearProgressIndicator()
          else if (statusCounts.isEmpty) const Text('Aucune expédition enregistrée.')
          else for (final entry in statusCounts.entries)
            ListTile(contentPadding: EdgeInsets.zero, title: Text(entry.key), trailing: Text('${entry.value}', style: const TextStyle(fontWeight: FontWeight.w800))),
        ],
      ))),
    ]);
  }
}
