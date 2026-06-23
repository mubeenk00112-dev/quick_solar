// Firebase configuration for quicksolar-7571d
// Generated from google-services.json and firebase.json
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDVXK7xxciurHOSa6V-IGUAMgCB6JiYN8E',
    appId: '1:524846205277:web:3b2af77df5bbbf7f0080b4',
    messagingSenderId: '524846205277',
    projectId: 'quicksolar-7571d',
    authDomain: 'quicksolar-7571d.firebaseapp.com',
    storageBucket: 'quicksolar-7571d.firebasestorage.app',
    databaseURL: 'https://quicksolar-7571d-default-rtdb.firebaseio.com',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDVXK7xxciurHOSa6V-IGUAMgCB6JiYN8E',
    appId: '1:524846205277:android:488b4504b1846a420080b4',
    messagingSenderId: '524846205277',
    projectId: 'quicksolar-7571d',
    storageBucket: 'quicksolar-7571d.firebasestorage.app',
    databaseURL: 'https://quicksolar-7571d-default-rtdb.firebaseio.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDVXK7xxciurHOSa6V-IGUAMgCB6JiYN8E',
    appId: '1:524846205277:ios:98a4bdaa6b4621950080b4',
    messagingSenderId: '524846205277',
    projectId: 'quicksolar-7571d',
    storageBucket: 'quicksolar-7571d.firebasestorage.app',
    databaseURL: 'https://quicksolar-7571d-default-rtdb.firebaseio.com',
    iosBundleId: 'com.quicksolar.quickSolar',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyDVXK7xxciurHOSa6V-IGUAMgCB6JiYN8E',
    appId: '1:524846205277:ios:98a4bdaa6b4621950080b4',
    messagingSenderId: '524846205277',
    projectId: 'quicksolar-7571d',
    storageBucket: 'quicksolar-7571d.firebasestorage.app',
    databaseURL: 'https://quicksolar-7571d-default-rtdb.firebaseio.com',
    iosBundleId: 'com.quicksolar.quickSolar',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyDVXK7xxciurHOSa6V-IGUAMgCB6JiYN8E',
    appId: '1:524846205277:web:3db9de89277878af0080b4',
    messagingSenderId: '524846205277',
    projectId: 'quicksolar-7571d',
    storageBucket: 'quicksolar-7571d.firebasestorage.app',
    databaseURL: 'https://quicksolar-7571d-default-rtdb.firebaseio.com',
  );
}
