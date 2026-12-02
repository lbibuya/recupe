part of 'admin_shell.dart';

class _Attributions extends StatelessWidget {
  const _Attributions({
    required this.api,
    required this.expeditions,
    required this.livreurs,
    required this.onChanged,
  });
  final SupabaseRepository api;
  final SupabaseRows expeditions;
  final SupabaseRows livreurs;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final candidates = expeditions.where((item) {
      final code = (item['statuts'] as Map?)?['code'];
      return [
            'en_attente_attribution',
            'enregistre',
            'en_attente_prise_en_charge',
          ].contains(code) &&
          item['paiement_statut'] == 'paiement_confirme';
    }).toList();
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          'Attributions',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        if (candidates.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(30),
              child: Center(child: Text('Aucune expédition à attribuer')),
            ),
          ),
        for (final item in candidates)
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.link_outlined,
                color: Color(0xFFFF6B00),
              ),
              title: Text(item['numero_suivi']?.toString() ?? ''),
              subtitle: Text(
                item['description_contenu']?.toString() ?? 'Colis',
              ),
              trailing: PopupMenuButton<String>(
                tooltip: 'Attribuer à',
                icon: const Icon(Icons.person_add_alt_1),
                itemBuilder: (_) => livreurs
                    .where((courier) {
                      final profile = courier['profiles'] as Map? ?? {};
                      return courier['disponible'] == true &&
                          profile['actif'] != false;
                    })
                    .map(
                      (courier) => PopupMenuItem(
                        value: courier['id'].toString(),
                        child: Text(
                          (courier['profiles'] as Map?)?['nom']?.toString() ??
                              'Livreur',
                        ),
                      ),
                    )
                    .toList(),
                onSelected: (courierId) async {
                  try {
                    await api.createAttribution({
                      'expedition_id': item['id'],
                      'livreur_id': courierId,
                    });
                    await onChanged();
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Attribution impossible. Réessayez.'),
                        ),
                      );
                    }
                  }
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _Couriers extends StatefulWidget {
  const _Couriers({
    required this.api,
    required this.items,
    required this.onChanged,
  });
  final SupabaseRepository api;
  final SupabaseRows items;
  final Future<void> Function() onChanged;

  @override
  State<_Couriers> createState() => _CouriersState();
}

