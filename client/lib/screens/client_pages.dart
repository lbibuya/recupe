part of 'client_shell.dart';

class _ClientDrawer extends StatelessWidget {
  const _ClientDrawer({
    required this.index,
    required this.titles,
    required this.onTap,
  });
  final int index;
  final List<String> titles;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    const icons = [
      Icons.dashboard_outlined,
      Icons.outbox_outlined,
      Icons.move_to_inbox_outlined,
      Icons.history_outlined,
      Icons.notifications_outlined,
      Icons.person_outline,
    ];
    return Container(
      width: 250,
      color: const Color(0xFF111111),
      padding: const EdgeInsets.fromLTRB(14, 22, 14, 14),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Suivi Colis',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            const Text(
              'Espace client',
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
                      color: i == index
                          ? const Color(0xFFFF6B00)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(icons[i], color: Colors.white, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            titles[i],
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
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

class _Parcels extends StatelessWidget {
  const _Parcels({
    required this.title,
    required this.parcels,
    required this.loading,
    required this.onSelect,
  });
  final String title;
  final SupabaseRows parcels;
  final bool loading;
  final ValueChanged<Map<String, dynamic>> onSelect;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          title,
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        if (loading)
          const Center(child: CircularProgressIndicator())
        else if (parcels.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(30),
              child: Center(child: Text('Aucun colis enregistré')),
            ),
          )
        else
          for (final item in parcels)
            Card(
              child: ListTile(
                onTap: () => onSelect(Map<String, dynamic>.from(item)),
                leading: const Icon(
                  Icons.inventory_2_outlined,
                  color: Color(0xFFFF6B00),
                ),
                title: Text(item['numero_suivi']?.toString() ?? ''),
                subtitle: Text(
                  '${item['description_contenu']?.toString() ?? 'Colis'} · '
                  '${(item['expediteur'] as Map?)?['nom'] ?? 'Expéditeur'} → '
                  '${(item['destinataire'] as Map?)?['nom'] ?? 'Destinataire'}',
                ),
                trailing: Text(
                  (item['statuts'] as Map?)?['libelle']?.toString() ?? '',
                ),
              ),
            ),
      ],
    );
  }
}

class _Tracking extends StatefulWidget {
  const _Tracking({required this.api});
  final SupabaseRepository api;

  @override
  State<_Tracking> createState() => _TrackingState();
}

class _TrackingState extends State<_Tracking> {
  final numero = TextEditingController();
  Map<String, dynamic>? expedition;
  SupabaseRows history = [];
  String? error;

  @override
  void dispose() {
    numero.dispose();
    super.dispose();
  }

  Future<void> search() async {
    setState(() => error = null);
    try {
      final result = await widget.api.suivi(numero.text.trim());
      setState(() {
        expedition = result['expedition'] as Map<String, dynamic>;
        history = (result['historique'] as List)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
      });
    } catch (_) {
      setState(() => error = 'Numéro introuvable.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          'Suivre un colis',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: numero,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => search(),
          decoration: const InputDecoration(
            labelText: 'Numéro de suivi',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: search,
          icon: const Icon(Icons.location_searching),
          label: const Text('Rechercher'),
        ),
        if (error != null) ...[
          const SizedBox(height: 12),
          Text(error!, style: const TextStyle(color: Color(0xFFFF3B30))),
        ],
        if (expedition != null) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expedition!['numero_suivi']?.toString() ?? '',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    (expedition!['statuts'] as Map?)?['libelle']?.toString() ??
                        'Statut inconnu',
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < history.length; i++)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          children: [
                            CircleAvatar(
                              radius: 7,
                              backgroundColor: i == history.length - 1
                                  ? const Color(0xFF00C853)
                                  : const Color(0xFFFF6B00),
                            ),
                            if (i < history.length - 1)
                              Container(
                                width: 2,
                                height: 34,
                                color: const Color(0xFFE0E0E0),
                              ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            (history[i]['nouveau_statut'] as Map?)?['libelle']
                                    ?.toString() ??
                                'Statut',
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Notifications extends StatelessWidget {
  const _Notifications({required this.items, required this.onRead});
  final SupabaseRows items;
  final Future<void> Function(String id) onRead;

  @override
  Widget build(BuildContext context) {
    return ListView(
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
              child: Center(child: Text('Aucune notification')),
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
                subtitle: Text('${item['message'] ?? ''}\n${item['cree_le'] ?? ''}'),
                isThreeLine: true,
                onTap: item['lue'] == true ? null : () async {
                  try {
                    await onRead(item['id'].toString());
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Impossible de marquer la notification comme lue.')),
                      );
                    }
                  }
                },
              ),
            ),
      ],
    );
  }
}

class _Profile extends StatelessWidget {
  const _Profile({required this.profile, required this.onSave});
  final Map<String, dynamic>? profile;
  final Future<void> Function(String nom, String telephone, String adresse) onSave;

  Future<void> _edit(BuildContext context, Map? profiles) async {
    final name = TextEditingController(text: profiles?['nom']?.toString() ?? '');
    final phone = TextEditingController(text: profiles?['telephone']?.toString() ?? '');
    final address = TextEditingController(text: profile?['adresse_facturation']?.toString() ?? '');
    final formKey = GlobalKey<FormState>();
    final save = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Modifier mon profil'),
      content: Form(key: formKey, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Nom'), validator: (v) => v == null || v.trim().isEmpty ? 'Saisissez votre nom.' : null),
        TextFormField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Téléphone')),
        TextFormField(controller: address, decoration: const InputDecoration(labelText: 'Adresse de facturation')),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Annuler')),
        FilledButton(onPressed: () {
          if (formKey.currentState?.validate() ?? false) {
            Navigator.pop(dialogContext, true);
          }
        }, child: const Text('Enregistrer')),
      ],
    ));
    if (save == true && context.mounted) {
      try {
        await onSave(name.text, phone.text, address.text);
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profil mis à jour.')));
      } catch (_) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La mise à jour du profil a échoué.')));
      }
    }
    name.dispose();
    phone.dispose();
    address.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profiles = profile?['profiles'] as Map?;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          'Mon profil',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profiles?['nom']?.toString() ?? 'Nom non renseigné',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(profiles?['telephone']?.toString() ?? ''),
                const SizedBox(height: 8),
                Text(
                  profile?['adresse_facturation']?.toString() ??
                      'Adresse non renseignée',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => _edit(context, profiles),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Modifier mes coordonnées'),
        ),
      ],
    );
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard({required this.parcels, required this.loading});
  final SupabaseRows parcels;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final delivered = parcels
        .where(
          (item) =>
              (item['statuts'] as Map?)?['code'] == 'terminee' ||
              (item['statuts'] as Map?)?['code'] == 'livre' ||
              item['date_livraison'] != null,
        )
        .length;
    final cards = [
      ('Tous mes colis', parcels.length, Icons.inventory_2_outlined),
      ('En cours', parcels.length - delivered, Icons.local_shipping_outlined),
      ('Livrés', delivered, Icons.check_circle_outline),
    ];
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          'Bonjour',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const Text(
          'Retrouvez vos colis et suivez leur acheminement',
          style: TextStyle(color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: cards
              .map(
                (card) => SizedBox(
                  width: 220,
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
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(18),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Activité récente',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              if (parcels.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(30),
                  child: Text('Aucun colis pour le moment'),
                )
              else
                for (final item in parcels.take(5))
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFFFF1E6),
                      child: Icon(
                        Icons.inventory_2_outlined,
                        color: Color(0xFFFF6B00),
                      ),
                    ),
                    title: Text(item['numero_suivi']?.toString() ?? ''),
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
