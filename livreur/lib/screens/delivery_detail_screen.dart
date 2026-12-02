import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:signature/signature.dart';

import '../providers/delivery_provider.dart';
import '../services/supabase_repository.dart';
import '../widgets/animated_button.dart';

class DeliveryDetailScreen extends StatefulWidget {
  const DeliveryDetailScreen({super.key, required this.expedition});
  final Map<String, dynamic> expedition;
  @override
  State<DeliveryDetailScreen> createState() => _DeliveryDetailScreenState();
}

class _DeliveryDetailScreenState extends State<DeliveryDetailScreen> {
  final receiver = TextEditingController();
  final comment = TextEditingController();
  final signature =
      SignatureController(penStrokeWidth: 3, penColor: const Color(0xFF111111));
  final picker = ImagePicker();
  XFile? photo;
  bool busy = false;

  @override
  void dispose() {
    receiver.dispose();
    comment.dispose();
    signature.dispose();
    super.dispose();
  }

  String get status {
    final value = widget.expedition['statuts'];
    return value is Map ? value['code']?.toString() ?? '' : '';
  }

  Future<void> capturePhoto() async {
    try {
      final result = await picker.pickImage(
          source: ImageSource.camera, imageQuality: 82, maxWidth: 1800);
      if (result != null && mounted) {
        setState(() => photo = result);
      }
    } catch (_) {
      if (mounted) {
        _message(
            'Ouverture de la caméra impossible. Vérifiez les autorisations de l’application.');
      }
    }
  }

  Future<void> _saveProofs() async {
    final api = SupabaseRepository();
    final id = widget.expedition['id'] as String;
    final name = receiver.text.trim();
    if (photo != null) {
      final bytes = await photo!.readAsBytes();
      final path = await api.televerserPreuve(
          expeditionId: id,
          bytes: bytes,
          fileName: photo!.name,
          mimeType: 'image/jpeg');
      await api.enregistrerPreuve(
          expeditionId: id,
          type: 'photo',
          storagePath: path,
          nomRecepteur: name);
    }
    if (signature.isNotEmpty) {
      final bytes = await signature.toPngBytes();
      if (bytes != null && bytes.isNotEmpty) {
        final path = await api.televerserPreuve(
            expeditionId: id,
            bytes: bytes,
            fileName: 'signature.png',
            mimeType: 'image/png');
        await api.enregistrerPreuve(
            expeditionId: id,
            type: 'signature',
            storagePath: path,
            nomRecepteur: name);
      }
    }
  }

