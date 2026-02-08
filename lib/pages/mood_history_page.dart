import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class MoodHistoryPage extends StatefulWidget {
  const MoodHistoryPage({super.key});

  @override
  State<MoodHistoryPage> createState() => _MoodHistoryPageState();
}

class _MoodHistoryPageState extends State<MoodHistoryPage> {
  final User? user = FirebaseAuth.instance.currentUser;

  // --- 1. DELETE FUNCTION 🗑️ ---
  Future<void> _deleteMood(String docId) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Entry?"),
        content: const Text("This cannot be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context); // Close dialog
              await FirebaseFirestore.instance
                  .collection('users')
                  .doc(user!.uid)
                  .collection('moods')
                  .doc(docId)
                  .delete();
              if (mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text("Deleted 🗑️")));
              }
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // --- 2. EDIT FUNCTION ✏️ ---
  Future<void> _editMood(
      String docId, String currentMood, String currentNote) async {
    String newMood = currentMood;
    TextEditingController noteController =
        TextEditingController(text: currentNote);

    List<String> moods = ['Happy', 'Sad', 'Angry', 'Anxious', 'Neutral'];

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, setState) {
        return AlertDialog(
          title: const Text("Edit Entry"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Dropdown to change Mood
              DropdownButton<String>(
                value: moods.contains(newMood) ? newMood : moods[0],
                isExpanded: true,
                onChanged: (String? value) {
                  if (value != null) {
                    setState(() => newMood = value);
                  }
                },
                items: moods.map<DropdownMenuItem<String>>((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              // Text Field to change Note
              TextField(
                controller: noteController,
                decoration: const InputDecoration(labelText: "Note"),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () async {
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(user!.uid)
                    .collection('moods')
                    .doc(docId)
                    .update({
                  'mood': newMood,
                  'note': noteController.text.trim(),
                });
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Updated! ✅")));
                }
              },
              child: const Text("Save"),
            ),
          ],
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Mood History"),
        backgroundColor: Colors.teal,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user?.uid)
            .collection('moods')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          var docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return const Center(
              child: Text("No mood logs yet! Start tracking. 📝"),
            );
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              var data = docs[index].data() as Map<String, dynamic>;
              String docId = docs[index].id; // We need ID for edit/delete

              String mood = data['mood'] ?? 'Unknown';
              String note = data['note'] ?? '';

              // Crash Fix Logic
              DateTime date;
              var timestamp = data['timestamp'];
              if (timestamp is int) {
                date = DateTime.fromMillisecondsSinceEpoch(timestamp);
              } else if (timestamp is Timestamp) {
                date = timestamp.toDate();
              } else {
                date = DateTime.now();
              }
              String formattedDate = DateFormat('MMM d, h:mm a').format(date);

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.teal.shade100,
                    child: Text(
                      _getMoodEmoji(mood),
                      style: const TextStyle(fontSize: 20),
                    ),
                  ),
                  title: Text(mood,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(note.isNotEmpty ? note : "No note"),
                      Text(formattedDate,
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 11)),
                    ],
                  ),
                  // --- 3. NEW BUTTONS HERE ---
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit,
                            color: Colors.blue, size: 20),
                        onPressed: () => _editMood(docId, mood, note),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete,
                            color: Colors.red, size: 20),
                        onPressed: () => _deleteMood(docId),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _getMoodEmoji(String mood) {
    if (mood.contains('Happy')) return '😊';
    if (mood.contains('Sad')) return '😔';
    if (mood.contains('Angry')) return '😡';
    if (mood.contains('Anxious')) return '😰';
    if (mood.contains('Neutral')) return '😐';
    return '😶';
  }
}
