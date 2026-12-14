import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../services/book_service.dart';
import '../widgets/notice.dart';
import 'books_screen.dart';

// Create and edit in one screen: without a book it creates (POST), with one
// it edits (PATCH). Pops with true after saving.
class BookFormScreen extends StatefulWidget {
  const BookFormScreen({super.key, this.book});

  final Book? book;

  @override
  State<BookFormScreen> createState() => _BookFormScreenState();
}

class _BookFormScreenState extends State<BookFormScreen> {
  final formKey = GlobalKey<FormState>();
  final title = TextEditingController();
  final year = TextEditingController();
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    if (widget.book != null) {
      title.text = widget.book!.title;
      year.text = '${widget.book!.year}';
    }
  }

  Future<void> save() async {
    // Client-side validation first; the API validates again and may still refuse.
    if (!formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    final service = context.read<BookService>();
    try {
      if (widget.book == null) {
        await service.create(title.text, int.parse(year.text));
      } else {
        await service.update(widget.book!.id, title.text, int.parse(year.text));
      }
    } on BookError catch (e) {
      if (!mounted) return;
      setState(() {
        saving = false;
        error = '$e';
      });
      showNotice(context, 'Could not save', error: true);
      return;
    }
    if (!mounted) return;
    showNotice(context, 'Book saved');
    Navigator.pop(context, true);
  }

  @override
  void dispose() {
    title.dispose();
    year.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // After a browser reload the form is the first route and nobody receives
    // the result, so it shows the list instead.
    if (ModalRoute.of(context)!.isFirst) {
      return const BooksScreen();
    }
    final editing = widget.book != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Edit book' : 'New book')),
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.all(24),
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: title,
                    decoration: const InputDecoration(
                      labelText: 'Title',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if ((value ?? '').trim().isEmpty) {
                        return 'Enter the title';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: year,
                    decoration: const InputDecoration(
                      labelText: 'Year',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (int.tryParse(value ?? '') == null) {
                        return 'Enter the year, digits only';
                      }
                      return null;
                    },
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ],
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: saving ? null : save,
                    child: Text(saving ? 'Saving...' : 'Save'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
