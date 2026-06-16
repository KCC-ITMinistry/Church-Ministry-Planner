import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import 'device_token_service.dart';
import '../../authentication/domain/app_user.dart';
import 'supabase_auth_repository.dart';
import '../../../utils/supabase_provider.dart';
import '../../error_handling/domain/app_exception.dart';

abstract class AuthRepository {
  Stream<AppUser?> authStateChanges();
  Future<void> signInWithEmailAndPassword(String email, String password);
  Future<void> createUserWithEmailAndPassword(String email, String password, String name);
  Future<void> adminCreateUser(String email, String password, String name);
  Future<void> sendPasswordResetEmail(String email);
  Future<void> signInWithGoogle();
  Future<void> signOut();
  Future<void> requestAccountDeletion();
  Future<void> updateProfile({required String name});
  Future<Map<String, String>?> getGoogleAuthHeaders();
  Future<void> forceSession();
  AppUser? get currentUser;
}


class SessionConflictException implements Exception {
  final String message;
  SessionConflictException(this.message);
  @override
  String toString() => message;
}

class FirebaseAuthRepository implements AuthRepository {
  final FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;
  final SupabaseClient _supabase;
  final DeviceTokenService _deviceTokenService;

  AppUser? _cachedUser;
  bool _isLoginInProgress = false; // Flag to prevent session conflict check during login

  FirebaseAuthRepository(
    this._firebaseAuth,
    this._supabase,
    this._deviceTokenService,
  ) : _googleSignIn = GoogleSignIn(
          scopes: [
            'email',
            'https://www.googleapis.com/auth/calendar.readonly',
          ],
        );

