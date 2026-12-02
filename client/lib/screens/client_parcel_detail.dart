part of 'client_shell.dart';

class _ParcelDetail extends StatefulWidget {
  const _ParcelDetail({
    super.key,
    required this.api,
    required this.parcel,
    required this.clientId,
    required this.onChanged,
  });
  final SupabaseRepository api;
  final Map<String, dynamic> parcel;
  final String clientId;
  final Future<void> Function() onChanged;

  @override
  State<_ParcelDetail> createState() => _ParcelDetailState();
}

class _ParcelDetailState extends State<_ParcelDetail> {
  bool loading = true;
  String? error;
  SupabaseRows history = [];
  SupabaseRows proofs = [];
  SupabaseRows payments = [];
  bool confirming = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void didUpdateWidget(covariant _ParcelDetail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.parcel['statuts'] as Map?)?['code'] !=
        (widget.parcel['statuts'] as Map?)?['code']) {
      load();
    }
  }

  Future<void> load() async {
    try {
      final nextHistory = await widget.api.historiqueExpedition(
        widget.parcel['id'].toString(),
      );
      final status = (widget.parcel['statuts'] as Map?)?['code']?.toString();
      final nextProofs = {
        'arrivee_destination',
        'terminee',
        'livre',
      }.contains(status)
          ? await widget.api.preuvesExpedition(widget.parcel['id'].toString())
          : <SupabaseRow>[];
      final nextPayments = await widget.api.paiementsExpedition(
        widget.parcel['id'].toString(),
      );
      if (!mounted) return;
      setState(() {
        history = nextHistory;
        proofs = nextProofs;
        payments = nextPayments;
        loading = false;
        error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'Impossible de charger le suivi détaillé ou les preuves.';
      });
    }
  }

  Future<void> confirmReception() async {
    if (confirming) return;
    setState(() => confirming = true);
    try {
      await widget.api.confirmerReception(widget.parcel['id'].toString());
      await widget.onChanged();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Réception confirmée.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Confirmation refusée ou déjà enregistrée. Actualisez le colis.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => confirming = false);
    }
  }

  Future<void> declarePayment() async {
    final amount = TextEditingController(
      text: (num.tryParse(widget.parcel['remaining_amount']?.toString() ?? '') ?? 0).toString(),
    );
    final reference = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var mode = 'mobile_money';
    final data = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: const Text('Déclarer un paiement reçu'),
        content: Form(key: formKey, child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextFormField(
            controller: amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Montant (XOF)'),
            validator: (value) {
              final parsed = num.tryParse(value?.trim() ?? '');
              final remaining = num.tryParse(widget.parcel['remaining_amount']?.toString() ?? '') ?? 0;
              if (parsed == null || parsed <= 0 || parsed > remaining) return 'Montant invalide ou supérieur au solde.';
              return null;
            },
          ),
          DropdownButtonFormField<String>(
            initialValue: mode,
            decoration: const InputDecoration(labelText: 'Mode de paiement'),
            items: const [
              DropdownMenuItem(value: 'mobile_money', child: Text('Mobile Money')),
              DropdownMenuItem(value: 'especes', child: Text('Espèces')),
              DropdownMenuItem(value: 'virement', child: Text('Virement')),
              DropdownMenuItem(value: 'carte', child: Text('Carte')),
              DropdownMenuItem(value: 'autre', child: Text('Autre')),
            ],
            onChanged: (value) => setDialogState(() => mode = value ?? 'mobile_money'),
          ),
          TextFormField(controller: reference, decoration: const InputDecoration(labelText: 'Référence (facultatif)')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Annuler')),
          FilledButton(onPressed: () {
            if (formKey.currentState?.validate() ?? false) {
              Navigator.pop(dialogContext, {'montant': num.parse(amount.text.trim()), 'mode': mode, 'reference': reference.text.trim()});
            }
          }, child: const Text('Envoyer pour vérification')),
        ],
      )),
    );
    amount.dispose();
    reference.dispose();
    if (data == null || !mounted) return;
    try {
      setState(() => confirming = true);
      await widget.api.declarerPaiement(
        expeditionId: widget.parcel['id'].toString(),
        montant: data['montant'] as num,
        mode: data['mode'] as String,
        reference: data['reference'] as String,
      );
      await widget.onChanged();
      await load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Déclaration envoyée à l’administration pour vérification.')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Paiement non déclaré. Vérifiez le solde et réessayez.')));
    } finally {
      if (mounted) setState(() => confirming = false);
    }
  }

  String _address(Object? raw) {
    if (raw is! Map) return 'Adresse non renseignée';
    return [
      raw['ligne1'],
      raw['numero_parcelle'],
      raw['quartier'],
      raw['commune'],
      raw['ville'],
      raw['province'],
      raw['pays'],
    ]
        .where((part) => part != null && part.toString().trim().isNotEmpty)
        .join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final parcel = widget.parcel;
    final statusCode = (parcel['statuts'] as Map?)?['code']?.toString();
    final status =
        (parcel['statuts'] as Map?)?['libelle']?.toString() ?? 'Statut inconnu';
    final receiver = parcel['destinataire'] as Map? ?? {};
    final sender = parcel['expediteur'] as Map? ?? {};
    final courier = parcel['livreur'] as Map? ?? {};
    final isRecipient = parcel['receiver_id']?.toString() == widget.clientId;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  parcel['numero_suivi']?.toString() ?? 'Colis',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(parcel['description_contenu']?.toString() ?? 'Colis'),
                const SizedBox(height: 8),
                Chip(
                  avatar: const Icon(Icons.local_shipping_outlined, size: 18),
                  label: Text(status),
                  backgroundColor: const Color(0xFFFFF1E6),
                ),
                if (isRecipient &&
                    (statusCode == 'arrivee_destination' ||
                        statusCode == 'livre')) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: confirming ? null : confirmReception,
                      icon: const Icon(Icons.verified_outlined),
                      label: Text(
                        confirming
                            ? 'Confirmation…'
                            : 'Confirmer la réception du colis',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Participants et adresses',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Text(
                    'Expéditeur : ${sender['nom'] ?? '—'} · ${sender['telephone'] ?? ''}'),
                Text(
                    'Adresse de collecte : ${_address(parcel['adresse_expedition'])}'),
                const SizedBox(height: 8),
                Text(
                    'Destinataire : ${receiver['nom'] ?? '—'} · ${receiver['telephone'] ?? ''}'),
                Text(
                    'Adresse de destination : ${_address(parcel['adresse_destination'])}'),
                const SizedBox(height: 8),
                Text(
                    'Livreur : ${courier['nom'] ?? 'En attente d’attribution'} · ${courier['telephone'] ?? ''}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Paiement et reçus',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text('État : ${parcel['paiement_statut'] ?? '—'}'),
                Text('Frais : ${parcel['delivery_fee'] ?? 0} XOF'),
                Text('Payé : ${parcel['amount_paid'] ?? 0} XOF'),
                Text('Solde restant : ${parcel['remaining_amount'] ?? 0} XOF'),
                if (loading)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: LinearProgressIndicator(),
                  )
                else if (payments.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('Aucun reçu disponible.'),
                  )
                else
                  for (final payment in payments)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.receipt_long_outlined),
                      title: Text(
                        '${payment['montant'] ?? 0} ${payment['devise'] ?? 'XOF'} · ${payment['numero_recu'] ?? 'Paiement en attente'}',
                      ),
                      subtitle: Text(
                        '${payment['mode'] ?? '—'} · ${payment['date_paiement'] ?? ''}',
                      ),
                    ),
                if (parcel['paiement_statut'] == 'paiement_declare')
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('Déclaration en attente de vérification par l’administration.'),
                  ),
                if (parcel['paiement_statut'] != 'paiement_confirme' &&
                    parcel['paiement_statut'] != 'paiement_declare' &&
                    (num.tryParse(parcel['remaining_amount']?.toString() ?? '') ?? 0) > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: FilledButton.icon(
                      onPressed: confirming ? null : declarePayment,
                      icon: const Icon(Icons.payments_outlined),
                      label: const Text('Déclarer un paiement'),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Historique de suivi',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                if (loading)
                  const Center(child: CircularProgressIndicator())
                else if (error != null)
                  Text(error!, style: const TextStyle(color: Color(0xFFFF3B30)))
                else if (history.isEmpty)
                  const Text('Aucun événement de suivi enregistré.')
                else
                  for (var i = 0; i < history.length; i++)
                    _ClientHistoryEntry(
                      entry: Map<String, dynamic>.from(history[i]),
                      last: i == history.length - 1,
                    ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Preuves de livraison',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                if (loading)
                  const Center(child: CircularProgressIndicator())
                else if (!{
                  'arrivee_destination',
                  'terminee',
                  'livre',
                }.contains(statusCode))
                  const Text(
                    'Les preuves seront accessibles après la livraison.',
                    style: TextStyle(color: Color(0xFF64748B)),
                  )
                else if (proofs.isEmpty)
                  const Text('Aucune preuve disponible pour ce colis.')
                else
                  for (final raw in proofs)
                    _ClientProofTile(proof: Map<String, dynamic>.from(raw)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ClientHistoryEntry extends StatelessWidget {
  const _ClientHistoryEntry({required this.entry, required this.last});
  final Map<String, dynamic> entry;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final status = (entry['nouveau_statut'] as Map?)?['libelle']?.toString() ??
        'Mise à jour';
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
                Container(width: 2, height: 32, color: const Color(0xFFE0E0E0)),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  status,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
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

class _ClientProofTile extends StatelessWidget {
  const _ClientProofTile({required this.proof});
  final Map<String, dynamic> proof;

  @override
  Widget build(BuildContext context) {
    final type = proof['type']?.toString() ?? 'preuve';
    final url = proof['signed_url']?.toString();
    final metadata = proof['metadata'] as Map?;
    final createdAt = proof['cree_le']?.toString();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${type.toUpperCase()} · ${proof['nom_recepteur'] ?? 'Réceptionnaire'}',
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
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                url,
                height: 240,
                width: double.infinity,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Text(
                  'Photo temporairement indisponible.',
                  style: TextStyle(color: Color(0xFFFF3B30)),
                ),
              ),
            ),
          ],
          if (url != null && type == 'signature')
            TextButton.icon(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Signature de réception'),
                  content: Image.network(
                    url,
                    errorBuilder: (_, __, ___) =>
                        const Text('Signature temporairement indisponible.'),
                  ),
                ),
              ),
              icon: const Icon(Icons.draw_outlined),
              label: const Text('Afficher la signature'),
            ),
        ],
      ),
    );
  }
}
