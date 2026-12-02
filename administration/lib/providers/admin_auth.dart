import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fasocolis_shared/fasocolis_shared.dart';

class AdminAuth extends ChangeNotifier {
  bool loading = true;
  bool isAdmin = false;
  String? error;
  bool needsPasswordUpdate = false;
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

  AdminAuth() {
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
      if (!allowed)
        error = 'Ce compte n’est pas un compte administrateur actif.';
      return allowed;
    } on AuthException catch (exception) {
      error = exception.message;
      isAdmin = false;
      return false;
    } on PostgrestException catch (exception) {
      error = 'Impossible de vérifier le compte : ${exception.message}';
      isAdmin = false;
      await Supabase.instance.client.auth.signOut();
      return false;
    } catch (exception) {
      error = 'Connexion impossible : $exception';
      isAdmin = false;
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
    isAdmin = profile?['role'] == 'admin' && profile?['actif'] == true;
    if (!isAdmin) await Supabase.instance.client.auth.signOut();
    return isAdmin;
  }

  Future<void> signOut() async {
    await Supabase.instance.client.auth.signOut();
    isAdmin = false;
    notifyListeners();
  }
}