  Future<bool> setStatus(String next) async {
    if (busy) return false;
    final delivered = next == 'arrivee_destination';
    if (delivered && receiver.text.trim().isEmpty) {
      _message('Saisissez le nom de la personne qui reçoit le colis.');
      return false;
    }
    if (delivered && photo == null && signature.isEmpty) {
      _message(
          'Ajoutez une photo de remise ou la signature du réceptionnaire.');
      return false;
    }
    if (next == 'echec_livraison' && comment.text.trim().isEmpty) {
      _message('Indiquez la raison de l’échec de livraison.');
      return false;
    }
    setState(() => busy = true);
    try {
      if (delivered) await _saveProofs();
      if (!mounted) return false;
      final success = await context.read<DeliveryProvider>().changeStatus(
            widget.expedition['id'] as String,
            next,
            comment.text.trim().isEmpty ? null : comment.text.trim(),
          );
      if (!mounted) return false;
      if (success) {
        Navigator.of(context).pop();
      } else {
        _message(context.read<DeliveryProvider>().error ??
            'Mise à jour impossible. Réessayez.');
      }
      return success;
    } catch (_) {
      if (mounted) {
        _message(
            'Enregistrement impossible. Vérifiez la connexion puis réessayez.');
      }
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  String _address(Object? value) {
    if (value is! Map) return 'Adresse non disponible';
    final line = [
      value['ligne1'],
      value['ligne2'],
      value['ville'],
      value['region'],
      value['code_postal'],
      value['pays']
    ]
        .where((part) => part != null && part.toString().trim().isNotEmpty)
        .join(', ');
    return line.isEmpty ? 'Adresse non disponible' : line;
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.expedition;
    final label = switch (status) {
      'en_attente_prise_en_charge' => 'Nouvelle mission',
      'attribue' => 'Livreur attribué',
      'pris_en_charge' => 'Colis récupéré',
      'en_cours_livraison' => 'En cours de livraison',
      'arrivee_destination' => 'Arrivé à destination',
      'terminee' => 'Réception confirmée',
      'echec_livraison' => 'Livraison échouée',
      'livre' => 'Livré',
      'annulee' => 'Annulée',
      _ => status,
    };
    final sender = item['expediteur'] as Map? ?? {};
    final recipient = item['destinataire'] as Map? ?? {};
    return Scaffold(
      appBar: AppBar(
          title: Text(
        item['numero_suivi']?.toString() ?? 'Détail du colis',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      )),
      body: ListView(
          padding: EdgeInsets.fromLTRB(
              MediaQuery.sizeOf(context).width < 420 ? 12 : 16,
              4,
              MediaQuery.sizeOf(context).width < 420 ? 12 : 16,
              24),
          children: [
            Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: const LinearGradient(
                        colors: [Color(0xFFFF6B00), Color(0xFF111111)])),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('EXPÉDITION',
                          style: TextStyle(
                              color: Color(0xFFFFF1E6),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2)),
                      const SizedBox(height: 8),
                      Text(item['numero_suivi']?.toString() ?? '—',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Text(item['description_contenu']?.toString() ?? 'Colis',
                          style: const TextStyle(color: Color(0xFFFFF1E6))),
                      const SizedBox(height: 12),
                      Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 11, vertical: 6),
                          decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .14),
                              borderRadius: BorderRadius.circular(20)),
                          child: Text(label,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700)))
                    ])),
            const SizedBox(height: 16),
            _InfoCard(
                icon: Icons.person_outline_rounded,
                title: 'Expéditeur',
                value: '${sender['nom'] ?? '—'} · ${sender['telephone'] ?? ''}',
                color: const Color(0xFFFF6B00)),
            const SizedBox(height: 10),
            _InfoCard(
                icon: Icons.person_pin_circle_outlined,
                title: 'Destinataire',
                value:
                    '${recipient['nom'] ?? '—'} · ${recipient['telephone'] ?? ''}',
                color: const Color(0xFF059669)),
            const SizedBox(height: 10),
            _InfoCard(
                icon: Icons.upload_rounded,
                title: 'Point de collecte',
                value: _address(item['adresse_expedition']),
                color: const Color(0xFFFF6B00)),
            const SizedBox(height: 10),
            _InfoCard(
                icon: Icons.flag_rounded,
                title: 'Destination',
                value: _address(item['adresse_destination']),
                color: const Color(0xFF059669)),
            const SizedBox(height: 10),
            Card(
                child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(children: [
                      const Icon(Icons.inventory_2_outlined,
                          color: Color(0xFFFF6B00)),
                      const SizedBox(width: 12),
                      const Expanded(
                          child: Text('Poids déclaré',
                              style: TextStyle(fontWeight: FontWeight.w600))),
                      Text(
                          item['poids_kg'] == null
                              ? '—'
                              : '${item['poids_kg']} kg',
                          style: const TextStyle(fontWeight: FontWeight.w800))
                    ]))),
            if (item['type_colis'] != null ||
                item['dimensions'] != null ||
                item['valeur_declaree'] != null)
              Card(
                  child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Détails du colis',
                                style: TextStyle(fontWeight: FontWeight.w800)),
                            if (item['type_colis'] != null)
                              Text('Type : ${item['type_colis']}'),
                            if (item['dimensions'] is Map)
                              Text('Dimensions (cm) : ${item['dimensions']}'),
                            if (item['valeur_declaree'] != null)
                              Text(
                                  'Valeur déclarée : ${item['valeur_declaree']} XOF'),
                          ]))),
            if (status == 'en_cours_livraison') ...[
              const SizedBox(height: 18),
              Card(
                  child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Confirmation de remise',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            const Text(
                                'Enregistrez le réceptionnaire et une preuve avant de signaler l’arrivée. Le destinataire confirmera officiellement la réception.',
                                style: TextStyle(
                                    color: Color(0xFF64748B), height: 1.45)),
                            const SizedBox(height: 16),
                            TextField(
                                controller: receiver,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(
                                    labelText: 'Nom du réceptionnaire',
                                    prefixIcon:
                                        Icon(Icons.person_outline_rounded))),
                            const SizedBox(height: 12),
                            TextField(
                                controller: comment,
                                maxLines: 2,
                                decoration: const InputDecoration(
                                    labelText: 'Note (facultatif)',
                                    prefixIcon: Icon(Icons.notes_rounded))),
                            const SizedBox(height: 14),
                            OutlinedButton.icon(
                                onPressed: busy ? null : capturePhoto,
                                icon: Icon(photo == null
                                    ? Icons.camera_alt_outlined
                                    : Icons.check_circle_outline_rounded),
                                label: Text(photo == null
                                    ? 'Ajouter une photo de remise'
                                    : 'Photo ajoutée · ${photo!.name}')),
                            const SizedBox(height: 14),
                            const Text('Signature du réceptionnaire',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                    height: 150,
                                    color: const Color(0xFFF8FAFC),
                                    child: Signature(
                                        controller: signature,
                                        backgroundColor:
                                            const Color(0xFFF8FAFC)))),
                            Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                    onPressed: busy ? null : signature.clear,
                                    icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18),
                                    label: const Text('Effacer')))
                          ]))),
            ],
            if (status == 'en_cours_livraison' ||
                status == 'echec_livraison') ...[
              const SizedBox(height: 12),
              if (status == 'echec_livraison')
                TextField(
                    controller: comment,
                    maxLines: 2,
                    decoration: const InputDecoration(
                        labelText: 'Motif de l’échec / note de reprise',
                        prefixIcon: Icon(Icons.report_problem_outlined))),
              if (status == 'echec_livraison') const SizedBox(height: 10),
              if (status == 'en_cours_livraison')
                AnimatedButton(
                    text: 'Signaler un échec de livraison',
                    icon: Icons.report_gmailerrorred_outlined,
                    backgroundColor: const Color(0xFFFF3B30),
                    onPressed: () => setStatus('echec_livraison')),
              if (status == 'echec_livraison')
                AnimatedButton(
                    text: 'Reprendre la livraison',
                    icon: Icons.replay_rounded,
                    onPressed: () => setStatus('en_cours_livraison')),
            ],
            if (status == 'attribue') ...[
              const SizedBox(height: 18),
              AnimatedButton(
                  text: 'Confirmer la collecte',
                  icon: Icons.inventory_2_rounded,
                  onPressed: () => setStatus('pris_en_charge'))
            ],
            if (status == 'en_attente_prise_en_charge') ...[
              const SizedBox(height: 18),
              AnimatedButton(
                  text: 'Confirmer la collecte et démarrer',
                  icon: Icons.inventory_2_rounded,
                  onPressed: () => setStatus('en_cours_livraison'))
            ],
            if (status == 'pris_en_charge') ...[
              const SizedBox(height: 18),
              AnimatedButton(
                  text: 'Démarrer la livraison',
                  icon: Icons.navigation_rounded,
                  onPressed: () => setStatus('en_cours_livraison'))
            ],
            if (status == 'en_cours_livraison') ...[
              const SizedBox(height: 12),
              AnimatedButton(
                  text: 'Signaler l’arrivée à destination',
                  icon: Icons.verified_rounded,
                  loadingText: 'Enregistrement…',
                  successText: 'Arrivée enregistrée',
                  onPressed: () => setStatus('arrivee_destination'))
            ],
            if (status == 'arrivee_destination')
              const Padding(
                  padding: EdgeInsets.only(top: 24),
                  child: Center(
                      child: Text(
                          'En attente de la confirmation du destinataire.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Color(0xFFFF6B00),
                              fontWeight: FontWeight.w700)))),
            if (status == 'terminee' || status == 'livre')
              const Padding(
                  padding: EdgeInsets.only(top: 24),
                  child: Center(
                      child: Text('Cette livraison est terminée.',
                          style: TextStyle(
                              color: Color(0xFF00C853),
                              fontWeight: FontWeight.w700)))),
          ]),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard(
      {required this.icon,
      required this.title,
      required this.value,
      required this.color});
  final IconData icon;
  final String title;
  final String value;
  final Color color;
  @override
  Widget build(BuildContext context) => Card(
      child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                    color: color.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(13)),
                child: Icon(icon, color: color)),
            const SizedBox(width: 13),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 5),
                  Text(value,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, height: 1.45))
                ]))
          ])));
}
