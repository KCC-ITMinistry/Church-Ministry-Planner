import 'dart:io';
import 'package:flutter/services.dart';

class AppException implements Exception {
  final String message; // User friendly
  final String technicalMessage; // Original error
  final String? code;

  AppException(this.message, this.technicalMessage, {this.code});

  @override
  String toString() => message;
}

class ErrorHandler {
  static AppException from(Object error) {
    if (error is AppException) return error;

    String message = "An unexpected error occurred. Please try again.";
    String technicalMessage = error.toString();
    String? code;

    // Firebase Auth / Supabase Exceptions often come as PlatformException or just generic exceptions with codes in message
    // Adjust based on actual exception types used in the project (FirebaseAuthException?)
    // Since we don't have direct firebase_auth dep in this file yet, we match string patterns or generic types.
    // Ideally we import firebase_auth if possible, but let's do string matching for robustness if types vary.
    
    // Check for common specific errors
    final errorStr = error.toString().toLowerCase();

    if (errorStr.contains('invalid-credential') || 
        errorStr.contains('wrong-password') || 
        errorStr.contains('user-not-found') ||
        errorStr.contains('invalid_grant')) { // Supabase often uses invalid_grant
       message = "Incorrect email or password.";
       code = 'auth/invalid-credentials';
    } else if (errorStr.contains('email-already-in-use')) {
       message = "This email is already registered.";
       code = 'auth/email-already-in-use';
    } else if (errorStr.contains('account-exists-with-different-credential')) {
       message = "This email is already registered with a password. Please sign in with your email and password.";
       code = 'auth/account-exists-with-different-credential';
    } else if (errorStr.contains('network-request-failed') || 
               errorStr.contains('connection reset by peer') ||
               errorStr.contains('socketexception') ||
               error is SocketException ||
               error.runtimeType.toString() == 'ClientException') {
       message = "No internet connection. Please check your network.";
       code = 'network/offline';
    } else if (errorStr.contains('too-many-requests')) {
       message = "Too many attempts. Please try again later.";
       code = 'auth/too-many-requests';
    }

    // Attempt to extract code if it follows format [code]
    // e.g., [firebase_auth/invalid-credential]
    final RegExp codeRegex = RegExp(r'\[(.*?)\/(.*?)\]');
    final match = codeRegex.firstMatch(technicalMessage);
    if (match != null && code == null) {
      code = '${match.group(1)}/${match.group(2)}';
    }

    return AppException(message, technicalMessage, code: code);
  }
}
