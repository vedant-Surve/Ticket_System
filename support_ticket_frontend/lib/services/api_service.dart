
import 'dart:convert';
import 'dart:io';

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

    throw Exception(responseData['message'] ?? 'API request failed');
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
      body: jsonEncode({'name': name.trim()}),
    );

    final responseData = jsonDecode(response.body);

    if (response.statusCode == 201) {
      return responseData;
    }

    throw Exception(responseData['message'] ?? 'Profile registration failed');
  }

  // Create a new support ticket with optional images.
  Future<Map<String, dynamic>> createTicket({
    required String title,
    required String description,
    required String category,
    required String priority,
    List<File> images = const [],
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in');
    }

    final idToken = await user.getIdToken();

    if (idToken == null) {
      throw Exception('Unable to obtain Firebase ID token');
    }

    if (images.length > 5) {
      throw Exception('You can upload a maximum of 5 images');
    }

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/api/tickets'),
    );

    request.headers['Authorization'] = 'Bearer $idToken';

    request.fields['title'] = title.trim();
    request.fields['description'] = description.trim();
    request.fields['category'] = category;
    request.fields['priority'] = priority;

    for (final image in images) {
      request.files.add(
        await http.MultipartFile.fromPath(
          'images',
          image.path,
        ),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    final responseData = jsonDecode(response.body);

    if (response.statusCode == 201) {
      return responseData;
    }

    throw Exception(
      responseData['message'] ?? 'Failed to create ticket',
    );
  }

  // Get tickets created by the logged-in user.
  Future<Map<String, dynamic>> getMyTickets() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in');
    }

    final idToken = await user.getIdToken();

    if (idToken == null) {
      throw Exception('Unable to obtain Firebase ID token');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/api/tickets/my-tickets'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $idToken',
      },
    );

    final responseData = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return responseData;
    }

    throw Exception(responseData['message'] ?? 'Failed to retrieve tickets');
  }

  // Get tickets assigned to the logged-in support agent.
  Future<Map<String, dynamic>> getAssignedTickets() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in');
    }

    final idToken = await user.getIdToken();

    if (idToken == null) {
      throw Exception('Unable to obtain Firebase ID token');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/api/tickets/assigned'),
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
      responseData['message'] ?? 'Failed to retrieve assigned tickets',
    );
  }

  // Get comments for a specific ticket.
  Future<Map<String, dynamic>> getComments({
    required String ticketId,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in');
    }

    final idToken = await user.getIdToken();

    if (idToken == null) {
      throw Exception('Unable to obtain Firebase ID token');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/api/tickets/$ticketId/comments'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $idToken',
      },
    );

    final responseData = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return responseData;
    }

    throw Exception(responseData['message'] ?? 'Failed to retrieve comments');
  }

  // Add a public reply or internal note.
  Future<Map<String, dynamic>> addComment({
    required String ticketId,
    required String message,
    required String visibility,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in');
    }

    final idToken = await user.getIdToken();

    if (idToken == null) {
      throw Exception('Unable to obtain Firebase ID token');
    }

    if (visibility != 'public' && visibility != 'internal') {
      throw Exception('Invalid comment visibility');
    }

    final response = await http.post(
      Uri.parse('$baseUrl/api/tickets/$ticketId/comments'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $idToken',
      },
      body: jsonEncode({
        'message': message.trim(),
        'visibility': visibility,
      }),
    );

    final responseData = jsonDecode(response.body);

    if (response.statusCode == 201) {
      return responseData;
    }

    throw Exception(responseData['message'] ?? 'Failed to add comment');
  }

  // Update the status of an assigned ticket.
  Future<Map<String, dynamic>> updateTicketStatus({
    required String ticketId,
    required String status,
    String? reason,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in');
    }

    final idToken = await user.getIdToken();

    if (idToken == null) {
      throw Exception('Unable to obtain Firebase ID token');
    }

    final body = <String, dynamic>{'status': status};

    if (reason != null && reason.trim().isNotEmpty) {
      body['reason'] = reason.trim();
    }

    final response = await http.patch(
      Uri.parse('$baseUrl/api/tickets/$ticketId/status'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $idToken',
      },
      body: jsonEncode(body),
    );

    final responseData = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return responseData;
    }

    throw Exception(
      responseData['message'] ?? 'Failed to update ticket status',
    );
  }

  // ============================
  // ADMIN API METHODS
  // ============================

  // Get Admin Dashboard Analytics.
  Future<Map<String, dynamic>> getDashboardAnalytics() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in');
    }

    final idToken = await user.getIdToken();

    if (idToken == null) {
      throw Exception('Unable to obtain Firebase ID token');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/api/admin/dashboard'),
      headers: {
        'Authorization': 'Bearer $idToken',
        'Content-Type': 'application/json',
      },
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return data;
    }

    throw Exception(data['message'] ?? 'Failed to fetch analytics');
  }

  // Get all support agents.
  Future<Map<String, dynamic>> getSupportAgents() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in');
    }

    final idToken = await user.getIdToken();

    if (idToken == null) {
      throw Exception('Unable to obtain Firebase ID token');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/api/admin/agents'),
      headers: {
        'Authorization': 'Bearer $idToken',
        'Content-Type': 'application/json',
      },
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return data;
    }

    throw Exception(data['message'] ?? 'Failed to fetch agents');
  }

  // Create a support agent.
  Future<Map<String, dynamic>> createSupportAgent({
    required String name,
    required String email,
    required String password,
    required List<String> categories,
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
      Uri.parse('$baseUrl/api/admin/agents'),
      headers: {
        'Authorization': 'Bearer $idToken',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'categories': categories,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 201) {
      return data;
    }

    throw Exception(data['message'] ?? 'Failed to create agent');
  }

  // Deactivate a support agent.
  Future<Map<String, dynamic>> deactivateSupportAgent({
    required String agentId,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in');
    }

    final idToken = await user.getIdToken();

    if (idToken == null) {
      throw Exception('Unable to obtain Firebase ID token');
    }

    final response = await http.delete(
      Uri.parse('$baseUrl/api/admin/agents/${Uri.encodeComponent(agentId)}'),
      headers: {
        'Authorization': 'Bearer $idToken',
        'Content-Type': 'application/json',
      },
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return data;
    }

    throw Exception(data['message'] ?? 'Failed to deactivate agent');
  }

  // Get all registered End Users.
  Future<Map<String, dynamic>> getAllEndUsers() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in');
    }

    final idToken = await user.getIdToken();

    if (idToken == null) {
      throw Exception('Unable to obtain Firebase ID token');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/api/admin/users'),
      headers: {
        'Authorization': 'Bearer $idToken',
        'Content-Type': 'application/json',
      },
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return data;
    }

    throw Exception(data['message'] ?? 'Failed to fetch end users');
  }

  // Get individual End User details, ticket history and statistics.
  Future<Map<String, dynamic>> getEndUserDetails({
    required String userId,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in');
    }

    final idToken = await user.getIdToken();

    if (idToken == null) {
      throw Exception('Unable to obtain Firebase ID token');
    }

    final response = await http.get(
      Uri.parse(
        '$baseUrl/api/admin/users/${Uri.encodeComponent(userId)}',
      ),
      headers: {
        'Authorization': 'Bearer $idToken',
        'Content-Type': 'application/json',
      },
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return data;
    }

    throw Exception(
      data['message'] ?? 'Failed to fetch end user details',
    );
  }

  // Reactivate a support agent.
  Future<Map<String, dynamic>> activateSupportAgent({
    required String agentId,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in');
    }

    final idToken = await user.getIdToken();

    if (idToken == null) {
      throw Exception('Unable to obtain Firebase ID token');
    }

    final response = await http.patch(
      Uri.parse(
        '$baseUrl/api/admin/agents/${Uri.encodeComponent(agentId)}/activate',
      ),
      headers: {
        'Authorization': 'Bearer $idToken',
        'Content-Type': 'application/json',
      },
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return data;
    }

    throw Exception(data['message'] ?? 'Failed to reactivate agent');
  }
}
