// File generated for Firebase project: lototet-54e56
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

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
      case TargetPlatform.macOS:
        return ios;
      case TargetPlatform.windows:
        return web;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDO5XJaOwFYXqPuWAN2zCzrsuoo29nWQhE',
    appId: '1:1057688622020:web:e46f3d9f24310adda4ca91',
    messagingSenderId: '1057688622020',
    projectId: 'lototet-54e56',
    authDomain: 'lototet-54e56.firebaseapp.com',
    databaseURL: 'https://lototet-54e56-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'lototet-54e56.firebasestorage.app',
    measurementId: 'G-770ZV5LPNY',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBRT-G5ud_UUtFa24_eZct3vYy7GGTO4cU',
    appId: '1:1057688622020:android:c6fdf59589001a23a4ca91',
    messagingSenderId: '1057688622020',
    projectId: 'lototet-54e56',
    databaseURL: 'https://lototet-54e56-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'lototet-54e56.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCn4vKvqM33ovuF-nwc4yFyL_tdFMuMh8w',
    appId: '1:1057688622020:ios:98bf5ed6f52d66b8a4ca91',
    messagingSenderId: '1057688622020',
    projectId: 'lototet-54e56',
    databaseURL: 'https://lototet-54e56-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'lototet-54e56.firebasestorage.app',
    iosBundleId: 'com.lototet.lototet',
  );
}
