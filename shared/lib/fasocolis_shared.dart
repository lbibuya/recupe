import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

export 'src/supabase_types.dart';
export 'src/password_recovery_screen.dart';

class AppEnvironment {
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://your-project.supabase.co',
  );
  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'your-anon-key',
  );
  static const _passwordResetRedirect = String.fromEnvironment(
    'PASSWORD_RESET_REDIRECT_TO',
  );

  static String? get authRedirectTo =>
      _passwordResetRedirect.isNotEmpty
          ? _passwordResetRedirect
          : (kIsWeb ? Uri.base.origin : null);

  static String? get passwordResetRedirectTo => authRedirectTo;

  static bool get isConfigured =>
      supabaseUrl.startsWith('https://') &&
      !supabaseUrl.contains('your-project') &&
      supabaseAnonKey.isNotEmpty &&
      !supabaseAnonKey.contains('your-anon-key');

  static Future<void> initialize() async {
    if (!isConfigured) return;
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseAnonKey,
    );
  }
}