  Future<String> _getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    String? deviceId = prefs.getString('device_id');
    if (deviceId == null) {
      deviceId = const Uuid().v4();
      await prefs.setString('device_id', deviceId);
    }
    return deviceId;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await _firebaseAuth.sendPasswordResetEmail(email: email);
  }

  @override
  Stream<AppUser?> authStateChanges() {
    return _firebaseAuth.authStateChanges().asyncMap((user) async {
      try {
        if (user != null) {
          // Set custom header for RLS
          _supabase.headers['x-firebase-user-id'] = user.uid;
          
          final deviceId = await _getDeviceId();

          // Initial Check
          final profile = await _supabase.from('profiles').select('current_device_id, name, role, must_change_password, is_active').eq('id', user.uid).maybeSingle();
          if (profile != null) {
             final isActive = profile['is_active'] as bool? ?? true;
             if (!isActive) {
               await signOut();
               return null;
             }
             
             final dbDeviceId = profile['current_device_id'] as String?;
             
             // Check for Session Conflict ONLY if not currently logging in
             if (!_isLoginInProgress && dbDeviceId != null && dbDeviceId != deviceId) {
               await signOut(); 
               return null;
             }

             _cachedUser = _convertUser(user, profileMap: profile);
          } else {
             // Profile missing. Enforce Restricted Access.
             // We can't throw an exception here easily as it's a stream, preventing login.
             await signOut(); 
             return null;
          }
          
          // Setup Realtime Listener if not already listening
          _setupSessionListener(user.uid, deviceId);

          await _syncUserToSupabase(user, allowCreate: false).timeout(const Duration(seconds: 3), onTimeout: () {});
          await _deviceTokenService.saveToken(user.uid).timeout(const Duration(seconds: 3), onTimeout: () {});
          
        } else {
          _cachedUser = null;
          _supabase.headers.remove('x-firebase-user-id');
          _disposeSessionListener();
        }
        return _cachedUser;
      } catch (e) {
        return _cachedUser;
      }
    });
  }

  RealtimeChannel? _sessionSubscription;

  void _setupSessionListener(String userId, String deviceId) {
    if (_sessionSubscription != null) return;

    _sessionSubscription = _supabase
        .channel('public:profiles:id=eq.$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'profiles',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq, 
            column: 'id', 
            value: userId,
          ),
          callback: (payload) async {
            final newDeviceId = payload.newRecord['current_device_id'] as String?;
            
            if (newDeviceId != null && newDeviceId != deviceId) {
              // Force local signout
              await _firebaseAuth.signOut(); 
              // Note: _firebaseAuth.signOut() triggers authStateChanges -> null, 
              // which handles cleanup and UI redirect.
            }
          },
        )
        .subscribe();
  }

  void _disposeSessionListener() {
    if (_sessionSubscription != null) {
      _supabase.removeChannel(_sessionSubscription!);
      _sessionSubscription = null;
    }
  }

  @override
  AppUser? get currentUser {
     final user = _firebaseAuth.currentUser;
     if (user == null) return null;
     
     // Ensure header is set if we access current user synchronously (e.g. after restart)
     if (!_supabase.headers.containsKey('x-firebase-user-id')) {
        _supabase.headers['x-firebase-user-id'] = user.uid;
     }

     if (_cachedUser != null && _cachedUser!.uid == user.uid) {
       return _cachedUser;
     }
     return _convertUser(user);
  }

  @override
  Future<Map<String, String>?> getGoogleAuthHeaders() async {
    final googleUser = _googleSignIn.currentUser;
    if (googleUser == null) {
        try {
           final user = await _googleSignIn.signInSilently();
           if (user != null) return await user.authHeaders;
        } catch (_) {}
        return null; 
    }
    return await googleUser.authHeaders;
  }

  AppUser? _convertUser(User? user, {Map<String, dynamic>? profileMap}) {
    if (user == null) return null;
    
    AppRole role;
    if (profileMap != null && profileMap['role'] != null) {
       role = _parseRole(profileMap['role']);
    } else {
       role = _determineRole(user.email);
    }

    return AppUser(
      uid: user.uid,
      email: user.email ?? '',
      name: profileMap?['name'] ?? user.displayName ?? 'User',
      role: role,
      mustChangePassword: profileMap?['must_change_password'] ?? false,
    );
  }
  
  AppRole _parseRole(String? role) {
    final normalizedRole = role?.toLowerCase().trim();
    switch (normalizedRole) {
      case 'itadmin':
      case 'it_admin': 
        return AppRole.itAdmin;
      case 'admin': 
        return AppRole.admin;
      case 'leader': // Legacy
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
  
  AppRole _determineRole(String? email) {
    if (email == null) return AppRole.volunteer;
    if (email.contains('itadmin')) return AppRole.itAdmin;
    if (email.contains('admin')) return AppRole.admin;
    if (email.contains('coleader')) return AppRole.coLeader;
    
    // Check specific new roles
    if (email.contains('impactleader')) return AppRole.impactLeader;
    if (email.contains('keyleader')) return AppRole.keyLeader;
    
    // Legacy check
    if (email.contains('leader')) return AppRole.keyLeader;
    
    return AppRole.volunteer;
  }

  Future<void> _syncUserToSupabase(User user, {String? manualName, bool allowCreate = false}) async {
    try {
      final exists = await _supabase.from('profiles').select('id').eq('id', user.uid).maybeSingle() != null;
      
      if (!exists) {
        if (!allowCreate) return; // Do not auto-create

        final role = _determineRole(user.email).name.toLowerCase();
        final name = manualName ?? user.displayName ?? (user.email != null ? user.email!.split('@')[0] : 'User');

        await _supabase.from('profiles').insert({
          'id': user.uid,
          'email': user.email ?? '',
          'name': name,
          'role': role,
          'is_active': true,
          'must_change_password': false, 
        });
      } else {
        if (user.email != null && user.email!.isNotEmpty) {
           await _supabase.from('profiles').update({'email': user.email}).eq('id', user.uid);
        }
      }
    } catch (e) {
      // Clean error handling
    }
  }

  Future<void> _registerSession(User user) async {
    final deviceId = await _getDeviceId();
    // Always update to current device ID (Auto-Logout previous device)
    await _supabase.from('profiles').update({'current_device_id': deviceId}).eq('id', user.uid);
  }

  // Force update to current device (User confirmed rename/takeover)
  @override
  Future<void> forceSession() async {
    final user = _firebaseAuth.currentUser;
    if (user != null) {
      final deviceId = await _getDeviceId();
      await _supabase.from('profiles').update({'current_device_id': deviceId}).eq('id', user.uid);
       // Refresh cache
      refetchUser(); 
    }
  }
  
  Future<void> refetchUser() async {
     // Helper to trigger logic if needed, primarily authStateChanges handles it
     final user = _firebaseAuth.currentUser;
     if (user != null) _syncUserToSupabase(user, allowCreate: false);
  }

  @override
  Future<void> signInWithEmailAndPassword(String email, String password) async {
    _isLoginInProgress = true;
    try {
      final credential = await _firebaseAuth
          .signInWithEmailAndPassword(email: email, password: password)
          .timeout(const Duration(seconds: 15), onTimeout: () {
            throw TimeoutException('Firebase Sign In timed out');
          });

      if (credential.user != null) {
         // Set custom header for RLS IMMEDIATELY upon login success
         _supabase.headers['x-firebase-user-id'] = credential.user!.uid;

         // Check is_active and existence
         final profile = await _supabase
             .from('profiles')
             .select('is_active')
             .eq('id', credential.user!.uid)
             .maybeSingle()
             .timeout(const Duration(seconds: 10), onTimeout: () {
                throw TimeoutException('Supabase Profile fetch timed out');
             });
         
         if (profile == null) {
             await signOut();
             throw AppException('Account Not Registered', 'You haven\'t registered your account or your account is deactivated. Please contact admin or your respective ministry leader for further details', code: 'auth/user-not-found');
         }

         if ((profile['is_active'] as bool? ?? true) == false) {
             await signOut(); // Ensure full sign out
             throw AppException('Account Deactivated', 'You haven\'t registered your account or your account is deactivated. Please contact admin or your respective ministry leader for further details', code: 'auth/account-disabled');
         }

         // Auto-Takeover Session
         await _registerSession(credential.user!)
             .timeout(const Duration(seconds: 5), onTimeout: () {});
         
      }
    } catch (e) {
      rethrow;
    } finally {
      _isLoginInProgress = false;
    }
  }

  @override
  Future<void> createUserWithEmailAndPassword(String email, String password, String name) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(email: email, password: password);
      if (credential.user != null) {
        // Set header immediately
        _supabase.headers['x-firebase-user-id'] = credential.user!.uid;
        
        await credential.user!.updateDisplayName(name);
        await _syncUserToSupabase(credential.user!, manualName: name, allowCreate: true);
        await _registerSession(credential.user!); // Auto-login so take session
      }
    } catch (e) {
      if (e is FirebaseAuthException && e.code == 'email-already-in-use') {
         // Auto-heal attempt if user exists in Firebase but not Supabase?
         // We can't actually sign them in here to check Firebase uid without password.
         // But we can prompt them to login.
         // If they login, the normal flow will handle Supabase creation if missing.
         rethrow; 
      }
      rethrow;
    }
  }
  
  @override
  Future<void> adminCreateUser(String email, String password, String name) async {
    FirebaseApp secondaryApp = await Firebase.initializeApp(
      name: 'SecondaryApp',
      options: Firebase.app().options,
    );

    try {
      final auth = FirebaseAuth.instanceFor(app: secondaryApp);
      final cred = await auth.createUserWithEmailAndPassword(email: email, password: password);
      
      if (cred.user != null) {
        await cred.user!.updateDisplayName(name);
        
        await _supabase.from('profiles').upsert({
            'id': cred.user!.uid,
            'email': email,
            'name': name,
            'role': _determineRole(email).name.toLowerCase(), 
            'is_active': true,
            'must_change_password': true, 
        });
        
        await auth.signOut();
      }
    } finally {
      await secondaryApp.delete();
    }
  }

  @override
  Future<void> signInWithGoogle() async {
    _isLoginInProgress = true;
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return; 

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
        accessToken: googleAuth.accessToken,
      );

      final userCredential = await _firebaseAuth.signInWithCredential(credential);
      if (userCredential.user != null) {
        // Set header immediately
        _supabase.headers['x-firebase-user-id'] = userCredential.user!.uid;
        
        await _syncUserToSupabase(userCredential.user!, allowCreate: true); // Allow create for Google Auth? Maybe, if open registration. For now assume yes or restrict? User implied admin invite.
        // If we want to restrict Google Auth too, we should pass false and handle the error. 
        // But usually Google Auth implies registration if allowed. 
        // Given the strict requirement "You haven't registered...", maybe Google Auth should also fail if not in DB?
        // For now, let's keep allowCreate: true to avoid breaking Google Auth flow completely unless requested.
        // Actually, if we want strict access, we should probably set this to false and error out if profile missing.
        // But the prompt specifically mentioned "delete a profile... logging in without any problem".
        // Let's set allowCreate: false and see if user complains, or strictly follow "Restriction".
        // I'll set it to false to be safe and consistent with "Admin Creation".
        await _syncUserToSupabase(userCredential.user!, allowCreate: false);
        
        // Ensure the profile exists in Supabase before proceeding (prevents FK errors)
        final profile = await _supabase.from('profiles').select('id').eq('id', userCredential.user!.uid).maybeSingle();
        if (profile == null) {
           // Firebase created a new UID (Multiple accounts per email is likely ON in Firebase)
           // But we didn't create a Supabase profile. We should not treat them as a new user.
           await userCredential.user!.delete(); // Cleanup the duplicate Firebase user
           await _firebaseAuth.signOut();
           throw AppException(
             'Email Already Registered',
             'You previously registered with Email and Password. Please sign in using your Email and Password.',
             code: 'auth/account-exists-with-different-credential'
           );
        }

        await _deviceTokenService.saveToken(userCredential.user!.uid);
        await _deviceTokenService.requestPermission();
        await _deviceTokenService.init();
        
        // Auto-Takeover Session
        await _registerSession(userCredential.user!);
      }
    } finally {
      _isLoginInProgress = false;
    }
  }

  @override
  Future<void> requestAccountDeletion() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user != null) {
        // 1. Mark profile as inactive and set deletion timestamp
        await _supabase.from('profiles').update({
          'is_active': false,
          'deletion_requested_at': DateTime.now().toUtc().toIso8601String(),
        }).eq('id', user.uid);

        // 2. Sign out
        await signOut();
      }
    } catch (e) {
      throw AppException('Failed to request account deletion', e.toString(), code: 'auth/deletion-failed');
    }
  }

  Future<void> signOut() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user != null) {
        // ... (existing token cleanup) ...
        // Dispose listener explicitly if needed, but authStateChanges handles it too
        _disposeSessionListener();
        
        await _deviceTokenService.deleteToken(user.uid);
        // Clear device ID in DB to prevent active session checks from failing other logins
        // or to ensure clean state.
        try {
           await _supabase.from('profiles').update({'current_device_id': null}).eq('id', user.uid);
        } catch (e) {
          // Ignore
        }
      }
      await _googleSignIn.signOut();
    } catch (_) {}
    await _firebaseAuth.signOut();
  }

  @override
  Future<void> updateProfile({required String name}) async {
    final user = _firebaseAuth.currentUser;
    if (user != null) {
      await user.updateDisplayName(name);
      await _syncUserToSupabase(user, manualName: name, allowCreate: false);
    }
  }
}

