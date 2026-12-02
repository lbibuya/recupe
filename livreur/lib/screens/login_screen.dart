import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/animated_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final formKey = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  bool obscurePassword = true;
  String? emailError;
  String? passwordError;

  Future<void> resetPassword() async {
    final address = email.text.trim();
    if (!address.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saisissez votre adresse e-mail.')));
      return;
    }
    try {
      await context.read<AuthProvider>().sendPasswordReset(address);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Si ce compte existe, un e-mail de réinitialisation a été envoyé.')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Envoi impossible. Vérifiez la configuration e-mail Supabase et réessayez.')));
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(26, 30, 26, 24),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFFF6B00), Color(0xFF111111)]),
                      ),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: .15),
                                    borderRadius: BorderRadius.circular(18)),
                                child: const Icon(Icons.local_shipping_rounded,
                                    color: Colors.white, size: 29)),
                            const SizedBox(height: 24),
                            const Text('LIVRAISON · ESPACE ÉQUIPE',
                                style: TextStyle(
                                    color: Color(0xFFFFF1E6),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.4)),
                            const SizedBox(height: 8),
                            const Text('Vos tournées,\nen toute simplicité.',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 27,
                                    height: 1.15,
                                    fontWeight: FontWeight.w800)),
                            const SizedBox(height: 10),
                            const Text(
                                'Connectez-vous pour consulter vos colis attribués.',
                                style: TextStyle(
                                    color: Color(0xFFFFF1E6), height: 1.5)),
                          ]),
                    ),
                    const SizedBox(height: 18),
                    Card(
                        child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Form(
                                key: formKey,
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Text('Connexion livreur',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleLarge
                                              ?.copyWith(
                                                  fontWeight: FontWeight.w800)),
                                      const SizedBox(height: 6),
                                      Text(
                                          'Votre compte est créé par l’administration. Utilisez l’adresse e-mail et le mot de passe qui vous ont été communiqués.',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.copyWith(
                                                  color:
                                                      colors.onSurfaceVariant)),
                                      const SizedBox(height: 20),
                                      if (auth.error != null) ...[
                                        Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                                color: colors.errorContainer,
                                                borderRadius:
                                                    BorderRadius.circular(12)),
                                            child: Text(auth.error!,
                                                style: TextStyle(
                                                    color: colors
                                                        .onErrorContainer),
                                                textAlign: TextAlign.center)),
                                        const SizedBox(height: 16),
                                      ],
                                      TextFormField(
                                        controller: email,
                                        keyboardType:
                                            TextInputType.emailAddress,
                                        textInputAction: TextInputAction.next,
                                        autofillHints: const [
                                          AutofillHints.username,
                                          AutofillHints.email
                                        ],
                                        onChanged: (value) {
                                          setState(() {
                                            emailError = value.contains('@') &&
                                                    value.contains('.')
                                                ? null
                                                : 'Saisissez une adresse e-mail valide.';
                                          });
                                        },
                                        decoration: InputDecoration(
                                          labelText: 'Adresse e-mail',
                                          floatingLabelBehavior:
                                              FloatingLabelBehavior.auto,
                                          prefixIcon: const Icon(
                                              Icons.alternate_email_rounded),
                                          errorText: emailError,
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            borderSide: const BorderSide(
                                                color: Color(0xFFE0E0E0)),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            borderSide: const BorderSide(
                                                color: Color(0xFFFF6B00),
                                                width: 2),
                                          ),
                                        ),
                                        validator: (value) {
                                          final text = value?.trim() ?? '';
                                          return text.contains('@') &&
                                                  text.contains('.')
                                              ? null
                                              : 'Saisissez une adresse e-mail valide.';
                                        },
                                      ),
                                      const SizedBox(height: 14),
                                      TextFormField(
                                        controller: password,
                                        obscureText: obscurePassword,
                                        textInputAction: TextInputAction.done,
                                        autofillHints: const [
                                          AutofillHints.password
                                        ],
                                        onChanged: (value) => setState(() =>
                                            passwordError = value.isEmpty
                                                ? 'Saisissez votre mot de passe.'
                                                : null),
                                        onFieldSubmitted: (_) => _submit(auth),
                                        decoration: InputDecoration(
                                          labelText: 'Mot de passe',
                                          floatingLabelBehavior:
                                              FloatingLabelBehavior.auto,
                                          prefixIcon: const Icon(
                                              Icons.lock_outline_rounded),
                                          errorText: passwordError,
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            borderSide: const BorderSide(
                                                color: Color(0xFFE0E0E0)),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            borderSide: const BorderSide(
                                                color: Color(0xFFFF6B00),
                                                width: 2),
                                          ),
                                          suffixIcon: IconButton(
                                            tooltip: obscurePassword
                                                ? 'Afficher le mot de passe'
                                                : 'Masquer le mot de passe',
                                            onPressed: () => setState(() =>
                                                obscurePassword =
                                                    !obscurePassword),
                                            icon: Icon(obscurePassword
                                                ? Icons.visibility_outlined
                                                : Icons
                                                    .visibility_off_outlined),
                                          ),
                                        ),
                                        validator: (value) => (value
                                                    ?.isNotEmpty ??
                                                false)
                                            ? null
                                            : 'Saisissez votre mot de passe.',
                                      ),
                                      const SizedBox(height: 20),
                                      AnimatedButton(
                                        text: 'Se connecter',
                                        icon: Icons.login_rounded,
                                        onPressed: () => _submit(auth),
                                      ),
                                      TextButton(onPressed: resetPassword, child: const Text('Mot de passe oublié ?')),
                                      const SizedBox(height: 14),
                                      Text(
                                          'Accès réservé aux comptes livreur actifs. Une confirmation d’e-mail peut être demandée avant la première connexion.',
                                          textAlign: TextAlign.center,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelMedium
                                              ?.copyWith(
                                                  color:
                                                      colors.onSurfaceVariant)),
                                    ])))),
                  ]),
            ),
          ),
        ),
      ),
    );
  }

  Future<bool> _submit(AuthProvider auth) async {
    if (!(formKey.currentState?.validate() ?? false)) return false;
    return auth.signIn(email.text.trim(), password.text);
  }
}
