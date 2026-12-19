
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';

class ApiService {
  // Physical Android phone connects using your laptop's local IP.
  static const String baseUrl = 'http://192.168.0.102:5000';

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get currently authenticated user from backend.
  Future<Map<String, dynamic>> getCurrentUser() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in');
    }

    final idToken = await user.getIdToken();

    if (idToken == null) {
      throw Exception('Unable to obtain Firebase ID token');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/api/auth/me'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $idToken',
      },
    );

    final responseData = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return responseData;
    }

    throw Exception(
      responseData['message'] ?? 'API request failed',
    );
  }

  // Create user profile in Firestore through Node.js backend.
  Future<Map<String, dynamic>> registerProfile({
    required String name,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in');
    }

    final idToken = await user.getIdToken();

    if (idToken == null) {
      throw Exception('Unable to obtain Firebase ID token');
    }

    final response = await http.post(
      Uri.parse('$baseUrl/api/auth/register-profile'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $idToken',
      },
      body: jsonEncode({
        'name': name.trim(),
      }),
    );

    final responseData = jsonDecode(response.body);

    if (response.statusCode == 201) {
      return responseData;
    }

    throw Exception(
      responseData['message'] ?? 'Profile registration failed',
    );
  }
}
