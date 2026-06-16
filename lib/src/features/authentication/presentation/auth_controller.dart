import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../authentication/data/auth_repository.dart';
import '../../authentication/domain/app_user.dart';
import '../../error_handling/data/error_logging_service.dart';
import '../../error_handling/domain/app_exception.dart';

class AuthController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {
    // no-op
  }

  Future<void> signInWithEmailAndPassword(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      await ref.read(authRepositoryProvider).signInWithEmailAndPassword(email, password);
      state = const AsyncValue.data(null);
    } catch (e, stack) {
      // Check for SessionConflictException
      if (e.toString().contains('SessionConflictException') || e.toString().contains('User logged in on another device')) {
        state = const AsyncValue.data(null); // Reset state so UI doesn't look like error? Or maybe error state is fine?
        // Actually, we want to handle this specifically. Rethrowing lets caller catch it.
        throw e;
      }
      
      // Log the error
      await ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'AuthController.signIn');
      
      // Convert to user-friendly exception
      final appException = ErrorHandler.from(e);
      state = AsyncValue.error(appException, stack);
    }
  }

  Future<void> signUp(String email, String password, String name) async {
    state = const AsyncValue.loading();
    try {
       await ref.read(authRepositoryProvider).createUserWithEmailAndPassword(email, password, name);
       state = const AsyncValue.data(null);
    } catch (e, stack) {
       await ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'AuthController.signUp');
       final appException = ErrorHandler.from(e);
       state = AsyncValue.error(appException, stack);
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    state = const AsyncValue.loading();
    try {
      await ref.read(authRepositoryProvider).sendPasswordResetEmail(email);
      state = const AsyncValue.data(null);
    } catch (e, stack) {
       await ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'AuthController.sendPasswordResetEmail');
       final appException = ErrorHandler.from(e);
       state = AsyncValue.error(appException, stack);
    }
  }

  Future<void> signInWithGoogle() async {
    state = const AsyncValue.loading();
    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();
      state = const AsyncValue.data(null);
    } catch (e, stack) {
       await ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'AuthController.signInWithGoogle');
       final appException = ErrorHandler.from(e);
       state = AsyncValue.error(appException, stack);
    }
  }
  
  Future<void> signOut() async {
     try {
       await ref.read(authRepositoryProvider).signOut();
     } catch (e, stack) {
        // Just log, don't necessarily show UI error for signout failure unless critical
        await ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'AuthController.signOut');
     }
  }
}


final authControllerProvider =
    AsyncNotifierProvider<AuthController, void>(AuthController.new);
