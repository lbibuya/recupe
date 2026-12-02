import 'package:flutter/foundation.dart';
import 'package:fasocolis_shared/fasocolis_shared.dart';

import '../services/supabase_repository.dart';

class DeliveryProvider extends ChangeNotifier {
  final SupabaseRepository api = SupabaseRepository();
  SupabaseRows livraisons = [];
  SupabaseRows historique = [];
  SupabaseRows notifications = [];
  bool loading = false;
  String? error;

  Future<void> load() async {
    if (loading) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        api.mesLivraisons(),
        api.historique(),
        api.notifications(),
      ]);
      livraisons = results[0];
      historique = results[1];
      notifications = results[2];
    } catch (_) {
      error =
          'Certaines données n’ont pas pu être actualisées. Vérifiez votre connexion.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> changeStatus(
    String expeditionId,
    String status,
    String? commentaire,
  ) async {
    try {
      await api.changerStatut(expeditionId, status, commentaire);
      await load();
      return error == null;
    } catch (_) {
      error = 'Mise à jour refusée. Vérifiez le statut et réessayez.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> markNotificationRead(String notificationId) async {
    try {
      await api.markNotificationRead(notificationId);
      notifications = notifications.map((item) {
        if (item['id']?.toString() == notificationId) {
          return {...item, 'lue': true};
        }
        return item;
      }).toList();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }
}
