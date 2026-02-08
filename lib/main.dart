/*
 * PROJECT: Wellness Module Chat Application
 * DEVELOPER: SITI JARIANAH BINTI JAAFAR
 * * ARCHITECTURE:
 * - Frontend: Flutter (Material Design)
 * - Backend: Google Firebase (Firestore NoSQL)
 * - Auth: Firebase Authentication
 * * KEY FEATURES:
 * - Real-time Data Persistence (StreamBuilders)
 * - Robust Error Handling (Type Safe Checks)
 * - Secure User Data Isolation
 */
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_chat_demo/constants/app_constants.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart'; // <--- ADD THIS if "kIsWeb" is red
import 'package:flutter_chat_demo/pages/splash_page.dart';

import 'constants/color_constants.dart';
import 'pages/pages.dart';
import 'providers/providers.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kIsWeb) {
    // WEB: Use these specific keys
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyDeqvWLCZ6-cqzNKerpjKt18ilzhcE-OtI",
        authDomain: "mentalhealth-chatapps.firebaseapp.com",
        projectId: "mentalhealth-chatapps",
        storageBucket: "mentalhealth-chatapps.firebasestorage.app",
        messagingSenderId: "1013409882361",
        appId: "1:1013409882361:web:9b97809c09dd2103e7c228",
      ),
    );
  } else {
    // MOBILE: Use the google-services.json file automatically
    await Firebase.initializeApp();
  }

  // Keep this part! Your app needs it for login sessions
  SharedPreferences prefs = await SharedPreferences.getInstance();
  runApp(MyApp(prefs: prefs));
}

class MyApp extends StatelessWidget {
  final SharedPreferences prefs;

  MyApp({required this.prefs});

  final _firebaseFirestore = FirebaseFirestore.instance;
  final _firebaseStorage = FirebaseStorage.instance;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(
            firebaseAuth: FirebaseAuth.instance,
            googleSignIn: GoogleSignIn(),
            prefs: this.prefs,
            firebaseFirestore: this._firebaseFirestore,
          ),
        ),
        Provider<SettingProvider>(
          create: (_) => SettingProvider(
            prefs: this.prefs,
            firebaseFirestore: this._firebaseFirestore,
            firebaseStorage: this._firebaseStorage,
          ),
        ),
        Provider<HomeProvider>(
          create: (_) => HomeProvider(
            firebaseFirestore: this._firebaseFirestore,
          ),
        ),
        Provider<ChatProvider>(
          create: (_) => ChatProvider(
            prefs: this.prefs,
            firebaseFirestore: this._firebaseFirestore,
            firebaseStorage: this._firebaseStorage,
          ),
        ),
      ],
      child: MaterialApp(
        title: AppConstants.appTitle,
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: ColorConstants.themeColor,
        ),
        home: const SplashPage(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
