import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/supabase_repository.dart';

const _orange = Color(0xFFFF6B00);

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _repository = SupabaseRepository();
  late Future<Map<String, dynamic>> _profile;

  @override
  void initState() {
    super.initState();
    _profile = _repository.monProfilLivreur();
  }

  Future<void> _refresh() async {
    final request = _repository.monProfilLivreur();
    setState(() => _profile = request);
    await request;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
        future: _profile,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.cloud_off_rounded,
                      size: 42, color: Color(0xFF64748B)),
                  const SizedBox(height: 12),
                  const Text('Impossible de charger votre profil.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _refresh,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Réessayer'),
                  ),
                ]),
              ),
            );
          }

          final data = snapshot.data!;
          final rawName = data['nom']?.toString().trim() ?? '';
          final name = rawName.isEmpty ? 'Livreur' : rawName;
          final email = Supabase.instance.client.auth.currentUser?.email ?? '—';
          final available = data['disponible'] == true;

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: const LinearGradient(
                      colors: [_orange, Color(0xFF111111)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(children: [
                    CircleAvatar(
                      radius: 38,
                      backgroundColor: Colors.white.withValues(alpha: .18),
                      child: const Icon(Icons.person_rounded,
                          size: 42, color: Colors.white),
                    ),
                    const SizedBox(height: 12),
                    Text(name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(email,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFFFFF1E6))),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .15),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text(available ? 'Disponible' : 'Indisponible',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ),
                const SizedBox(height: 22),
                const Text('Mes informations',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                _ProfileCard(children: [
                  _ProfileRow(icon: Icons.badge_outlined, label: 'Nom complet', value: name),
                  _ProfileRow(icon: Icons.email_outlined, label: 'Adresse e-mail', value: email),
                  _ProfileRow(
                      icon: Icons.phone_outlined,
                      label: 'Téléphone',
                      value: data['telephone']?.toString() ?? 'Non renseigné'),
                  _ProfileRow(
                      icon: Icons.location_on_outlined,
                      label: 'Zone affectée',
                      value: data['zone_affectation']?.toString() ?? 'Non renseignée'),
                  _ProfileRow(
                      icon: Icons.directions_bike_outlined,
                      label: 'Immatriculation',
                      value: data['immatriculation']?.toString() ?? 'Non renseignée'),
                ]),
                const SizedBox(height: 12),
                const Text(
                    'Pour modifier vos informations, contactez l’administration.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
              ],
            ),
          );
        },
      );
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              const Divider(height: 1, indent: 54, endIndent: 16),
          ],
        ]),
      );
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          Icon(icon, color: _orange, size: 21),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
              const SizedBox(height: 3),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
            ]),
          ),
        ]),
      );
}
