import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class MedicationPage extends StatefulWidget {
  const MedicationPage({super.key});

  @override
  State<MedicationPage> createState() => _MedicationPageState();
}

class _MedicationPageState extends State<MedicationPage> {
  final User? user = FirebaseAuth.instance.currentUser;
  final TextEditingController _medController = TextEditingController();

  // ADD MEDICATION
  Future<void> _addMed() async {
    if (_medController.text.isEmpty) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .collection('medications')
        .add({
      'name': _medController.text.trim(),
      'isTaken': false,
      'timestamp': FieldValue.serverTimestamp(),
    });
    _medController.clear();
    if (mounted) Navigator.pop(context);
  }

  // TOGGLE CHECKBOX
  Future<void> _toggleMed(String docId, bool currentStatus) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .collection('medications')
        .doc(docId)
        .update({'isTaken': !currentStatus});
  }

  // DELETE MEDICATION
  Future<void> _deleteMed(String docId) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .collection('medications')
        .doc(docId)
        .delete();
  }

  // SHOW ADD DIALOG
  void _showAddDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Add Medication"),
        content: TextField(
          controller: _medController,
          decoration:
              const InputDecoration(hintText: "e.g., Vitamin C (Morning)"),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel")),
          ElevatedButton(onPressed: _addMed, child: const Text("Add")),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text("My Medications 💊"), backgroundColor: Colors.teal),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        backgroundColor: Colors.teal,
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user?.uid)
            .collection('medications')
            .orderBy('timestamp')
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());
          var docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return const Center(child: Text("No medications added yet."));
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              var data = docs[index].data() as Map<String, dynamic>;
              bool isTaken = data['isTaken'] ?? false;

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                color: isTaken
                    ? Colors.teal.shade50
                    : Colors.white, // Greenish if taken
                child: ListTile(
                  leading: Icon(
                    isTaken ? Icons.check_circle : Icons.circle_outlined,
                    color: isTaken ? Colors.teal : Colors.grey,
                    size: 30,
                  ),
                  title: Text(
                    data['name'],
                    style: TextStyle(
                      decoration: isTaken ? TextDecoration.lineThrough : null,
                      color: isTaken ? Colors.grey : Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.redAccent),
                    onPressed: () => _deleteMed(docs[index].id),
                  ),
                  onTap: () => _toggleMed(docs[index].id, isTaken),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
