import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform;
import 'package:flutter/material.dart' show TargetPlatform;

// Firebase configuration for all platforms
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    // Web configuration
    if (kIsWeb) {
      return web;
    }
    // iOS configuration
    else if (defaultTargetPlatform == TargetPlatform.iOS) {
      return ios;
    }
    // Android configuration (default for mobile)
    else {
      return android;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDHu7-5wfE5qS8ZtMU_aEYcn6IxXL6VD78',
    appId: '1:850338879663:web:189c5a81907796578ff30e',
    messagingSenderId: '850338879663',
    projectId: 'mockmateai-66988',
    storageBucket: 'mockmateai-66988.firebasestorage.app',
    authDomain: 'mockmateai-66988.firebaseapp.com',
    measurementId: 'G-XXXXXXXXXX',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDHu7-5wfE5qS8ZtMU_aEYcn6IxXL6VD78',
    appId: '1:850338879663:android:81907796578ff30e189c5a',
    messagingSenderId: '850338879663',
    projectId: 'mockmateai-66988',
    storageBucket: 'mockmateai-66988.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDHu7-5wfE5qS8ZtMU_aEYcn6IxXL6VD78',
    appId: '1:850338879663:ios:81907796578ff30e189c5a',
    messagingSenderId: '850338879663',
    projectId: 'mockmateai-66988',
    storageBucket: 'mockmateai-66988.firebasestorage.app',
    iosBundleId: 'com.example.mockmateai',
  );
}