
  import 'package:flutter/material.dart';
  import 'package:firebase_auth/firebase_auth.dart';

  import '../../../services/api_service.dart';
  import '../../auth/screens/login_screen.dart';
  import 'agent_ticket_details_screen.dart';

  class AgentDashboard extends StatefulWidget {
    const AgentDashboard({super.key});

    @override
    State<AgentDashboard> createState() => _AgentDashboardState();
  }

  class _AgentDashboardState extends State<AgentDashboard> {
    final ApiService _apiService = ApiService();

    List<dynamic> _tickets = [];
    bool _isLoading = true;
    String? _errorMessage;

    @override
    void initState() {
      super.initState();
      fetchAssignedTickets();
    }

    Future<void> fetchAssignedTickets() async {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      try {
        final response = await _apiService.getAssignedTickets();

        if (!mounted) return;

        setState(() {
          _tickets = response['tickets'] ?? [];
          _isLoading = false;
        });
      } catch (error) {
        if (!mounted) return;

        setState(() {
          _errorMessage = error.toString();
          _isLoading = false;
        });
      }
    }

    Future<void> logout() async {
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const LoginScreen(),
        ),
        (route) => false,
      );
    }

    Color getPriorityColor(String priority) {
      switch (priority.toLowerCase()) {
        case 'critical':
          return Colors.red;
        case 'high':
          return Colors.orange;
        case 'medium':
          return Colors.blue;
        case 'low':
          return Colors.green;
        default:
          return Colors.grey;
      }
    }

    Color getStatusColor(String status) {
      switch (status.toLowerCase()) {
        case 'open':
          return Colors.blue;
        case 'in progress':
          return Colors.orange;
        case 'pending info':
          return Colors.purple;
        case 'resolved':
          return Colors.green;
        case 'closed':
          return Colors.grey;
        case 'reopened':
          return Colors.red;
        default:
          return Colors.grey;
      }
    }

    Widget buildTicketCard(Map<String, dynamic> ticket) {
      final priority = ticket['priority'] ?? 'Low';
      final status = ticket['status'] ?? 'Open';

      return InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AgentTicketDetailsScreen(
                ticket: ticket,
              ),
            ),
          ).then((_) {
            // Refresh tickets when returning from details screen.
            fetchAssignedTickets();
          });
        },
        child: Card(
          margin: const EdgeInsets.only(bottom: 14),
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        ticket['ticketId'] ?? 'Unknown Ticket',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    Text(
                      priority.toString().toUpperCase(),
                      style: TextStyle(
                        color: getPriorityColor(priority.toString()),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  ticket['title'] ?? 'No title',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  ticket['description'] ?? '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        ticket['category'] ?? 'General',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: getStatusColor(status.toString())
                            .withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        status.toString(),
                        style: TextStyle(
                          color: getStatusColor(status.toString()),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'View Details →',
                    style: TextStyle(
                      color: Colors.indigo.shade600,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    @override
    Widget build(BuildContext context) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Agent Dashboard'),
          actions: [
            IconButton(
              onPressed: fetchAssignedTickets,
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh tickets',
            ),
            IconButton(
              onPressed: logout,
              icon: const Icon(Icons.logout),
              tooltip: 'Logout',
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: fetchAssignedTickets,
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(),
                )
              : _errorMessage != null
                  ? ListView(
                      children: [
                        const SizedBox(height: 150),
                        Center(
                          child: Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: ElevatedButton(
                            onPressed: fetchAssignedTickets,
                            child: const Text('Retry'),
                          ),
                        ),
                      ],
                    )
                  : _tickets.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 150),
                            Center(
                              child: Text(
                                'No tickets assigned to you yet.',
                                style: TextStyle(fontSize: 16),
                              ),
                            ),
                          ],
                        )
                      : ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            Text(
                              'Assigned Tickets (${_tickets.length})',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ..._tickets.map(
                              (ticket) => buildTicketCard(
                                Map<String, dynamic>.from(ticket),
                              ),
                            ),
                          ],
                        ),
        ),
      );
    }
  }
