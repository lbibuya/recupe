part of 'admin_shell.dart';

class _Expeditions extends StatefulWidget {
  const _Expeditions({
    required this.api,
    required this.items,
    required this.clients,
    required this.livreurs,
    required this.loading,
    required this.onChanged,
  });
  final SupabaseRepository api;
  final SupabaseRows items;
  final SupabaseRows clients;
  final SupabaseRows livreurs;
  final bool loading;
  final Future<void> Function() onChanged;

  @override
  State<_Expeditions> createState() => _ExpeditionsState();
}

class _ExpeditionsState extends State<_Expeditions> {
  String search = '';
  bool formOpen = false;
  int step = 0;
  String senderId = '';
  String receiverId = '';
  String courierId = '';
  String clientSearch = '';
  SupabaseRows? clientSearchResults;
  Timer? clientSearchTimer;
  String paymentMode = 'autre';
  bool paymentConfirmed = false;
  DateTime? paymentDate;
  final pickup = _DeliveryAddressControllers();
  final destination = _DeliveryAddressControllers();
  final description = TextEditingController();
  final weight = TextEditingController();
  final type = TextEditingController();
  final length = TextEditingController();
  final width = TextEditingController();
  final height = TextEditingController();
  final value = TextEditingController();
  final fee = TextEditingController();
  final amountPaid = TextEditingController();
  final reference = TextEditingController();

  @override
  void dispose() {
    clientSearchTimer?.cancel();
    pickup.dispose();
    destination.dispose();
    description.dispose();
    weight.dispose();
    type.dispose();
    length.dispose();
    width.dispose();
    height.dispose();
    value.dispose();
    fee.dispose();
    amountPaid.dispose();
    reference.dispose();
    super.dispose();
  }

