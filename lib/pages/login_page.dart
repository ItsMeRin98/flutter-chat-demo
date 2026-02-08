import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import '../constants/app_constants.dart';
import '../constants/color_constants.dart';
import '../providers/auth_provider.dart';
import 'home_page.dart';
import 'signup_page.dart';
import '../widgets/loading_view.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // ==========================================================
  // 1. RISK MANAGEMENT & COMPLIANCE (The Disclaimer)
  // Since this app deals with mental health, it is critical to
  // include a legal/medical disclaimer. This protects the
  // developers from liability and ensures the user understands
  // this is a self-help tool, not a doctor.
  // ==========================================================
  void _showDisclaimerDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange),
            SizedBox(width: 10),
            Text("Medical Disclaimer"),
          ],
        ),
        content: const SingleChildScrollView(
          child: Text(
            "The content in this app is for educational and self-help purposes only.\n\n"
            "It is NOT a substitute for professional medical advice, diagnosis, or treatment.\n\n"
            "Always seek the advice of your physician or other qualified health provider with any questions you may have regarding a medical condition.\n\n"
            "If you are in crisis, please call your local emergency number immediately.",
            style: TextStyle(fontSize: 14),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("I Understand",
                style: TextStyle(color: Colors.teal)),
          ),
        ],
      ),
    );
  }

  // -------------------------------
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // ==========================================================
  // 2. ASYNCHRONOUS AUTHENTICATION LOGIC
  // This function handles the Email/Password login flow.
  // It wraps the API call in a try/catch block to gracefully
  // handle errors (like "Wrong Password" or "No Internet").
  // ==========================================================
  Future<void> signInWithEmail() async {
    try {
      // 1. Attempt Login with Firebase Auth
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      // ==========================================================
      // 3. RACE CONDITION HANDLING (The "Safety Delay")
      // Problem: Sometimes Firebase updates the 'User' state faster
      // than the Navigator can build the next page, causing glitches.
      // Solution: We pause for 1 second. This gives the 'AuthProvider'
      // enough time to update its listeners before we force the
      // screen transition.
      // ==========================================================
      await Future.delayed(Duration(seconds: 1));

      // 4. Safety Check: Ensure the widget is still on screen
      if (!mounted) return;

      // 5. Manual Navigation (Fallback)
      // If the auto-redirect hasn't happened yet, we force it here.
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => HomePage()),
      );
    } catch (e) {
      // User Feedback: Show the exact error message (e.g., "User not found")
      Fluttertoast.showToast(msg: "Login Failed: ${e.toString()}");
    }
  }

  @override
  Widget build(BuildContext context) {
    // Accessing the AuthProvider to listen for loading states
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppConstants.loginTitle,
          style: TextStyle(color: ColorConstants.primaryColor),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(30),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // --- EMAIL INPUT ---
                  TextField(
                    controller: _emailController,
                    decoration: InputDecoration(
                      labelText: "Email",
                      prefixIcon: Icon(Icons.email),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  SizedBox(height: 10),

                  // --- PASSWORD INPUT ---
                  TextField(
                    controller: _passwordController,
                    decoration: InputDecoration(
                      labelText: "Password",
                      prefixIcon: Icon(Icons.lock),
                      border: OutlineInputBorder(),
                    ),
                    obscureText: true, // Hides the password characters
                  ),
                  SizedBox(height: 20),

                  // --- LOGIN BUTTON ---
                  ElevatedButton(
                    onPressed: signInWithEmail,
                    style: ElevatedButton.styleFrom(
                      padding:
                          EdgeInsets.symmetric(horizontal: 50, vertical: 15),
                    ),
                    child: Text("Login with Email"),
                  ),

                  SizedBox(height: 20),
                  Text("OR"),
                  SizedBox(height: 20),

                  // ==========================================================
                  // 4. OAUTH INTEGRATION (Google Sign-In)
                  // Delegates the authentication process to Google.
                  // Returns a success token which we then use to
                  // authenticate with our Firebase backend.
                  // ==========================================================
                  TextButton(
                    onPressed: () async {
                      authProvider.handleSignIn().then((isSuccess) {
                        if (isSuccess) {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (context) => HomePage()),
                          );
                        }
                      });
                    },
                    child: Text(
                      'Sign in with Google',
                      style: TextStyle(fontSize: 16, color: Colors.blue),
                    ),
                  ),

                  SizedBox(height: 30),

                  // --- REGISTRATION NAVIGATION ---
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => SignupPage()),
                      );
                    },
                    child: Text(
                      "Don't have an account? Register here",
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // --- MEDICAL DISCLAIMER LINK ---
                  TextButton.icon(
                    onPressed: _showDisclaimerDialog,
                    icon: const Icon(Icons.info_outline,
                        size: 16, color: Colors.grey),
                    label: const Text(
                      "Medical Disclaimer",
                      style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                          decoration: TextDecoration.underline),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ==========================================================
          // 5. USER FEEDBACK LOOP (Loading Spinner)
          // Uses a Stack to overlay a progress indicator when the
          // app is communicating with the server. Prevents the user
          // from spamming the login button.
          // ==========================================================
          Positioned(
            child: authProvider.status == Status.authenticating
                ? LoadingView()
                : SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
