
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
    apiKey: 'AIzaSyCaNwIs2qYkahUoelCLrrg8JYI9SXxiMJA',
    appId: '1:692899069813:web:2f454973027a0647a8dd3c',
    messagingSenderId: '692899069813',
    projectId: 'bajagbooking',
    authDomain: 'bajagbooking.firebaseapp.com',
    databaseURL: 'https://bajagbooking-default-rtdb.firebaseio.com',
    storageBucket: 'bajagbooking.appspot.com',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCGkZhP6ZoUdwdWVZcRVIds56_Ts-BZmzk',
    appId: '1:692899069813:android:95ff72177d917ddaa8dd3c',
    messagingSenderId: '692899069813',
    projectId: 'bajagbooking',
    databaseURL: 'https://bajagbooking-default-rtdb.firebaseio.com',
    storageBucket: 'bajagbooking.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAO71quwfvvVPz_kSMF1-bUVeMUt8qLvRQ',
    appId: '1:692899069813:ios:413145cb1fc84184a8dd3c',
    messagingSenderId: '692899069813',
    projectId: 'bajagbooking',
    databaseURL: 'https://bajagbooking-default-rtdb.firebaseio.com',
    storageBucket: 'bajagbooking.appspot.com',
    iosBundleId: 'com.example.finalEvent',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyAO71quwfvvVPz_kSMF1-bUVeMUt8qLvRQ',
    appId: '1:692899069813:ios:413145cb1fc84184a8dd3c',
    messagingSenderId: '692899069813',
    projectId: 'bajagbooking',
    databaseURL: 'https://bajagbooking-default-rtdb.firebaseio.com',
    storageBucket: 'bajagbooking.appspot.com',
    iosBundleId: 'com.example.finalEvent',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyCaNwIs2qYkahUoelCLrrg8JYI9SXxiMJA',
    appId: '1:692899069813:web:b69834dd547a462ba8dd3c',
    messagingSenderId: '692899069813',
    projectId: 'bajagbooking',
    authDomain: 'bajagbooking.firebaseapp.com',
    databaseURL: 'https://bajagbooking-default-rtdb.firebaseio.com',
    storageBucket: 'bajagbooking.appspot.com',
  );

}
