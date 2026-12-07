import 'package:cloud_firestore/cloud_firestore.dart';

/// Handles every Firestore operation (CRUD) for the To-Do app.
class TodoService {
  // Reference to the "tasks" collection in Firestore.
  final CollectionReference<Map<String, dynamic>> tasks = FirebaseFirestore
      .instance
      .collection('tasks');

  // CREATE: add a new document with an auto-generated ID.
  Future<void> addTask(String title) {
    return tasks.add({'title': title, 'createdAt': Timestamp.now()});
  }

  // READ: a live stream. The UI rebuilds automatically on every change.
  Stream<QuerySnapshot<Map<String, dynamic>>> getTasks() {
    return tasks.orderBy('createdAt').snapshots();
  }

  // UPDATE: change the title of one document.
  Future<void> updateTask(String id, String title) {
    return tasks.doc(id).update({'title': title});
  }

  // DELETE: remove one document.
  Future<void> deleteTask(String id) {
    return tasks.doc(id).delete();
  }
}
