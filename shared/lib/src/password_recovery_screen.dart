import 'package:flutter/material.dart';

class PasswordRecoveryScreen extends StatefulWidget {
  const PasswordRecoveryScreen({super.key, required this.onSubmit});

  final Future<void> Function(String password) onSubmit;

  @override
  State<PasswordRecoveryScreen> createState() => _PasswordRecoveryScreenState();
}

class _PasswordRecoveryScreenState extends State<PasswordRecoveryScreen> {
  final password = TextEditingController();
  final confirmation = TextEditingController();
  bool busy = false;
  String? error;

  @override
  void dispose() {
    password.dispose();
    confirmation.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (password.text.length < 8) {
      setState(() => error = 'Utilisez au moins 8 caractères.');
      return;
    }
    if (password.text != confirmation.text) {
      setState(() => error = 'Les deux mots de passe ne correspondent pas.');
      return;
    }
    setState(() { busy = true; error = null; });
    try {
      await widget.onSubmit(password.text);
    } catch (_) {
      if (mounted) setState(() => error = 'Le changement a échoué. Ouvrez de nouveau le lien reçu par e-mail.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Nouveau mot de passe')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Choisissez un nouveau mot de passe pour votre compte.'),
                const SizedBox(height: 16),
                TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Nouveau mot de passe')),
                const SizedBox(height: 12),
                TextField(controller: confirmation, obscureText: true, decoration: const InputDecoration(labelText: 'Confirmer le mot de passe'), onSubmitted: (_) => submit()),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
                const SizedBox(height: 16),
                FilledButton(onPressed: busy ? null : submit, child: busy ? const CircularProgressIndicator() : const Text('Enregistrer le mot de passe')),
              ]),
            ),
          ),
        ),
      );
}
