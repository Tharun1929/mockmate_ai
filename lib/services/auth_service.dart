import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../constants/app_constants.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  static const String _isLoggedInKey = 'is_logged_in';
  static const String _userIdKey = 'user_id';

  // Configure Google Sign-In with proper web support
  late final GoogleSignIn _googleSignIn;
  late final bool _isGoogleSignInConfigured;

  AuthService() {
    final bool hasWebClientId = AppConstants.isGoogleWebClientConfigured;
    final String resolvedClientId = AppConstants.googleWebClientIdOrFallback;

    try {
      if (kIsWeb) {
        _googleSignIn = GoogleSignIn(
          clientId: resolvedClientId,
          scopes: ['email', 'profile'],
        );
        _isGoogleSignInConfigured = hasWebClientId;
      } else {
        // For mobile platforms, Google Sign-In will use the default configuration
        // from google-services.json (Android) and GoogleService-Info.plist (iOS)
        _googleSignIn = GoogleSignIn(
          scopes: ['email', 'profile'],
        );
        _isGoogleSignInConfigured = true;
      }
    } catch (e) {
      // If Google Sign In fails to initialize, create a default instance
      _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);
      _isGoogleSignInConfigured = !kIsWeb || hasWebClientId;
    }
  }

  // Get current user
  UserModel? get currentUser => userFromFirebase(_auth.currentUser);

  bool get isGoogleSignInAvailable => _isGoogleSignInConfigured;

  // Auth state changes stream
  Stream<UserModel?> get authStateChanges =>
      _auth.authStateChanges().map((user) => userFromFirebase(user));

  // Sign in with email and password
  Future<UserModel> signInWithEmailAndPassword(
    String email,
    String password,
  ) async {
    try {
      final UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (result.user == null) {
        throw Exception('Sign in failed: No user returned');
      }

      // Save login state
      await _saveLoginState(result.user!.uid);

      return userFromFirebase(result.user!)!;
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthError(e));
    } catch (e) {
      throw Exception('An unexpected error occurred. Please try again.');
    }
  }

  // Sign up with email and password
  Future<UserModel> createUserWithEmailAndPassword(
    String email,
    String password,
    UserRole role,
  ) async {
    try {
      final UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (result.user == null) {
        throw Exception('Sign up failed: No user returned');
      }

      // Update user profile with display name based on role
      await result.user!.updateDisplayName(role.displayName);
      await result.user!.reload();

      // Save login state
      await _saveLoginState(result.user!.uid);

      return userFromFirebase(result.user!)!;
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthError(e));
    } catch (e) {
      throw Exception('An unexpected error occurred. Please try again.');
    }
  }

  // Sign in with Google
  Future<UserModel> signInWithGoogle() async {
    try {
      if (!_isGoogleSignInConfigured) {
        throw Exception(
          'Google Sign-In is not configured for this platform. '
          'Provide a valid web client ID via GOOGLE_WEB_CLIENT_ID or update AppConstants.',
        );
      }

      // Sign out from Google first to ensure clean state
      await _googleSignIn.signOut();

      // Trigger the sign-in flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        throw Exception('Google sign in aborted by user');
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      if (googleAuth.accessToken == null || googleAuth.idToken == null) {
        throw Exception('Google authentication failed: Missing tokens');
      }

      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential result = await _auth.signInWithCredential(
        credential,
      );

      if (result.user == null) {
        throw Exception('Google sign in failed: No user returned');
      }

      // Save login state
      await _saveLoginState(result.user!.uid);

      return userFromFirebase(result.user!)!;
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthError(e));
    } catch (e) {
      if (e.toString().contains('sign in aborted')) {
        throw Exception('Sign in was cancelled');
      }
      throw Exception('An unexpected error occurred. Please try again.');
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await _auth.signOut();
      // Clear login state
      await _clearLoginState();
    } catch (e) {
      // Even if Google sign out fails, still sign out from Firebase
      await _auth.signOut();
      await _clearLoginState();
    }
  }

  // Save login state to SharedPreferences
  Future<void> _saveLoginState(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_isLoggedInKey, true);
      await prefs.setString(_userIdKey, userId);
    } catch (e) {
      // Silent fail - login state saving is not critical
      print('Failed to save login state: $e');
    }
  }

  // Clear login state from SharedPreferences
  Future<void> _clearLoginState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_isLoggedInKey);
      await prefs.remove(_userIdKey);
    } catch (e) {
      // Silent fail
      print('Failed to clear login state: $e');
    }
  }

  // Check if user is logged in (from SharedPreferences and Firebase)
  Future<bool> isLoggedIn() async {
    try {
      // First check Firebase auth state
      final user = _auth.currentUser;
      if (user != null) {
        // User is logged in Firebase, ensure SharedPreferences is synced
        await _saveLoginState(user.uid);
        return true;
      }

      // If no Firebase user, check SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn = prefs.getBool(_isLoggedInKey) ?? false;
      
      // If SharedPreferences says logged in but Firebase doesn't, clear it
      if (isLoggedIn) {
        await _clearLoginState();
      }
      
      return false;
    } catch (e) {
      return false;
    }
  }

  // Send password reset email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthError(e));
    } catch (e) {
      throw Exception('An unexpected error occurred. Please try again.');
    }
  }

  // Update user profile
  Future<void> updateUserProfile({
    String? displayName,
    String? photoURL,
    UserRole? role,
  }) async {
    try {
      final User? user = _auth.currentUser;

      if (user == null) {
        throw Exception('No user is currently signed in');
      }

      await user.updateProfile(
        displayName: displayName ?? user.displayName,
        photoURL: photoURL ?? user.photoURL,
      );

      await user.reload();
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthError(e));
    } catch (e) {
      throw Exception('An unexpected error occurred. Please try again.');
    }
  }

  // Convert Firebase User to UserModel
  UserModel? userFromFirebase(User? user) {
    if (user == null) return null;

    return UserModel(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
      photoURL: user.photoURL,
      role:
          UserRole.student, // Default role, can be updated based on your needs
      createdAt: user.metadata.creationTime ?? DateTime.now(),
      lastLoginAt: user.metadata.lastSignInTime ?? DateTime.now(),
    );
  }

  // Handle authentication errors
  String _handleAuthError(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return 'The email address is invalid.';
      case 'user-disabled':
        return 'This user account has been disabled.';
      case 'user-not-found':
        return 'No user found with this email.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'operation-not-allowed':
        return 'Email/password accounts are not enabled.';
      case 'weak-password':
        return 'The password is too weak.';
      case 'too-many-requests':
        return 'Too many requests. Please try again later.';
      default:
        return 'Authentication failed. Please try again.';
    }
  }

  // Validate email format
  bool isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  // Validate password strength
  bool isValidPassword(String password) {
    return password.length >= 6;
  }
}
