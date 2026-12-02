part of 'admin_shell.dart';

class _AdminDrawer extends StatelessWidget {
  const _AdminDrawer({
    required this.index,
    required this.titles,
    required this.onTap,
  });
  final int index;
  final List<String> titles;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final icons = const [
      Icons.dashboard_outlined,
      Icons.inventory_2_outlined,
      Icons.link_outlined,
      Icons.local_shipping_outlined,
      Icons.people_outline,
      Icons.payments_outlined,
      Icons.notifications_outlined,
      Icons.analytics_outlined,
    ];
    return Container(
      width: 250,
      color: const Color(0xFF111111),
      padding: const EdgeInsets.fromLTRB(14, 22, 14, 14),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Gestion Colis',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            const Text(
              'Administration',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 24),
            for (var i = 0; i < titles.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: InkWell(
                  onTap: () => onTap(i),
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: index == i
                          ? const Color(0xFFFF6B00)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(icons[i], color: Colors.white, size: 20),
                        const SizedBox(width: 10),
                        Text(
                          titles[i],
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard({
    required this.expeditions,
    required this.livreurs,
    required this.clients,
    required this.loading,
  });
  final SupabaseRows expeditions;
  final SupabaseRows livreurs;
  final SupabaseRows clients;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    int countCode(String code) => expeditions
        .where((item) => (item['statuts'] as Map?)?['code'] == code)
        .length;
    final delivered = countCode('terminee') + countCode('livre');
    final moving = expeditions.where((item) {
      final code = (item['statuts'] as Map?)?['code'];
      return [
        'attribue',
        'pris_en_charge',
        'en_attente_prise_en_charge',
        'en_cours_livraison',
        'arrivee_destination',
      ].contains(code);
    }).length;
    final pending = countCode('enregistre') +
        countCode('en_attente_attribution') +
        countCode('en_attente_paiement');
    final cards = [
      ('Total des colis', expeditions.length, Icons.inventory_2_outlined),
      ('À attribuer', pending, Icons.schedule_outlined),
      ('En acheminement', moving, Icons.local_shipping_outlined),
      ('Livrés', delivered, Icons.check_circle_outline),
    ];
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          'Vue d’ensemble',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          'Expéditions, livreurs et clients',
          style: TextStyle(color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: cards
              .map(
                (card) => SizedBox(
                  width: 230,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  card.$1,
                                  style: const TextStyle(
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  loading ? '—' : '${card.$2}',
                                  style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(card.$3, color: const Color(0xFFFF6B00)),
                        ],
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Wrap(
              spacing: 30,
              runSpacing: 12,
              children: [
                Text(
                  'Livreurs : ${loading ? '—' : livreurs.length}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  'Clients : ${loading ? '—' : clients.length}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'Dernières expéditions',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              for (final item in expeditions.take(6))
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFF1E6),
                    child: Icon(
                      Icons.inventory_2_outlined,
                      color: Color(0xFFFF6B00),
                    ),
                  ),
                  title: Text(item['numero_suivi']?.toString() ?? 'Expédition'),
                  subtitle: Text(
                    item['description_contenu']?.toString() ?? 'Colis',
                  ),
                  trailing: Text(
                    (item['statuts'] as Map?)?['libelle']?.toString() ?? '',
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
