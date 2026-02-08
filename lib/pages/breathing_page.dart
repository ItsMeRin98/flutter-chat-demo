import 'package:flutter/material.dart';

class BreathingPage extends StatefulWidget {
  const BreathingPage({super.key});

  @override
  State<BreathingPage> createState() => _BreathingPageState();
}

class _BreathingPageState extends State<BreathingPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4), // 4 seconds in, 4 seconds out
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.teal[50], // Soothing background
      appBar: AppBar(
          title: const Text("Take a Breath"), backgroundColor: Colors.teal),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text("Breathe In... Breathe Out...",
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.teal)),
            const SizedBox(height: 40),
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Container(
                  height:
                      150 + (_controller.value * 100), // Grows from 150 to 250
                  width: 150 + (_controller.value * 100),
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.teal.withOpacity(0.3 +
                          (_controller.value * 0.5)), // Gets darker as it grows
                      boxShadow: [
                        BoxShadow(
                            color: Colors.teal.withOpacity(0.5),
                            blurRadius: 20,
                            spreadRadius: 5)
                      ]),
                  child: const Center(
                      child: Icon(Icons.air, color: Colors.white, size: 50)),
                );
              },
            ),
            const SizedBox(height: 50),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("I feel better"),
            )
          ],
        ),
      ),
    );
  }
}
