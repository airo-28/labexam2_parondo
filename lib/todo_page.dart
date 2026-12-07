import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'todo_service.dart';

/// Single-page To-Do List with Firestore CRUD.
class TodoPage extends StatefulWidget {
  const TodoPage({super.key});

  @override
  State<TodoPage> createState() => _TodoPageState();
}

class _TodoPageState extends State<TodoPage> {
  final TodoService _service = TodoService();
  final TextEditingController _taskController = TextEditingController();
  String? _errorText; // validation message under the text field

  // Colors used across the page (design consistency)
  static const Color _primary = Color(0xFF0F6A87);
  static const Color _background = Color(0xFFF8F9FB);
  static const Color _fieldColor = Color(0xFFF0F3F5);
  static const Color _cardColor = Color(0xFFF5F9FD);

  @override
  void dispose() {
    _taskController.dispose();
    super.dispose();
  }

  // Small helper to show feedback at the bottom of the screen.
  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // CREATE: validate, then save the task to Firestore.
  Future<void> _addTask() async {
    final title = _taskController.text.trim();

    // Input validation: prevent empty (or spaces-only) tasks.
    if (title.isEmpty) {
      setState(() => _errorText = 'Task cannot be empty');
      return;
    }
    setState(() => _errorText = null);

    try {
      await _service.addTask(title);
      if (!mounted) return;
      _taskController.clear();
      FocusScope.of(context).unfocus();
      _showMessage('Task added');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Failed to add task: $e');
    }
  }

  // UPDATE: open a dialog with the current title, validate, then save.
  Future<void> _editTask(String id, String currentTitle) async {
    final editController = TextEditingController(text: currentTitle);
    String? dialogError;

    final newTitle = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        // StatefulBuilder lets the dialog show its own error message.
        return StatefulBuilder(
          builder: (_, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Task'),
              content: TextField(
                controller: editController,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Task name',
                  errorText: dialogError,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final text = editController.text.trim();
                    if (text.isEmpty) {
                      setDialogState(
                        () => dialogError = 'Task cannot be empty',
                      );
                      return;
                    }
                    Navigator.pop(dialogContext, text); // return the new text
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    // Cancelled or unchanged: do nothing.
    if (newTitle == null || newTitle == currentTitle) return;

    try {
      await _service.updateTask(id, newTitle);
      if (!mounted) return;
      _showMessage('Task updated');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Failed to update task: $e');
    }
  }

  // DELETE: ask for confirmation, then remove the document.
  Future<void> _deleteTask(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Task'),
        content: const Text('Are you sure you want to delete this task?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _service.deleteTask(id);
      if (!mounted) return;
      _showMessage('Task deleted');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Failed to delete task: $e');
    }
  }

  // Top section: TextField + Add button.
  Widget _buildInputRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextField(
            controller: _taskController,
            onSubmitted: (_) => _addTask(), // keyboard "done" also adds
            decoration: InputDecoration(
              hintText: 'Add a new task...',
              errorText: _errorText,
              filled: true,
              fillColor: _fieldColor,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 18,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 56,
          height: 56,
          child: ElevatedButton(
            onPressed: _addTask,
            style: ElevatedButton.styleFrom(
              backgroundColor: _primary,
              foregroundColor: Colors.white,
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Icon(Icons.add, size: 28),
          ),
        ),
      ],
    );
  }

  // Bottom section: live list of tasks from Firestore (READ).
  Widget _buildTaskList() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _service.getTasks(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Something went wrong.'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const Center(child: Text('No tasks yet. Add one above!'));
        }

        return ListView.separated(
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final doc = docs[index];
            final String title = doc.data()['title'] ?? '';

            return Card(
              color: _cardColor,
              elevation: 1,
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.only(left: 16, right: 8),
                title: Text(title),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Edit',
                      icon: const Icon(Icons.edit, color: Colors.grey),
                      onPressed: () => _editTask(doc.id, title),
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => _deleteTask(doc.id),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        // TODO: change to your own last name if needed
        title: const Text('Labexam2_Parondo'),
        backgroundColor: _background,
        scrolledUnderElevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildInputRow(),
            const SizedBox(height: 20),
            Expanded(child: _buildTaskList()),
          ],
        ),
      ),
    );
  }
}