  void searchClientAccounts(String query) {
    clientSearchTimer?.cancel();
    setState(() {
      clientSearch = query;
      senderId = '';
      receiverId = '';
      clientSearchResults = query.trim().isEmpty ? null : clientSearchResults;
    });
    if (query.trim().isEmpty) return;
    clientSearchTimer = Timer(const Duration(milliseconds: 300), () async {
      try {
        final results = await widget.api.clients(recherche: query.trim());
        if (mounted && clientSearch == query) {
          setState(() => clientSearchResults = results);
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Recherche des comptes client impossible.')),
          );
        }
      }
    });
  }

  Future<bool> create() async {
    final deliveryFee = num.tryParse(fee.text.trim());
    final paid = num.tryParse(
        amountPaid.text.trim().isEmpty ? '0' : amountPaid.text.trim());
    final packageWeight = num.tryParse(weight.text.trim());
    final declaredValue = num.tryParse(value.text.trim());
    if (deliveryFee == null ||
        deliveryFee < 0 ||
        paid == null ||
        paid < 0 ||
        paid > deliveryFee ||
        (weight.text.trim().isNotEmpty &&
            (packageWeight == null || packageWeight < 0)) ||
        (value.text.trim().isNotEmpty &&
            (declaredValue == null || declaredValue < 0))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Vérifiez les frais, le paiement et les valeurs numériques.'),
        ),
      );
      return false;
    }
    final dimensions = <String, num>{};
    for (final entry in {
      'longueur_cm': length.text.trim(),
      'largeur_cm': width.text.trim(),
      'hauteur_cm': height.text.trim(),
    }.entries) {
      if (entry.value.isEmpty) continue;
      final parsed = num.tryParse(entry.value);
      if (parsed == null || parsed <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Les dimensions doivent être positives.')),
        );
        return false;
      }
      dimensions[entry.key] = parsed;
    }
    try {
      await widget.api.createExpedition({
        'sender_id': senderId,
        'receiver_id': receiverId,
        'delivery_person_id': courierId,
        'adresse_expedition': pickup.toPayload(),
        'adresse_destination': destination.toPayload(),
        'description_contenu': description.text.trim(),
        'type_colis': type.text.trim().isEmpty ? null : type.text.trim(),
        'poids_kg': packageWeight,
        'dimensions': dimensions.isEmpty ? null : dimensions,
        'valeur_declaree': declaredValue,
        'notes': null,
        'delivery_fee': deliveryFee,
        'amount_paid': paid,
        'payment_mode': paymentMode,
        'payment_reference':
            reference.text.trim().isEmpty ? null : reference.text.trim(),
        'payment_date': paymentDate?.toIso8601String(),
        'payment_confirmed': paymentConfirmed,
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Création impossible. Vérifiez les comptes, le livreur et le paiement.'),
          ),
        );
      }
      return false;
    }
    if (!mounted) return false;
    setState(() => formOpen = false);
    await widget.onChanged();
    return true;
  }

  Future<bool?> confirmPayment(Map<String, dynamic> item) async {
    final expeditionId = item['id'].toString();
    try {
      final payments = await widget.api.paiementsExpedition(expeditionId);
      final pendingPayments =
          payments.where((payment) => payment['confirme'] != true).toList();
      if (pendingPayments.isNotEmpty) {
        final pending = pendingPayments.first;
        final accepted = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Confirmer le paiement'),
            content: Text(
              'Confirmer le montant déclaré de ${pending['montant']} ${pending['devise'] ?? 'XOF'} ?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Annuler'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Confirmer'),
              ),
            ],
          ),
        );
        if (accepted != true) return null;
        await widget.api.confirmPayment(expeditionId);
      } else {
        final remaining = num.tryParse(
              item['remaining_amount']?.toString() ?? '',
            ) ??
            0;
        final amountController = TextEditingController(
          text: remaining.toString(),
        );
        final amount = await showDialog<num>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Enregistrer un paiement reçu'),
            content: TextField(
              controller: amountController,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Montant reçu (XOF)',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Annuler'),
              ),
              FilledButton(
                onPressed: () {
                  final value = num.tryParse(amountController.text.trim());
                  if (value == null ||
                      value < 0 ||
                      value > remaining ||
                      (value == 0 && remaining > 0)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Entrez un montant valide au plus égal au solde de $remaining XOF.',
                        ),
                      ),
                    );
                    return;
                  }
                  Navigator.pop(dialogContext, value);
                },
                child: const Text('Enregistrer'),
              ),
            ],
          ),
        );
        amountController.dispose();
        if (amount == null) return null;
        await widget.api.confirmPayment(
          expeditionId,
          data: {'montant': amount},
        );
      }
      await widget.onChanged();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> editExpedition(Map<String, dynamic> item) async {
    final pickup = item['adresse_expedition'] as Map? ?? {};
    final destination = item['adresse_destination'] as Map? ?? {};
    final description = TextEditingController(
      text: item['description_contenu']?.toString() ?? '',
    );
    final weight = TextEditingController(
      text: item['poids_kg']?.toString() ?? '',
    );
    final notes = TextEditingController(text: item['notes']?.toString() ?? '');
    final pickupLine = TextEditingController(
      text: pickup['ligne1']?.toString() ?? '',
    );
    final pickupCity = TextEditingController(
      text: pickup['ville']?.toString() ?? '',
    );
    final destinationLine = TextEditingController(
      text: destination['ligne1']?.toString() ?? '',
    );
    final destinationCity = TextEditingController(
      text: destination['ville']?.toString() ?? '',
    );
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Modifier ${item['numero_suivi'] ?? 'l’expédition'}'),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: description,
                maxLength: 500,
                decoration: const InputDecoration(labelText: 'Contenu'),
              ),
              TextField(
                controller: pickupLine,
                decoration: const InputDecoration(
                  labelText: 'Adresse de collecte',
                ),
              ),
              TextField(
                controller: pickupCity,
                decoration: const InputDecoration(
                  labelText: 'Ville de collecte',
                ),
              ),
              TextField(
                controller: destinationLine,
                decoration: const InputDecoration(
                  labelText: 'Adresse de destination',
                ),
              ),
              TextField(
                controller: destinationCity,
                decoration: const InputDecoration(
                  labelText: 'Ville de destination',
                ),
              ),
              TextField(
                controller: weight,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Poids (kg)'),
              ),
              TextField(
                controller: notes,
                maxLines: 3,
                maxLength: 1000,
                decoration: const InputDecoration(labelText: 'Consignes'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () async {
              final parsedWeight = weight.text.trim().isEmpty
                  ? null
                  : num.tryParse(weight.text.trim());
              if (weight.text.trim().isNotEmpty &&
                  (parsedWeight == null || parsedWeight < 0)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Le poids doit être un nombre positif.'),
                  ),
                );
                return;
              }
              try {
                await widget.api.updateExpedition(item['id'].toString(), {
                  'description_contenu': description.text.trim().isEmpty
                      ? null
                      : description.text.trim(),
                  'poids_kg': parsedWeight,
                  'notes': notes.text.trim().isEmpty ? null : notes.text.trim(),
                  'adresse_expedition': {
                    'ligne1': pickupLine.text.trim(),
                    'ville': pickupCity.text.trim(),
                    'pays': pickup['pays']?.toString() ?? 'Burkina Faso',
                    'region': pickup['region'],
                    'code_postal': pickup['code_postal'],
                  },
                  'adresse_destination': {
                    'ligne1': destinationLine.text.trim(),
                    'ville': destinationCity.text.trim(),
                    'pays': destination['pays']?.toString() ?? 'Burkina Faso',
                    'region': destination['region'],
                    'code_postal': destination['code_postal'],
                  },
                });
                if (context.mounted) Navigator.pop(context, true);
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Modification impossible. Réessayez.'),
                    ),
                  );
                }
              }
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    description.dispose();
    weight.dispose();
    notes.dispose();
    pickupLine.dispose();
    pickupCity.dispose();
    destinationLine.dispose();
    destinationCity.dispose();
    if (saved == true) await widget.onChanged();
  }

  Future<void> showExpeditionDetail(Map<String, dynamic> item) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _ExpeditionDetailDialog(api: widget.api, item: item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.items.where((item) {
      final term = search.toLowerCase();
      return '${item['numero_suivi']} ${item['description_contenu'] ?? ''}'
          .toLowerCase()
          .contains(term);
    }).toList();
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Expéditions',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
            ),
            FilledButton.icon(
              onPressed: () => setState(() {
                formOpen = !formOpen;
                step = 0;
              }),
              icon: const Icon(Icons.add),
              label: Text(formOpen ? 'Fermer' : 'Nouvelle expédition'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (formOpen)
          _CreateExpedition(
            step: step,
            clients: clientSearchResults ?? widget.clients,
            livreurs: widget.livreurs,
            senderId: senderId,
            receiverId: receiverId,
            courierId: courierId,
            clientSearch: clientSearch,
            pickup: pickup,
            destination: destination,
            description: description,
            weight: weight,
            type: type,
            length: length,
            width: width,
            height: height,
            value: value,
            fee: fee,
            amountPaid: amountPaid,
            reference: reference,
            paymentMode: paymentMode,
            paymentConfirmed: paymentConfirmed,
            paymentDate: paymentDate,
            onClientSearch: searchClientAccounts,
            onSender: (value) => setState(() => senderId = value),
            onReceiver: (value) => setState(() => receiverId = value),
            onCourier: (value) => setState(() => courierId = value),
            onPaymentMode: (value) => setState(() => paymentMode = value),
            onPaymentConfirmed: (value) =>
                setState(() => paymentConfirmed = value),
            onPaymentDate: (value) => setState(() => paymentDate = value),
            onStep: (value) => setState(() => step = value),
            onCreate: create,
          ),
        const SizedBox(height: 16),
        TextField(
          onChanged: (value) => setState(() => search = value),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Rechercher un numéro ou contenu',
          ),
        ),
        const SizedBox(height: 12),
        if (widget.loading)
          const Padding(
            padding: EdgeInsets.all(30),
            child: CircularProgressIndicator(),
          )
        else
          for (final item in filtered)
            Card(
              child: ListTile(
                onTap: () =>
                    showExpeditionDetail(Map<String, dynamic>.from(item)),
                leading: const Icon(
                  Icons.inventory_2_outlined,
                  color: Color(0xFFFF6B00),
                ),
                title: Text(item['numero_suivi']?.toString() ?? ''),
                subtitle: Text(
                  item['description_contenu']?.toString() ?? 'Colis',
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (action) async {
                    if (action == 'edit') {
                      await editExpedition(Map<String, dynamic>.from(item));
                    } else if (action == 'payment') {
                      final ok = await confirmPayment(
                        Map<String, dynamic>.from(item),
                      );
                      if (mounted && ok == false) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Confirmation du paiement impossible.',
                            ),
                          ),
                        );
                      }
                    } else {
                      await showExpeditionDetail(
                        Map<String, dynamic>.from(item),
                      );
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'detail',
                      child: Text('Historique et preuves'),
                    ),
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Modifier l’expédition'),
                    ),
                    if (item['paiement_statut'] != 'paiement_confirme')
                      PopupMenuItem(
                        value: 'payment',
                        child: Text(
                          item['paiement_statut'] == 'paiement_declare'
                              ? 'Confirmer le paiement'
                              : 'Marquer payé',
                        ),
                      ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}
