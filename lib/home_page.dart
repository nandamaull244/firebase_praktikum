import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _controller = TextEditingController();
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  void _addTodo() {
    final task = _controller.text.trim();
    final user = _auth.currentUser; // Ambil tanpa tanda seru (!)
    if (task.isEmpty || user == null) return;

    _firestore.collection('users').doc(user.uid).collection('todos').add({
      'task': task,
      'isDone': false,
      'createdAt': Timestamp.now(),
    });
    _controller.clear();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    // Cegah crash saat user baru saja klik logout
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Colors.grey[300],
      appBar: AppBar(
        backgroundColor: Colors.grey[900],
        elevation: 0,
        toolbarHeight: 90,
        title: const Row(
          children: [
            Icon(Icons.check_circle_outline, color: Colors.white),
            SizedBox(width: 10),
            Text(
              'Todo App',
              style: TextStyle(color: Colors.white, fontSize: 24),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => _auth.signOut(),
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            color: Colors.white,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Text(
              'Welcome, ${user.email ?? 'User'}!',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      labelText: 'Enter a task',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (value) => _addTodo(),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  onPressed: _addTodo,
                  icon: const Icon(
                    Icons.add_circle,
                    size: 50,
                    color: Colors.blue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _firestore
                    .collection('users')
                    .doc(user.uid)
                    .collection('todos')
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  // 1. Tangani jika ada error dari Firestore (misal: Rules)
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  // 2. Tangani saat sedang loading
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  // 3. Pastikan data benar-benar tidak null sebelum menggunakan (!)
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(
                      child: Text('No tasks yet. Add a task!'),
                    );
                  }

                  final todos = snapshot.data!.docs;
                  return ListView(
                    children: todos.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final isDone = data['isDone'] == true;
                      return ListTile(
                        leading: Checkbox(
                          value: isDone,
                          onChanged: (value) {
                            doc.reference.update({'isDone': value ?? false});
                          },
                        ),
                        title: Text(
                          data['task'] ?? '',
                          style: isDone
                              ? const TextStyle(
                                  decoration: TextDecoration.lineThrough,
                                  color: Colors.grey,
                                )
                              : null,
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => doc.reference.delete(),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
