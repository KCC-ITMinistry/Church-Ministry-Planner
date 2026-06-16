
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/calendar/v3.dart';
import 'package:googleapis_auth/googleapis_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class GoogleCalendarRepository {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [CalendarApi.calendarEventsScope],
  );

  /// Authenticates with Google and returns an authenticated HTTP client.
  /// Throws an exception if sign-in fails or is cancelled.
  Future<AuthClient?> _getAuthenticatedClient() async {
    try {
      // Prompt the user to grant access
      final GoogleSignInAccount? account = await _googleSignIn.signIn();
      if (account == null) {
        // User cancelled the sign-in flow
        return null;
      }
      
      // Obtain the authenticated client via the extension
      return await _googleSignIn.authenticatedClient();
    } catch (e) {
      throw Exception('Failed to sign in to Google: $e');
    }
  }

  /// Adds a calendar event to the user's primary calendar.
  Future<void> addEvent({
    required String title,
    required String description,
    required DateTime startTime,
    required DateTime endTime,
    String? location,
  }) async {
    final client = await _getAuthenticatedClient();
    if (client == null) return; // User cancelled

    try {
      final calendar = CalendarApi(client);
      
      final event = Event(
        summary: title,
        description: description,
        location: location,
        start: EventDateTime(
          dateTime: startTime.toUtc(), // Provide UTC time
          timeZone: 'UTC', // Explicitly set UTC
        ),
        end: EventDateTime(
          dateTime: endTime.toUtc(),
          timeZone: 'UTC',
        ),
      );

      await calendar.events.insert(event, 'primary');
    } finally {
      client.close();
    }
  }
}

final googleCalendarRepositoryProvider = Provider<GoogleCalendarRepository>((ref) {
  return GoogleCalendarRepository();
});
