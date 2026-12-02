import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fasocolis_shared/fasocolis_shared.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider() {
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((state) {
      if (state.event == AuthChangeEvent.passwordRecovery) {
        needsPasswordUpdate = true;
        loading = false;
        notifyListeners();
      }
    });
    _restoreSession();
  }

  bool loading = true;
  bool isLivreur = false;
  String? error;
  bool needsPasswordUpdate = false;
  late final StreamSubscription<AuthState> _authSubscription;

  Future<void> sendPasswordReset(String email) => Supabase.instance.client.auth
      .resetPasswordForEmail(email.trim(), redirectTo: AppEnvironment.passwordResetRedirectTo);

  Future<void> updatePassword(String password) async {
    await Supabase.instance.client.auth.updateUser(UserAttributes(password: password));
    needsPasswordUpdate = false;
    final id = Supabase.instance.client.auth.currentUser?.id;
    if (id != null) await _checkRole(id);
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }

  Future<void> _restoreSession() async {
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session != null) await _checkRole(session.user.id);
    } catch (_) {
      error =
          'Votre session précédente n’a pas pu être restaurée. Connectez-vous à nouveau.';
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
      if (response.user == null) {
        throw const AuthException('Compte introuvable.');
      }
      final allowed = await _checkRole(response.user!.id);
      if (!allowed) {
        error =
            'Ce compte n’est pas un compte livreur actif. Contactez l’administration.';
      }
      return allowed;
    } on AuthException catch (exception) {
      error = exception.message;
      isLivreur = false;
      return false;
    } catch (_) {
      error = 'Vérification impossible. Contrôlez la connexion et réessayez.';
      isLivreur = false;
      try {
        await Supabase.instance.client.auth.signOut();
      } catch (_) {}
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> _checkRole(String userId) async {
    final profile = await Supabase.instance.client
        .from('profiles')
        .select('role, actif')
        .eq('id', userId)
        .maybeSingle();
    isLivreur = profile?['role'] == 'livreur' && profile?['actif'] == true;
    if (!isLivreur) await Supabase.instance.client.auth.signOut();
    return isLivreur;
  }

  Future<void> signOut() async {
    loading = true;
    notifyListeners();
    try {
      await Supabase.instance.client.auth.signOut();
    } finally {
      isLivreur = false;
      loading = false;
      notifyListeners();
    }
  }
}
