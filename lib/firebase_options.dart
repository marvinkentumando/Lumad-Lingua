// File generated for Lumad Lingua Firebase Web and Multi-platform initialization.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Example:
/// ```dart
/// import 'firebase_options.dart';
/// // ...
/// await Firebase.initializeApp(
///   options: DefaultFirebaseOptions.currentPlatform,
/// );
/// ```
class DefaultFirebaseOptions {
  static const String _firebaseApiKey = String.fromEnvironment(
    'FIREBASE_API_KEY',
    defaultValue: 'AIzaSyB5h2-F6KCKrT4MUmQroIS7MdqJNimY_MU',
  );

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: _firebaseApiKey,
    appId: '1:840659847924:web:cf268ef8f5b83d32796ca1',
    messagingSenderId: '840659847924',
    projectId: 'lumad-lingua',
    authDomain: 'lumad-lingua.firebaseapp.com',
    storageBucket: 'lumad-lingua.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: _firebaseApiKey,
    appId: '1:840659847924:android:037b61c4aba7b7bc796ca1',
    messagingSenderId: '840659847924',
    projectId: 'lumad-lingua',
    storageBucket: 'lumad-lingua.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: _firebaseApiKey,
    appId: '1:840659847924:ios:037b61c4aba7b7bc796ca1',
    messagingSenderId: '840659847924',
    projectId: 'lumad-lingua',
    storageBucket: 'lumad-lingua.firebasestorage.app',
    iosBundleId: 'com.lumadlingua.lumad_lingua',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: _firebaseApiKey,
    appId: '1:840659847924:ios:037b61c4aba7b7bc796ca1',
    messagingSenderId: '840659847924',
    projectId: 'lumad-lingua',
    storageBucket: 'lumad-lingua.firebasestorage.app',
    iosBundleId: 'com.lumadlingua.lumad_lingua',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: _firebaseApiKey,
    appId: '1:840659847924:web:cf268ef8f5b83d32796ca1',
    messagingSenderId: '840659847924',
    projectId: 'lumad-lingua',
    authDomain: 'lumad-lingua.firebaseapp.com',
    storageBucket: 'lumad-lingua.firebasestorage.app',
  );
}