class _CouriersState extends State<_Couriers> {
  Future<void> createCourier() async {
    final name = TextEditingController();
    final email = TextEditingController();
    final phone = TextEditingController();
    final password = TextEditingController();
    final zone = TextEditingController();
    final plate = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final created = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Créer un livreur'),
        content: SizedBox(
          width: 460,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _requiredField(name, 'Nom complet'),
                  _requiredField(
                    email,
                    'Adresse e-mail',
                    type: TextInputType.emailAddress,
                    email: true,
                  ),
                  _requiredField(
                    password,
                    'Mot de passe (8 caractères minimum)',
                    obscure: true,
                    minLength: 8,
                  ),
                  TextField(
                    controller: phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Téléphone'),
                  ),
                  TextField(
                    controller: zone,
                    decoration: const InputDecoration(
                      labelText: 'Zone d’affectation',
                    ),
                  ),
                  TextField(
                    controller: plate,
                    decoration: const InputDecoration(
                      labelText: 'Immatriculation',
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Selon la configuration Supabase, le livreur devra confirmer son adresse e-mail avant de se connecter.',
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                await widget.api.createLivreur({
                  'nom': name.text.trim(),
                  'email': email.text.trim(),
                  'password': password.text,
                  'telephone':
                      phone.text.trim().isEmpty ? null : phone.text.trim(),
                  'zone_affectation':
                      zone.text.trim().isEmpty ? null : zone.text.trim(),
                  'immatriculation':
                      plate.text.trim().isEmpty ? null : plate.text.trim(),
                });
                if (context.mounted) Navigator.pop(context, true);
              } catch (exception) {
                if (context.mounted) {
                  final reason = switch (exception) {
                    AuthException(:final message)
                        when message.toLowerCase().contains('already') &&
                            message.toLowerCase().contains('registered') =>
                      'Cette adresse e-mail possède déjà un compte.',
                    AuthException(:final message)
                        when message.toLowerCase().contains('password') =>
                      'Le mot de passe ne respecte pas les règles de Supabase.',
                    AuthException(:final message)
                        when message.toLowerCase().contains('email_address_not_authorized') =>
                      'Supabase refuse l envoi a cette adresse. Desactive Confirm email ou configure SMTP.',
                    AuthException(:final message)
                        when message.toLowerCase().contains('over_email_send_rate_limit') =>
                      'Limite d envoi Supabase atteinte. Desactive Confirm email ou configure SMTP.',
                    AuthException(:final message) => message,
                    PostgrestException(:final message)
                        when message.contains('ACCES_INTERDIT') =>
                      'La session actuelle n’a pas le rôle administrateur.',
                    PostgrestException(:final message)
                        when message.contains('PROFIL_INTROUVABLE') =>
                      'Compte Auth cree, mais profil SQL introuvable. Verifie les migrations Auth.',
                    PostgrestException(:final message) => message,
                    _ => exception.toString(),
                  };
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Création refusée pour ${email.text.trim()} : $reason',
                      ),
                    ),
                  );
                }
              }
            },
            child: const Text('Créer'),
          ),
        ],
      ),
    );
    name.dispose();
    email.dispose();
    phone.dispose();
    password.dispose();
    zone.dispose();
    plate.dispose();
    if (created == true) {
      await widget.onChanged();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Compte livreur créé. Il peut se connecter avec les identifiants saisis; une confirmation e-mail peut être requise.',
            ),
          ),
        );
      }
    }
  }

  Future<void> editCourier(Map courier) async {
    final zone = TextEditingController(
      text: courier['zone_affectation']?.toString() ?? '',
    );
    final plate = TextEditingController(
      text: courier['immatriculation']?.toString() ?? '',
    );
    final profile = courier['profiles'] as Map? ?? {};
    var available = courier['disponible'] == true;
    var active = profile['actif'] == true;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(profile['nom']?.toString() ?? 'Modifier le livreur'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: zone,
                  decoration: const InputDecoration(labelText: 'Zone'),
                ),
                TextField(
                  controller: plate,
                  decoration: const InputDecoration(
                    labelText: 'Immatriculation',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Disponible'),
                  value: available,
                  onChanged: (value) => setDialogState(() => available = value),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Compte actif'),
                  value: active,
                  onChanged: (value) => setDialogState(() => active = value),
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
                try {
                  await widget.api.updateLivreur(courier['id'].toString(), {
                    'zone_affectation': zone.text.trim(),
                    'immatriculation': plate.text.trim(),
                    'disponible': available,
                    'actif': active,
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
      ),
    );
    zone.dispose();
    plate.dispose();
    if (saved == true) await widget.onChanged();
  }

  Widget _requiredField(
    TextEditingController controller,
    String label, {
    bool obscure = false,
    TextInputType? type,
    bool email = false,
    int? minLength,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: type,
      decoration: InputDecoration(labelText: label),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty) return 'Champ obligatoire';
        if (email && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
          return 'Adresse e-mail invalide';
        }
        if (minLength != null && (value?.length ?? 0) < minLength) {
          return 'Au moins $minLength caractères';
        }
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Livreurs',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
            ),
            FilledButton.icon(
              onPressed: createCourier,
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Créer un livreur'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (widget.items.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(30),
              child: Text('Aucun livreur enregistré'),
            ),
          )
        else
          for (final item in widget.items)
            Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFFFF1E6),
                  child: Icon(
                    Icons.local_shipping_outlined,
                    color: Color(0xFFFF6B00),
                  ),
                ),
                title: Text(
                  (item['profiles'] as Map?)?['nom']?.toString() ?? 'Livreur',
                ),
                subtitle: Text(
                  '${item['zone_affectation'] ?? 'Zone non définie'} · ${item['immatriculation'] ?? 'Sans plaque'}\n'
                  '${item['disponible'] == true ? 'Disponible' : 'Indisponible'} · '
                  '${(item['profiles'] as Map?)?['actif'] == true ? 'Compte actif' : 'Compte désactivé'}',
                ),
                isThreeLine: true,
                trailing: IconButton(
                  tooltip: 'Modifier le livreur',
                  onPressed: () => editCourier(Map<String, dynamic>.from(item)),
                  icon: const Icon(Icons.edit_outlined),
                ),
              ),
            ),
      ],
    );
  }
}
