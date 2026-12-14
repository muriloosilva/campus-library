import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/book.dart';
import 'api.dart';

class BookRepository {
  BookRepository({http.Client? client}) : client = client ?? http.Client();

  final http.Client client;

  // Each chosen filter becomes a query parameter: ?title=...&available=true.
  Future<List<Book>> list(
    String token, {
    String search = '',
    bool availableOnly = false,
  }) async {
    var uri = Uri.parse('$apiUrl/books');
    final filters = {
      if (search.isNotEmpty) 'title': search,
      if (availableOnly) 'available': 'true',
    };
    if (filters.isNotEmpty) {
      uri = uri.replace(queryParameters: filters);
    }
    final response = await client.get(
      uri,
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode != 200) {
      throw ApiException(response.statusCode, errorMessage(response.body));
    }
    final items = jsonDecode(response.body);
    return [for (final item in items) Book.fromJson(item)];
  }

  Future<Book> get(String token, int id) async {
    final response = await client.get(
      Uri.parse('$apiUrl/books/$id'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode != 200) {
      throw ApiException(response.statusCode, errorMessage(response.body));
    }
    return Book.fromJson(jsonDecode(response.body));
  }

  Future<Book> create(String token, String title, int year) async {
    final response = await client.post(
      Uri.parse('$apiUrl/books'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'title': title, 'year': year}),
    );
    if (response.statusCode != 201) {
      throw ApiException(response.statusCode, errorMessage(response.body));
    }
    return Book.fromJson(jsonDecode(response.body));
  }

  // Only title and year are editable; availability is not sent.
  Future<Book> update(String token, int id, String title, int year) async {
    final response = await client.patch(
      Uri.parse('$apiUrl/books/$id'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'title': title, 'year': year}),
    );
    if (response.statusCode != 200) {
      throw ApiException(response.statusCode, errorMessage(response.body));
    }
    return Book.fromJson(jsonDecode(response.body));
  }

  Future<void> delete(String token, int id) async {
    final response = await client.delete(
      Uri.parse('$apiUrl/books/$id'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode != 204) {
      throw ApiException(response.statusCode, errorMessage(response.body));
    }
  }
}
