import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../routes.dart';
import '../services/book_service.dart';
import '../widgets/app_drawer.dart';

// The book list, with title search and an "available only" filter. Filtering
// is done by the API, through query parameters.
class BooksScreen extends StatefulWidget {
  const BooksScreen({super.key});

  @override
  State<BooksScreen> createState() => _BooksScreenState();
}

class _BooksScreenState extends State<BooksScreen> {
  // Created once, not in build(), or every rebuild would hit the API again.
  late Future<List<Book>> books;
  String search = '';
  bool availableOnly = false;
  final searchField = TextEditingController();

  @override
  void initState() {
    super.initState();
    books = context.read<BookService>().list();
  }

  @override
  void dispose() {
    searchField.dispose();
    super.dispose();
  }

  void reload() {
    setState(() {
      books = context.read<BookService>().list(
        search: search,
        availableOnly: availableOnly,
      );
    });
  }

  void submitSearch(String text) {
    search = text.trim();
    reload();
  }

  void clearSearch() {
    searchField.clear();
    submitSearch('');
  }

  void toggleAvailable(bool selected) {
    availableOnly = selected;
    reload();
  }

  Widget bookList() {
    return FutureBuilder<List<Book>>(
      future: books,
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
                const Text('Could not load the books'),
                const SizedBox(height: 8),
                Text(
                  '${snapshot.error}',
                  style: const TextStyle(color: Colors.red),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: reload,
                  child: const Text('Try again'),
                ),
              ],
            ),
          );
        }
        final list = snapshot.data!;
        if (list.isEmpty) {
          final String message;
          if (search.isNotEmpty) {
            message = 'No books with "$search" in the title.';
          } else if (availableOnly) {
            message = 'No books available right now.';
          } else {
            message = 'No books yet.';
          }
          return Center(child: Text(message));
        }
        return ListView.builder(
          itemCount: list.length,
          itemBuilder: (context, i) {
            final book = list[i];
            return ListTile(
              leading: const Icon(Icons.menu_book),
              title: Text(book.title),
              subtitle: Text('${book.year}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                // The detail screen pops with true after an edit or delete.
                final changed = await Navigator.pushNamed(
                  context,
                  AppRoutes.book,
                  arguments: book.id,
                );
                if (changed == true) {
                  reload();
                }
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Books')),
      drawer: const AppDrawer(),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: searchField,
              decoration: InputDecoration(
                labelText: 'Search by title',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  tooltip: 'Clear search',
                  onPressed: clearSearch,
                ),
                border: const OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: submitSearch,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: const Text('Available only'),
                selected: availableOnly,
                onSelected: toggleAvailable,
              ),
            ),
          ),
          Expanded(child: bookList()),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'New book',
        onPressed: () async {
          final saved = await Navigator.pushNamed(context, AppRoutes.bookForm);
          if (saved == true) {
            reload();
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
