import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../authentication/domain/app_user.dart';
import 'auth_repository.dart';
import '../../error_handling/domain/app_exception.dart';

class SupabaseAuthRepository implements AuthRepository {
  final SupabaseClient _supabase;

  SupabaseAuthRepository(this._supabase);

  @override
  AppUser? get currentUser => _convertUserSync(_supabase.auth.currentUser);

  @override
  Stream<AppUser?> authStateChanges() {
    return _supabase.auth.onAuthStateChange.asyncMap((event) async {
      return _convertUser(event.session?.user);
    });
  }

  // Synchronous conversion for currentUser getter
  AppUser? _convertUserSync(User? user) {
    if (user == null) return null;
    return AppUser(
      uid: user.id,
      email: user.email ?? '',
      name: user.userMetadata?['name'] ?? 'User',
      role: AppRole.volunteer, // Default since we can't fetch profile sync
    );
  }

  Future<AppUser?> _convertUser(User? user) async {
    if (user == null) return null;
    
    // Fetch profile to get role and name
    // Fetch profile to get role and name
    try {
      final response = await _supabase
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (response == null) {
         // Profile doesn't exist yet (e.g. just created), fallback
         return _convertUserSync(user);
      }

      final isActive = response['is_active'] as bool? ?? true;
      if (!isActive) {
        // Account is disabled/deleted. Force sign out.
        print('DEBUG: User ${user.email} is inactive. Signing out.');
        await signOut();
        return null;
      }
      
      return AppUser(
        uid: user.id,
        email: user.email ?? '',
        name: response['name'] ?? 'User',
        role: _parseRole(response['role']),
      );
    } catch (e) {
      print('DEBUG: Error in _convertUser: $e');
      // Fallback if profile fetch fails
      return _convertUserSync(user);
    }
  }

  AppRole _parseRole(String? role) {
    switch (role) {
      case 'admin':
        return AppRole.admin;
      case 'leader': // Legacy support
      case 'keyleader':
        return AppRole.keyLeader;
      case 'impactleader':
        return AppRole.impactLeader;
      case 'coleader':
      case 'co_leader':
        return AppRole.coLeader;
      default:
        return AppRole.volunteer;
    }
  }

  @override
  Future<void> signInWithEmailAndPassword(String email, String password) async {
    final response = await _supabase.auth.signInWithPassword(email: email, password: password);
    final user = response.user;
    if (user != null) {
       // Check is_active
       final profile = await _supabase.from('profiles').select('is_active').eq('id', user.id).maybeSingle();
       if (profile != null && (profile['is_active'] as bool? ?? true) == false) {
           await _supabase.auth.signOut();
           throw AppException('Account Deactivated', 'This account has been deactivated. Please contact an administrator.', code: 'auth/account-disabled');
       }
    }
  }

  @override
  Future<void> createUserWithEmailAndPassword(String email, String password, String name) async {
    // Pass name in user_metadata so the trigger can use it
     await _supabase.auth.signUp(
       email: email, 
       password: password,
       data: {'name': name},
     );
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await _supabase.auth.resetPasswordForEmail(email);
  }

  @override
  Future<void> signInWithGoogle() async {
    // Web/Native Google Sign In logic differs.
    // For simplicity in this migration, we trigger the Oauth flow.
    await _supabase.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: 'io.supabase.flutter://callback', 
    );
  }

  @override
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  @override
  Future<void> requestAccountDeletion() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user != null) {
        await _supabase.from('profiles').update({
          'is_active': false,
          'deletion_requested_at': DateTime.now().toUtc().toIso8601String(),
        }).eq('id', user.id);
        await signOut();
      }
    } catch (e) {
       throw AppException('Failed to request account deletion', e.toString(), code: 'auth/deletion-failed');
    }
  }

  @override
  Future<Map<String, String>?> getGoogleAuthHeaders() async {
     // Supabase handles tokens internally, this is mostly for specific API calls 
     // if we were using the Google Calendar API directly.
     return null; 
  }

  @override
  Future<void> adminCreateUser(String email, String password, String name) async {
    // Supabase client-side admin creation requires service role or secondary client.
    // For now, implementing basic logic similar to Firebase if needed, 
    // or throwing unimplemented if we strictly use Firebase.
    // But to satisfy interface:
    throw UnimplementedError('adminCreateUser not implemented for SupabaseAuthRepository yet.');
  }

  @override
  Future<void> updateProfile({required String name}) async {
    final user = _supabase.auth.currentUser;
    if (user != null) {
      // Update metadata in auth.users
      await _supabase.auth.updateUser(UserAttributes(
        data: {'name': name},
      ));
      
      // Update profiles table directly
      await _supabase.from('profiles').update({'name': name}).eq('id', user.id);
    }
  }

  @override
  Future<void> forceSession() async {
    // Basic implementation for Supabase Auth
    final user = _supabase.auth.currentUser;
    if (user != null) {
       // We'd need a device ID generator here too if we want parity, 
       // but for now this repo seems secondary/migration.
       // No-op or TODO.
    }
  }
}
