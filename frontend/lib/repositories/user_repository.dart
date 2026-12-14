import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/user.dart';
import 'api.dart';

class UserRepository {
  UserRepository({http.Client? client}) : client = client ?? http.Client();

  final http.Client client;

  // Returns the access token, or null if the API refuses the credentials.
  Future<String?> login(String email, String password) async {
    final response = await client.post(
      Uri.parse('$apiUrl/users/login'),
      body: {'username': email, 'password': password},
    );
    if (response.statusCode != 200) {
      return null;
    }
    final body = jsonDecode(response.body);
    return body['access_token'];
  }

  Future<User> signUp(String name, String email, String password) async {
    final response = await client.post(
      Uri.parse('$apiUrl/users'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'name': name, 'email': email, 'password': password}),
    );
    if (response.statusCode != 201) {
      throw ApiException(response.statusCode, errorMessage(response.body));
    }
    return User.fromJson(jsonDecode(response.body));
  }

  Future<User> me(String token) async {
    final response = await client.get(
      Uri.parse('$apiUrl/users/me'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode != 200) {
      throw ApiException(response.statusCode, errorMessage(response.body));
    }
    return User.fromJson(jsonDecode(response.body));
  }
}
