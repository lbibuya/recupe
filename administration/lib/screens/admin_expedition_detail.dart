part of 'admin_shell.dart';

class _ExpeditionDetailDialog extends StatefulWidget {
  const _ExpeditionDetailDialog({required this.api, required this.item});
  final SupabaseRepository api;
  final Map<String, dynamic> item;

  @override
  State<_ExpeditionDetailDialog> createState() =>
      _ExpeditionDetailDialogState();
}

class _ExpeditionDetailDialogState extends State<_ExpeditionDetailDialog> {
  bool loading = true;
  String? error;
  SupabaseRows history = [];
  SupabaseRows proofs = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final values = await Future.wait([
        widget.api.historiqueExpedition(widget.item['id'].toString()),
        widget.api.preuvesExpedition(widget.item['id'].toString()),
      ]);
      if (!mounted) return;
      setState(() {
        history = values[0];
        proofs = values[1];
        error = null;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'Impossible de charger l’historique ou les preuves.';
      });
    }
  }

  String statusLabel(dynamic value) =>
      (value as Map?)?['libelle']?.toString() ?? 'Statut initial';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Expédition ${widget.item['numero_suivi'] ?? ''}'),
      content: SizedBox(
        width: 620,
        child: loading
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(),
                ),
              )
            : error != null
                ? Text(error!, style: const TextStyle(color: Color(0xFFFF3B30)))
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Historique de suivi',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        if (history.isEmpty)
                          const Text('Aucun événement enregistré.')
                        else
                          for (var i = 0; i < history.length; i++)
                            _HistoryEntry(
                              entry: Map<String, dynamic>.from(history[i]),
                              last: i == history.length - 1,
                            ),
                        const Divider(height: 32),
                        Text(
                          'Preuves de livraison',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        if (proofs.isEmpty)
                          const Text('Aucune preuve enregistrée.')
                        else
                          for (final raw in proofs)
                            _ProofTile(proof: Map<String, dynamic>.from(raw)),
                      ],
                    ),
                  ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Fermer'),
        ),
      ],
    );
  }
}

class _HistoryEntry extends StatelessWidget {
  const _HistoryEntry({required this.entry, required this.last});
  final Map<String, dynamic> entry;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final oldStatus = (entry['ancien_statut'] as Map?)?['libelle']?.toString();
    final newStatus =
        (entry['nouveau_statut'] as Map?)?['libelle']?.toString() ??
            'Statut inconnu';
    final date = entry['cree_le']?.toString() ?? '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              const CircleAvatar(radius: 7, backgroundColor: Color(0xFFFF6B00)),
              if (!last)
                Container(width: 2, height: 36, color: const Color(0xFFE0E0E0)),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  oldStatus == null ? newStatus : '$oldStatus → $newStatus',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (entry['responsable'] != null)
                  Text(
                    'Par ${entry['responsable']}',
                    style: const TextStyle(color: Color(0xFF64748B)),
                  ),
                if (entry['commentaire'] != null &&
                    entry['commentaire'].toString().isNotEmpty)
                  Text(entry['commentaire'].toString()),
                if (date.isNotEmpty)
                  Text(
                    date,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProofTile extends StatelessWidget {
  const _ProofTile({required this.proof});
  final Map<String, dynamic> proof;

  @override
  Widget build(BuildContext context) {
    final type = proof['type']?.toString() ?? 'preuve';
    final url = proof['signed_url']?.toString();
    final metadata = proof['metadata'] as Map?;
    final createdAt = proof['cree_le']?.toString();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${type.toUpperCase()} · ${proof['nom_recepteur'] ?? 'Réceptionnaire non renseigné'}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if (createdAt != null)
              Text(
                createdAt,
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
            if (metadata != null)
              for (final entry in metadata.entries)
                Text('${entry.key} : ${entry.value}'),
            if (url != null && (type == 'photo' || type == 'signature')) ...[
              const SizedBox(height: 8),
              Image.network(
                url,
                height: 220,
                width: double.infinity,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) =>
                    const Text('Aperçu de la photo indisponible.'),
              ),
            ],
            if (url != null && type != 'photo' && type != 'signature')
              SelectableText(url, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
