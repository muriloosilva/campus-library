import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../routes.dart';
import '../services/book_service.dart';
import '../widgets/notice.dart';
import 'books_screen.dart';

// Book detail. Only the id arrives: the book is fetched from the API, so the
// data is current. Pops with true after a successful edit or delete.
class BookScreen extends StatefulWidget {
  const BookScreen({super.key, this.id});

  // Null after a browser reload (route arguments live in memory): shows the list.
  final int? id;

  @override
  State<BookScreen> createState() => _BookScreenState();
}

class _BookScreenState extends State<BookScreen> {
  late Future<Book> request;
  // Why the delete was refused (for example, the book is checked out).
  String? error;

  @override
  void initState() {
    super.initState();
    if (widget.id != null) {
      request = context.read<BookService>().get(widget.id!);
    }
  }

  void retry() {
    setState(() {
      request = context.read<BookService>().get(widget.id!);
    });
  }

  Future<void> edit(Book book) async {
    final saved = await Navigator.pushNamed(
      context,
      AppRoutes.bookForm,
      arguments: book,
    );
    if (saved == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  Future<void> delete(Book book) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${book.title}?'),
        content: const Text('Are you sure? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    try {
      await context.read<BookService>().delete(book.id);
    } on BookError catch (e) {
      if (!mounted) return;
      setState(() {
        error = '$e';
      });
      showNotice(context, 'Could not delete', error: true);
      return;
    }
    if (!mounted) return;
    showNotice(context, 'Book deleted');
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.id == null) {
      return const BooksScreen();
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Book')),
      body: FutureBuilder<Book>(
        future: request,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off, size: 56),
                  const SizedBox(height: 16),
                  const Text('Could not load the book'),
                  const SizedBox(height: 8),
                  Text(
                    '${snapshot.error}',
                    style: const TextStyle(color: Colors.red),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: retry,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            );
          }
          final book = snapshot.data!;
          return ListView(
            children: [
              ListTile(
                leading: const Icon(Icons.menu_book),
                title: const Text('Title'),
                subtitle: Text(book.title),
              ),
              ListTile(
                leading: const Icon(Icons.calendar_month),
                title: const Text('Year'),
                subtitle: Text('${book.year}'),
              ),
              ListTile(
                leading: Icon(
                  book.available ? Icons.check_circle : Icons.schedule,
                ),
                title: const Text('Status'),
                subtitle: Text(book.available ? 'Available' : 'Checked out'),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => edit(book),
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit'),
                  ),
                  const SizedBox(width: 16),
                  OutlinedButton.icon(
                    onPressed: () => delete(book),
                    icon: const Icon(Icons.delete),
                    label: const Text('Delete'),
                  ),
                ],
              ),
              if (error != null) ...[
                const SizedBox(height: 16),
                Text(
                  error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