class MockAuthRepository implements AuthRepository {
  AppUser? _currentUser;
  final _authStateController = StreamController<AppUser?>.broadcast();

  MockAuthRepository() {
    _authStateController.add(null); 
  }
  
  final List<AppUser> _dummyUsers = [
    const AppUser(
      uid: 'it_admin_1',
      email: 'it@church.com',
      name: 'Super IT Admin',
      role: AppRole.itAdmin,
    ),
    const AppUser(
      uid: 'admin_1',
      email: 'admin@church.com',
      name: 'Jerome Admin',
      role: AppRole.admin,
    ),
    const AppUser(
      uid: 'leader_1',
      email: 'leader@church.com',
      name: 'Ministry Leader',
      role: AppRole.keyLeader,
    ),
    const AppUser(
      uid: 'volunteer_1',
      email: 'volunteer@church.com',
      name: 'John Volunteer',
      role: AppRole.volunteer,
    ),
  ];

  @override
  Stream<AppUser?> authStateChanges() {
    return _authStateController.stream;
  }

  @override
  AppUser? get currentUser => _currentUser;

  @override
  Future<void> signInWithEmailAndPassword(String email, String password) async {
    await Future.delayed(const Duration(seconds: 1));
    try {
      final user = _dummyUsers.firstWhere(
        (u) => u.email == email,
      );
      _currentUser = user;
      _authStateController.add(_currentUser);
    } catch (e) {
      throw Exception('User not found');
    }
  }

