import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fasocolis_shared/fasocolis_shared.dart';

import '../services/supabase_repository.dart';

class ClientAuth extends ChangeNotifier {
  bool loading = true;
  bool isClient = false;
  bool needsEmailConfirmation = false;
  bool needsPasswordUpdate = false;
  String? error;
  late final StreamSubscription<AuthState> _authSubscription;

  Future<void> sendPasswordReset(String email) => Supabase.instance.client.auth
      .resetPasswordForEmail(email.trim(), redirectTo: AppEnvironment.passwordResetRedirectTo);

  Future<void> updatePassword(String password) async {
    await Supabase.instance.client.auth.updateUser(UserAttributes(password: password));
    needsPasswordUpdate = false;
    final id = Supabase.instance.client.auth.currentUser?.id;
    if (id != null) await checkRole(id);
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }

  ClientAuth() {
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((state) {
      if (state.event == AuthChangeEvent.passwordRecovery) {
        needsPasswordUpdate = true;
        loading = false;
        notifyListeners();
      }
    });
    _restore();
  }

  Future<void> _restore() async {
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session != null) await checkRole(session.user.id);
    } on AuthException {
      error = 'Votre session a expiré. Connectez-vous avec votre compte.';
      await Supabase.instance.client.auth.signOut();
    } on PostgrestException {
      error = 'La session n’a pas pu être vérifiée. Connectez-vous à nouveau.';
      await Supabase.instance.client.auth.signOut();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> signIn(String email, String password) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final response = await Supabase.instance.client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      final allowed = await checkRole(response.user!.id);
      if (!allowed) error = 'Ce compte n’est pas un compte client actif.';
      return allowed;
    } on AuthException catch (exception) {
      error = exception.message;
      isClient = false;
      return false;
    } on PostgrestException catch (exception) {
      error = 'Impossible de vérifier le compte : ${exception.message}';
      isClient = false;
      await Supabase.instance.client.auth.signOut();
      return false;
    } catch (exception) {
      error = 'Connexion impossible : $exception';
      isClient = false;
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String nom,
    required String telephone,
  }) async {
    loading = true;
    error = null;
    needsEmailConfirmation = false;
    notifyListeners();
    try {
      final response = await SupabaseRepository().register(
        email: email,
        password: password,
        nom: nom,
        telephone: telephone,
      );
      final user = response.user;
      if (user == null) {
        throw StateError('Supabase n’a pas confirmé la création du compte.');
      }
      if (response.session == null) {
        needsEmailConfirmation = true;
        return true;
      }
      final allowed = await checkRole(user.id);
      if (!allowed) {
        error = 'Le compte client a été créé, mais son profil est introuvable.';
      }
      return allowed;
    } on AuthException catch (exception) {
      final message = exception.message.toLowerCase();
      if (message.contains('already') && message.contains('registered')) {
        error = 'Cette adresse e-mail est déjà utilisée. Connectez-vous.';
      } else if (message.contains('password') &&
          (message.contains('weak') || message.contains('short'))) {
        error = 'Choisissez un mot de passe plus fort (8 caractères minimum).';
      } else {
        error = 'Inscription refusée : ${exception.message}';
      }
      return false;
    } catch (exception) {
      error = 'Création du compte impossible : $exception';
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> checkRole(String userId) async {
    final profile = await Supabase.instance.client
        .from('profiles')
        .select('role, actif')
        .eq('id', userId)
        .maybeSingle();
    isClient = profile?['role'] == 'client' && profile?['actif'] == true;
    if (!isClient) await Supabase.instance.client.auth.signOut();
    return isClient;
  }

  Future<void> signOut() async {
    await Supabase.instance.client.auth.signOut();
    isClient = false;
    notifyListeners();
  }
}
