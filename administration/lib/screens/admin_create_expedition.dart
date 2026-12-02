part of 'admin_shell.dart';

class _DeliveryAddressControllers {
  final line = TextEditingController();
  final city = TextEditingController();
  final province = TextEditingController();
  final commune = TextEditingController();
  final quartier = TextEditingController();
  final avenue = TextEditingController();
  final parcel = TextEditingController();
  final phone = TextEditingController();
  final instructions = TextEditingController();

  Map<String, dynamic> toPayload() => {
        'ligne1': line.text.trim(),
        'ville': city.text.trim(),
        'province': province.text.trim(),
        'commune': commune.text.trim(),
        'quartier': quartier.text.trim(),
        'avenue': avenue.text.trim(),
        'numero_parcelle': parcel.text.trim(),
        'telephone': phone.text.trim(),
        'instructions': instructions.text.trim(),
        'pays': 'Burkina Faso',
      };

  void dispose() {
    line.dispose();
    city.dispose();
    province.dispose();
    commune.dispose();
    quartier.dispose();
    avenue.dispose();
    parcel.dispose();
    phone.dispose();
    instructions.dispose();
  }
}

class _CreateExpedition extends StatelessWidget {
  const _CreateExpedition({
    required this.step,
    required this.clients,
    required this.livreurs,
    required this.senderId,
    required this.receiverId,
    required this.courierId,
    required this.clientSearch,
    required this.pickup,
    required this.destination,
    required this.description,
    required this.weight,
    required this.type,
    required this.length,
    required this.width,
    required this.height,
    required this.value,
    required this.fee,
    required this.amountPaid,
    required this.reference,
    required this.paymentMode,
    required this.paymentConfirmed,
    required this.paymentDate,
    required this.onClientSearch,
    required this.onSender,
    required this.onReceiver,
    required this.onCourier,
    required this.onPaymentMode,
    required this.onPaymentConfirmed,
    required this.onPaymentDate,
    required this.onStep,
    required this.onCreate,
  });
  final int step;
  final SupabaseRows clients;
  final SupabaseRows livreurs;
  final String senderId;
  final String receiverId;
  final String courierId;
  final String clientSearch;
  final _DeliveryAddressControllers pickup;
  final _DeliveryAddressControllers destination;
  final TextEditingController description;
  final TextEditingController weight;
  final TextEditingController type;
  final TextEditingController length;
  final TextEditingController width;
  final TextEditingController height;
  final TextEditingController value;
  final TextEditingController fee;
  final TextEditingController amountPaid;
  final TextEditingController reference;
  final String paymentMode;
  final bool paymentConfirmed;
  final DateTime? paymentDate;
  final ValueChanged<String> onClientSearch;
  final ValueChanged<String> onSender;
  final ValueChanged<String> onReceiver;
  final ValueChanged<String> onCourier;
  final ValueChanged<String> onPaymentMode;
  final ValueChanged<bool> onPaymentConfirmed;
  final ValueChanged<DateTime?> onPaymentDate;
  final ValueChanged<int> onStep;
  final Future<bool> Function() onCreate;

  String _clientLabel(dynamic client) {
    final profile = client['profiles'] as Map? ?? {};
    return [
      profile['nom']?.toString(),
      profile['telephone']?.toString(),
      client['id']?.toString(),
    ].where((value) => value != null && value.trim().isNotEmpty).join(' · ');
  }

