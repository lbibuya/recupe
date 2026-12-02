import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/client_auth.dart';
import '../widgets/animated_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool obscure = true;

  Future<void> resetPassword() async {
    final address = email.text.trim();
    if (!address.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saisissez votre adresse e-mail dans le champ de connexion.')));
      return;
    }
    try {
      await context.read<ClientAuth>().sendPasswordReset(address);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Si ce compte existe, un e-mail de réinitialisation a été envoyé.')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Envoi impossible. Vérifiez la configuration e-mail Supabase et réessayez.')));
    }
  }

  Future<void> showRegisterDialog() async {
    final formKey = GlobalKey<FormState>();
    final nom = TextEditingController();
    final phone = TextEditingController();
    final registerEmail = TextEditingController();
    final registerPassword = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        var registering = false;
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: const Text('Créer un compte client'),
            content: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nom,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Nom'),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Saisissez votre nom.'
                              : null,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Téléphone'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: registerEmail,
                      keyboardType: TextInputType.emailAddress,
                      decoration:
                          const InputDecoration(labelText: 'Adresse e-mail'),
                      validator: (value) {
                        final address = value?.trim() ?? '';
                        return address.contains('@') && address.contains('.')
                            ? null
                            : 'Saisissez une adresse e-mail valide.';
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: registerPassword,
                      obscureText: true,
                      decoration:
                          const InputDecoration(labelText: 'Mot de passe'),
                      validator: (value) => (value?.length ?? 0) >= 8
                          ? null
                          : 'Le mot de passe doit contenir au moins 8 caractères.',
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed:
                    registering ? null : () => Navigator.pop(dialogContext),
                child: const Text('Annuler'),
              ),
              FilledButton(
                onPressed: registering
                    ? null
                    : () async {
                        if (!(formKey.currentState?.validate() ?? false)) {
                          return;
                        }
                        setDialogState(() => registering = true);
                        final auth = context.read<ClientAuth>();
                        final created = await auth.register(
                          email: registerEmail.text.trim(),
                          password: registerPassword.text,
                          nom: nom.text.trim(),
                          telephone: phone.text.trim(),
                        );
                        if (!dialogContext.mounted) return;
                        setDialogState(() => registering = false);
                        if (!created) {
                          ScaffoldMessenger.of(dialogContext).showSnackBar(
                            SnackBar(
                              content: Text(
                                auth.error ?? 'La création du compte a échoué.',
                              ),
                            ),
                          );
                          return;
                        }
                        Navigator.pop(dialogContext);
                        if (!mounted) return;
                        setState(() {
                          email.text = registerEmail.text.trim();
                          password.clear();
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              auth.needsEmailConfirmation
                                  ? 'Compte créé. Confirmez votre adresse e-mail, puis connectez-vous avec ce compte.'
                                  : 'Compte créé et connecté.',
                            ),
                          ),
                        );
                      },
                child: registering
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Créer mon compte'),
              ),
            ],
          ),
        );
      },
    );
    nom.dispose();
    phone.dispose();
    registerEmail.dispose();
    registerPassword.dispose();
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<ClientAuth>();
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const CircleAvatar(
                      radius: 28,
                      backgroundColor: Color(0xFFFF6B00),
                      child: Icon(
                        Icons.local_shipping_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Connexion client',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 22),
                    if (auth.error != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEBEE),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          auth.error!,
                          style: const TextStyle(color: Color(0xFFFF3B30)),
                        ),
                      ),
                    TextField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Adresse e-mail',
                        prefixIcon: Icon(Icons.alternate_email),
                        filled: true,
                        fillColor: Color(0xFFF8F9FA),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: password,
                      obscureText: obscure,
                      decoration: InputDecoration(
                        labelText: 'Mot de passe',
                        prefixIcon: const Icon(Icons.lock_outline),
                        filled: true,
                        fillColor: const Color(0xFFF8F9FA),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => obscure = !obscure),
                          icon: Icon(
                            obscure ? Icons.visibility : Icons.visibility_off,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    AnimatedButton(
                      text: 'Se connecter',
                      onPressed: () =>
                          auth.signIn(email.text.trim(), password.text),
                    ),
                    TextButton(onPressed: resetPassword, child: const Text('Mot de passe oublié ?')),
                    const SizedBox(height: 14),
                    const Text(
                      'Nouveau client ? Créez votre compte personnel.',
                      textAlign: TextAlign.center,
                    ),
                    TextButton.icon(
                      onPressed: showRegisterDialog,
                      icon: const Icon(Icons.person_add_alt_1),
                      label: const Text('Créer un compte client'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
