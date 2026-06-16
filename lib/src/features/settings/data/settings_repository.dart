import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'supabase_settings_repository.dart';
import '../../../utils/supabase_provider.dart';

abstract class SettingsRepository {
  Future<String> getPrivacyPolicy();
  Future<String> getAboutUs();
  Future<void> updatePrivacyPolicy(String content);
  Future<void> updateAboutUs(String content);
}

class MockSettingsRepository implements SettingsRepository {
  @override
  Future<String> getPrivacyPolicy() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return 'This is a mock privacy policy for testing purposes.';
  }

  @override
  Future<String> getAboutUs() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return 'This is a mock About Us section.';
  }

  @override
  Future<void> updatePrivacyPolicy(String content) async {
    await Future.delayed(const Duration(milliseconds: 500));
  }

  @override
  Future<void> updateAboutUs(String content) async {
    await Future.delayed(const Duration(milliseconds: 500));
  }
}

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  final supabase = ref.watch(supabaseClientProvider);
  return SupabaseSettingsRepository(supabase, ref);
});

final privacyPolicyProvider = FutureProvider<String>((ref) {
  final repository = ref.watch(settingsRepositoryProvider);
  return repository.getPrivacyPolicy();
});

final aboutUsProvider = FutureProvider<String>((ref) {
  final repository = ref.watch(settingsRepositoryProvider);
  return repository.getAboutUs();
});
