import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import '../../authentication/data/auth_repository.dart';
import '../domain/app_exception.dart';

final errorLoggingServiceProvider = Provider<ErrorLoggingService>((ref) {
  return ErrorLoggingService(Supabase.instance.client, ref);
});

class ErrorLoggingService {
  final SupabaseClient _supabase;
  final Ref _ref;

  ErrorLoggingService(this._supabase, this._ref);

  Future<void> logError(Object error, StackTrace? stackTrace, {String? context}) async {
    try {
      final appException = ErrorHandler.from(error);
      final user = _ref.read(authRepositoryProvider).currentUser;

      // Print to console for dev
      debugPrint('🔴 Error Logged: ${appException.message}');
      debugPrint('Technical: ${appException.technicalMessage}');
      if (stackTrace != null) debugPrint(stackTrace.toString());

      await _supabase.from('error_logs').insert({
        'user_id': user?.uid,
        'error_code': appException.code,
        'error_message': appException.technicalMessage,
        'stack_trace': stackTrace?.toString(),
        'context': context ?? 'Unknown',
        'device_info': kIsWeb ? 'Web' : 'Mobile', // Expand if needed with device_info_plus
        'created_at': DateTime.now().toIso8601String(),
        'added_by': user?.uid,
      });
    } catch (e) {
      // Failsafe: Don't crash if logging fails
      debugPrint('❌ Failed to log error to Supabase: $e');
    }
  }
}
