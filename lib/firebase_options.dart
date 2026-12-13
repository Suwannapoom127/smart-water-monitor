// Firebase Console client identifiers. Regenerate with FlutterFire for new platforms.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    if (defaultTargetPlatform == TargetPlatform.android) return android;
    throw UnsupportedError('Firebase รองรับ Web และ Android ในเวอร์ชันนี้');
  }

  static const web = FirebaseOptions(
    apiKey: 'AIzaSyAy0B5ucpYQmB0RZjyJgwf1mOkdU2gsInE',
    appId: '1:674773424369:web:cc2f57b102555e3cc8f150',
    messagingSenderId: '674773424369',
    projectId: 'smart-water-monitor-86587',
    authDomain: 'smart-water-monitor-86587.firebaseapp.com',
    databaseURL: 'https://smart-water-monitor-86587-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'smart-water-monitor-86587.firebasestorage.app',
    measurementId: 'G-NQDLPZB3ZW',
  );

  static const android = FirebaseOptions(
    apiKey: 'AIzaSyBo2mVO-WtIPVe_Fs5qCtKLVlo65zeUHFU',
    appId: '1:674773424369:android:b1510eb12aa89f67c8f150',
    messagingSenderId: '674773424369',
    projectId: 'smart-water-monitor-86587',
    databaseURL: 'https://smart-water-monitor-86587-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'smart-water-monitor-86587.firebasestorage.app',
  );
}
