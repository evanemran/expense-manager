// Placeholder Firebase options.
// Replace by running FlutterFire CLI: `flutterfire configure`
// See README.md for SHA-1 and Apple Sign In setup.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        return android;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'YOUR_ANDROID_API_KEY',
    appId: '1:000000000000:android:placeholder',
    messagingSenderId: '000000000000',
    projectId: 'expense-manager-placeholder',
    storageBucket: 'expense-manager-placeholder.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'YOUR_IOS_API_KEY',
    appId: '1:000000000000:ios:placeholder',
    messagingSenderId: '000000000000',
    projectId: 'expense-manager-placeholder',
    storageBucket: 'expense-manager-placeholder.appspot.com',
    iosBundleId: 'com.evanemran.expenseManager',
    iosClientId: 'YOUR_IOS_CLIENT_ID.apps.googleusercontent.com',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'YOUR_WEB_API_KEY',
    appId: '1:000000000000:web:placeholder',
    messagingSenderId: '000000000000',
    projectId: 'expense-manager-placeholder',
    storageBucket: 'expense-manager-placeholder.appspot.com',
    authDomain: 'expense-manager-placeholder.firebaseapp.com',
  );
}