  Widget _addressFields(
    String title,
    _DeliveryAddressControllers address,
    IconData icon,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        TextField(
          controller: address.line,
          decoration: InputDecoration(
            labelText: 'Adresse précise *',
            prefixIcon: Icon(icon),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: address.city,
          decoration: const InputDecoration(labelText: 'Ville *'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: address.province,
          decoration: const InputDecoration(labelText: 'Province / région'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: address.commune,
          decoration: const InputDecoration(labelText: 'Commune'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: address.quartier,
          decoration: const InputDecoration(labelText: 'Quartier / secteur'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: address.avenue,
          decoration: const InputDecoration(labelText: 'Avenue / rue'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: address.parcel,
          decoration: const InputDecoration(labelText: 'Parcelle / numéro'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: address.phone,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'Téléphone sur place'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: address.instructions,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Instructions d’accès'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final term = clientSearch.trim().toLowerCase();
    final filteredClients = clients.where((client) {
      final profile = client['profiles'] as Map? ?? {};
      final searchable =
          '${profile['nom'] ?? ''} ${profile['telephone'] ?? ''} ${profile['id'] ?? ''} ${client['id'] ?? ''}'
              .toLowerCase();
      return term.isEmpty || searchable.contains(term);
    }).toList();
    final availableCouriers = livreurs.where((courier) {
      final profile = courier['profiles'] as Map? ?? {};
      return courier['disponible'] == true && profile['actif'] != false;
    }).toList();
    final senderExists = filteredClients.any(
      (client) => client['id'].toString() == senderId,
    );
    final receiverExists = filteredClients.any(
      (client) => client['id'].toString() == receiverId,
    );
    final courierExists = availableCouriers.any(
      (courier) => courier['id'].toString() == courierId,
    );
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      transitionBuilder: (child, animation) => SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(.12, 0),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
      child: Card(
        key: ValueKey(step),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LinearProgressIndicator(
                value: (step + 1) / 3,
                color: const Color(0xFFFF6B00),
                backgroundColor: const Color(0xFFE0E0E0),
              ),
              const SizedBox(height: 16),
              Text(
                'Étape ${step + 1} sur 3',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              if (step == 0) ...[
                TextField(
                  onChanged: onClientSearch,
                  decoration: const InputDecoration(
                    labelText: 'Rechercher un client (nom, téléphone ou ID)',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: senderExists ? senderId : null,
                  decoration: const InputDecoration(
                    labelText: 'Expéditeur client *',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  items: filteredClients
                      .map(
                        (client) => DropdownMenuItem(
                          value: client['id'].toString(),
                          child: Text(_clientLabel(client),
                              overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => onSender(value ?? ''),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: receiverExists ? receiverId : null,
                  decoration: const InputDecoration(
                    labelText: 'Destinataire client *',
                    prefixIcon: Icon(Icons.person_pin_circle_outlined),
                  ),
                  items: filteredClients
                      .map(
                        (client) => DropdownMenuItem(
                          value: client['id'].toString(),
                          child: Text(_clientLabel(client),
                              overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => onReceiver(value ?? ''),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: courierExists ? courierId : null,
                  decoration: const InputDecoration(
                    labelText: 'Livreur disponible *',
                    prefixIcon: Icon(Icons.delivery_dining_outlined),
                  ),
                  items: availableCouriers
                      .map(
                        (courier) => DropdownMenuItem(
                          value: courier['id'].toString(),
                          child: Text(
                            (courier['profiles'] as Map?)?['nom']?.toString() ??
                                'Livreur',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => onCourier(value ?? ''),
                ),
              ],
              if (step == 1) ...[
                _addressFields(
                  'Adresse de collecte (expéditeur)',
                  pickup,
                  Icons.location_on_outlined,
                ),
                const SizedBox(height: 12),
                _addressFields(
                  'Adresse de destination (destinataire)',
                  destination,
                  Icons.flag_outlined,
                ),
              ],
              if (step == 2) ...[
                TextField(
                  controller: description,
                  decoration: const InputDecoration(
                    labelText: 'Description du colis',
                    prefixIcon: Icon(Icons.inventory_2_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: type,
                  decoration: const InputDecoration(labelText: 'Type de colis'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: weight,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Poids (kg)',
                    prefixIcon: Icon(Icons.scale_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Dimensions (cm, facultatif)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                        child: TextField(
                            controller: length,
                            keyboardType: TextInputType.number,
                            decoration:
                                const InputDecoration(labelText: 'Longueur'))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: TextField(
                            controller: width,
                            keyboardType: TextInputType.number,
                            decoration:
                                const InputDecoration(labelText: 'Largeur'))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: TextField(
                            controller: height,
                            keyboardType: TextInputType.number,
                            decoration:
                                const InputDecoration(labelText: 'Hauteur'))),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: value,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      const InputDecoration(labelText: 'Valeur déclarée (XOF)'),
                ),
                const Divider(height: 28),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Paiement (activation après paiement intégral confirmé)',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: fee,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Frais de livraison (XOF) *'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: amountPaid,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Montant payé (XOF)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: paymentMode,
                  decoration:
                      const InputDecoration(labelText: 'Mode de paiement'),
                  items: const [
                    DropdownMenuItem(value: 'especes', child: Text('Espèces')),
                    DropdownMenuItem(
                        value: 'mobile_money', child: Text('Mobile Money')),
                    DropdownMenuItem(
                        value: 'virement', child: Text('Virement')),
                    DropdownMenuItem(value: 'carte', child: Text('Carte')),
                    DropdownMenuItem(value: 'autre', child: Text('Autre')),
                  ],
                  onChanged: (value) => onPaymentMode(value ?? 'autre'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: reference,
                  decoration:
                      const InputDecoration(labelText: 'Référence de paiement'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: paymentDate ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    onPaymentDate(date);
                  },
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(
                    paymentDate == null
                        ? 'Date du paiement (aujourd’hui par défaut)'
                        : 'Paiement du ${paymentDate!.day}/${paymentDate!.month}/${paymentDate!.year}',
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: paymentConfirmed,
                  onChanged: (value) => onPaymentConfirmed(value ?? false),
                  title: const Text(
                      'Paiement reçu et vérifié par l’administration'),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (step > 0)
                    TextButton(
                      onPressed: () => onStep(step - 1),
                      child: const Text('Précédent'),
                    ),
                  const SizedBox(width: 8),
                  AnimatedButton(
                    text: step == 2 ? 'Créer l’expédition' : 'Continuer',
                    onPressed: () async {
                      if (step < 2) {
                        if (step == 0 &&
                            (senderId.isEmpty ||
                                receiverId.isEmpty ||
                                courierId.isEmpty)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'Sélectionnez les deux clients et un livreur disponible.'),
                            ),
                          );
                          return false;
                        }
                        if (step == 1 &&
                            (pickup.line.text.trim().isEmpty ||
                                pickup.city.text.trim().isEmpty ||
                                destination.line.text.trim().isEmpty ||
                                destination.city.text.trim().isEmpty)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'Renseignez les deux adresses précises et les villes.'),
                            ),
                          );
                          return false;
                        }
                        onStep(step + 1);
                        return true;
                      }
                      return onCreate();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
