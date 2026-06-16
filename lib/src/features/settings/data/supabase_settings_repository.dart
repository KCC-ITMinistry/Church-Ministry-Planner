import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../error_handling/data/error_logging_service.dart';
import '../../error_handling/domain/app_exception.dart';
import 'settings_repository.dart';

class SupabaseSettingsRepository implements SettingsRepository {
  final SupabaseClient _supabase;
  final Ref _ref;

  SupabaseSettingsRepository(this._supabase, this._ref);

  @override
  Future<String> getPrivacyPolicy() => _getConfig('privacy_policy', 'Privacy Policy');

  @override
  Future<String> getAboutUs() => _getConfig('about_us', 'About Us');

  @override
  Future<void> updatePrivacyPolicy(String content) => _updateConfig('privacy_policy', content);

  @override
  Future<void> updateAboutUs(String content) => _updateConfig('about_us', content);

  Future<String> _getConfig(String key, String title) async {
    try {
      final response = await _supabase
          .from('app_config')
          .select('value')
          .eq('key', key)
          .maybeSingle();

      if (response == null) {
        return '$title not found in configuration.\n\nPlease contact support.';
      }

      return response['value'] as String;
    } catch (e, stack) {
      _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'get_$key');
      return 'Could not load $title. \n\n(Error: ${e.toString()})';
    }
  }

  Future<void> _updateConfig(String key, String value) async {
    try {
      await _supabase.from('app_config').upsert({
        'key': key,
        'value': value,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (e, stack) {
      _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'update_$key');
      throw ErrorHandler.from(e);
    }
  }
}
