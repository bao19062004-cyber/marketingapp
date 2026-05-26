import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  // Singleton pattern
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    // clientId is only needed for Web. For Android/iOS, it is automatically
    // handled by the system (via SHA-1 registration or config files).
    clientId: kIsWeb ? '597309174017-favfn6526ig2uiaclckjvidd624jbrt0.apps.googleusercontent.com' : null,
  );

  // Get current user
  GoogleSignInAccount? get currentUser => _googleSignIn.currentUser;

  // Stream for auth state changes
  Stream<GoogleSignInAccount?> get onCurrentUserChanged => _googleSignIn.onCurrentUserChanged;

  // Sign in with Google
  Future<GoogleSignInAccount?> signInWithGoogle() async {
    try {
      // First try to sign in silently (if user already authorized)
      final silentUser = await _googleSignIn.signInSilently();
      if (silentUser != null) return silentUser;
      
      // If not, trigger the popup
      return await _googleSignIn.signIn();
    } catch (e) {
      debugPrint('Error signing in with Google: $e');
      rethrow;
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await _googleSignIn.disconnect();
    } catch (e) {
      debugPrint('Error signing out: $e');
    }
  }
}