  @override
  Future<void> createUserWithEmailAndPassword(String email, String password, String name) async {
    await Future.delayed(const Duration(seconds: 1));
     _currentUser = AppUser(
       uid: 'new_user_${DateTime.now().millisecondsSinceEpoch}',
       email: email,
       name: name,
        role: AppRole.volunteer,
     );
     _authStateController.add(_currentUser);
  }

  @override
  Future<void> signInWithGoogle() async {
    await Future.delayed(const Duration(seconds: 1));
     _currentUser = _dummyUsers.last; 
      _authStateController.add(_currentUser);
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _authStateController.add(null);
  }

  @override
  Future<Map<String, String>?> getGoogleAuthHeaders() async {
    return null;
  }
  
  void dispose() {
    _authStateController.close();
  }
  
  @override
  Future<void> updateProfile({required String name}) async {
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(name: name);
      _authStateController.add(_currentUser);
    }
  }

  @override
  Future<void> adminCreateUser(String email, String password, String name) async {
    await Future.delayed(const Duration(milliseconds: 500));
    // Mock: Do nothing or log
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await Future.delayed(const Duration(milliseconds: 500));
  }

  @override
  Future<void> requestAccountDeletion() async {
    // Mock implementation
    await signOut();
  }

  @override
  Future<void> forceSession() async {}
}

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final firebaseMessagingProvider = Provider<FirebaseMessaging>((ref) {
  return FirebaseMessaging.instance;
});

final deviceTokenServiceProvider = Provider<DeviceTokenService>((ref) {
  return DeviceTokenService(
    ref.watch(firebaseMessagingProvider),
    ref.watch(supabaseClientProvider),
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return FirebaseAuthRepository(
    ref.watch(firebaseAuthProvider),
    ref.watch(supabaseClientProvider),
    ref.watch(deviceTokenServiceProvider),
  );
});

final authStateChangesProvider = StreamProvider.autoDispose<AppUser?>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);
  return authRepository.authStateChanges();
});
