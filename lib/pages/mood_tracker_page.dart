import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluttertoast/fluttertoast.dart';
// If this import is red, change it to your specific path or just use Colors.teal
import '../constants/color_constants.dart';

class MoodTrackerPage extends StatefulWidget {
  const MoodTrackerPage({super.key});

  @override
  State<MoodTrackerPage> createState() => _MoodTrackerPageState();
}

class _MoodTrackerPageState extends State<MoodTrackerPage> {
  // ==========================================================
  // 1. STATE VARIABLES
  // We track the 'selectedMood' index to highlight the UI,
  // and a text controller for the optional journal note.
  // ==========================================================
  int _selectedMoodIndex = -1; // -1 means no mood selected yet
  final TextEditingController _noteController = TextEditingController();
  bool _isSubmitting = false; // Prevents double-tapping the save button

  // The list of available moods (Data Model for UI)
  final List<Map<String, dynamic>> _moods = [
    {
      'label': 'Happy',
      'icon': Icons.sentiment_very_satisfied,
      'color': Colors.green
    },
    {
      'label': 'Good',
      'icon': Icons.sentiment_satisfied,
      'color': Colors.lightGreen
    },
    {
      'label': 'Neutral',
      'icon': Icons.sentiment_neutral,
      'color': Colors.amber
    },
    {
      'label': 'Sad',
      'icon': Icons.sentiment_dissatisfied,
      'color': Colors.orange
    },
    {
      'label': 'Awful',
      'icon': Icons.sentiment_very_dissatisfied,
      'color': Colors.red
    },
  ];

  // ==========================================================
  // 2. CORE LOGIC: SAVING TO FIRESTORE
  // This function handles the database write operation.
  // It includes error handling and a loading state.
  // ==========================================================
  Future<void> _saveMood() async {
    // A. Validation: Ensure the user actually picked a mood
    if (_selectedMoodIndex == -1) {
      Fluttertoast.showToast(msg: "Please select a mood first!");
      return;
    }

    setState(() {
      _isSubmitting = true; // Show loading spinner
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // B. Data Construction: Prepare the JSON payload
        // We use FieldValue.serverTimestamp() for accuracy.
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection(
                'moods') // Ensure this matches your History Page collection name
            .add({
          'mood': _moods[_selectedMoodIndex]['label'],
          'color': _moods[_selectedMoodIndex]['color']
              .value, // Save int value of color
          'note': _noteController.text.trim(),
          'timestamp': FieldValue
              .serverTimestamp(), // Critical for sorting history later
        });

        // C. Success Feedback
        Fluttertoast.showToast(msg: "Mood logged successfully!");
        if (mounted) Navigator.pop(context); // Return to Home
      }
    } catch (e) {
      // D. Error Handling
      Fluttertoast.showToast(msg: "Error saving mood: $e");
      setState(() {
        _isSubmitting = false; // Stop loading spinner so they can try again
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Daily Mood Check-in"),
        // Use Colors.teal if ColorConstants is missing
        backgroundColor: Colors.teal,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              "How are you feeling right now?",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 30),

            // ==========================================================
            // 3. UI GENERATION: GRID VIEW
            // We use Wrap or GridView to dynamically generate the mood
            // buttons based on our list. This makes the code cleaner
            // than hardcoding 5 separate buttons.
            // ==========================================================
            Wrap(
              spacing: 15,
              runSpacing: 15,
              alignment: WrapAlignment.center,
              children: List.generate(_moods.length, (index) {
                final isSelected = _selectedMoodIndex == index;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedMoodIndex = index;
                    });
                  },
                  child: Container(
                    width: 80,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      // Highlight the selected item with a border and color
                      color: isSelected
                          ? _moods[index]['color'].withOpacity(0.2)
                          : Colors.grey[100],
                      border: Border.all(
                        color: isSelected
                            ? _moods[index]['color']
                            : Colors.transparent,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          _moods[index]['icon'],
                          size: 40,
                          color: _moods[index]['color'],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _moods[index]['label'],
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isSelected ? Colors.black : Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),

            const SizedBox(height: 40),

            // ==========================================================
            // 4. USER INPUT: OPTIONAL NOTE
            // Allows the user to add context to their mood.
            // ==========================================================
            TextField(
              controller: _noteController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: "Add a note (Optional)",
                hintText: "Why do you feel this way?",
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Colors.grey[50],
              ),
            ),

            const SizedBox(height: 30),

            // ==========================================================
            // 5. ACTION BUTTON with LOADING STATE
            // The button disables itself when submitting to prevent duplicates.
            // ==========================================================
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _saveMood,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: _isSubmitting
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("Save Entry", style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
