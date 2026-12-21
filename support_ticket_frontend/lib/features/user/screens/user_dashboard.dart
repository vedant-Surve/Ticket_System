
import 'package:flutter/material.dart';

import '../../../services/api_service.dart';
import '../../../services/auth_service.dart';
import 'create_ticket_screen.dart';
import 'ticket_details_screen.dart';
import '../../auth/screens/login_screen.dart';

class UserDashboard extends StatefulWidget {
  final String name;

  const UserDashboard({
    super.key,
    required this.name,
  });

  @override
  State<UserDashboard> createState() => _UserDashboardState();
}

class _UserDashboardState extends State<UserDashboard> {
  final ApiService _apiService = ApiService();
  final AuthService _authService = AuthService();

  List<dynamic> tickets = [];

  bool isLoading = true;
  bool isLoggingOut = false;

  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchTickets();
  }

  // Fetch latest tickets from backend.
  Future<void> fetchTickets() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await _apiService.getMyTickets();

      if (!mounted) return;

      setState(() {
        tickets = response['tickets'] ?? [];
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  // Logout user.
  Future<void> logout() async {
    if (isLoggingOut) return;

    setState(() {
      isLoggingOut = true;
    });

    try {
      await _authService.logout();

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (context) => LoginScreen(),
        ),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoggingOut = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Logout failed: $e'),
        ),
      );
    }
  }

  // Count tickets based on status.
  int getTicketCount(String status) {
    return tickets.where((ticket) {
      return ticket['status'] == status;
    }).length;
  }

  // Get assignment status returned by backend.
  String getAssignmentStatus(Map<String, dynamic> ticket) {
    return ticket['assignmentStatus'] ?? 'Unassigned';
  }

  // Get assignment status color.
  Color getAssignmentColor(String status) {
    switch (status) {
      case 'Assigned':
        return Colors.green;

      case 'Agent Inactive':
      case 'Agent Unavailable':
        return Colors.red;

      default:
        return Colors.orange;
    }
  }

  // Open ticket details and refresh dashboard on return.
  Future<void> openTicket(
    Map<String, dynamic> ticket,
  ) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TicketDetailsScreen(
          ticket: Map<String, dynamic>.from(ticket),
        ),
      ),
    );

    if (!mounted) return;

    await fetchTickets();
  }

  @override
  Widget build(BuildContext context) {
    final openCount = getTicketCount('Open');
    final progressCount = getTicketCount('In Progress');
    final resolvedCount = getTicketCount('Resolved');
    final closedCount = getTicketCount('Closed');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Support Desk'),
        actions: [
          IconButton(
            onPressed: isLoading ? null : fetchTickets,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh tickets',
          ),
          IconButton(
            onPressed: isLoggingOut ? null : logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),

      body: RefreshIndicator(
        onRefresh: fetchTickets,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello, ${widget.name} 👋',
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'How can we help you today?',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),

              const SizedBox(height: 25),

              // Create ticket button.
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const CreateTicketScreen(),
                      ),
                    );

                    if (!mounted) return;

                    if (result == true) {
                      await fetchTickets();
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Raise a New Ticket'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 30),

              const Text(
                'My Tickets',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 15),

              if (isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (errorMessage != null)
                Center(
                  child: Column(
                    children: [
                      Text(
                        errorMessage!,
                        style: const TextStyle(
                          color: Colors.red,
                        ),
                      ),
                      TextButton(
                        onPressed: fetchTickets,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              else ...[
                // Summary cards.
                Row(
                  children: [
                    _buildSummaryCard(
                      'Open',
                      openCount,
                      Colors.blue,
                      Icons.folder_open,
                    ),
                    const SizedBox(width: 12),
                    _buildSummaryCard(
                      'In Progress',
                      progressCount,
                      Colors.orange,
                      Icons.pending_actions,
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                Row(
                  children: [
                    _buildSummaryCard(
                      'Resolved',
                      resolvedCount,
                      Colors.green,
                      Icons.check_circle_outline,
                    ),
                    const SizedBox(width: 12),
                    _buildSummaryCard(
                      'Closed',
                      closedCount,
                      Colors.grey,
                      Icons.lock_outline,
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                const Text(
                  'Recent Tickets',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 15),

                if (tickets.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(25),
                      child: Column(
                        children: [
                          Icon(
                            Icons.confirmation_number_outlined,
                            size: 50,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'No tickets yet',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            'Your support tickets will appear here.',
                            style: TextStyle(
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...tickets.map((ticket) {
                    final ticketMap =
                        Map<String, dynamic>.from(ticket);

                    final assignmentStatus =
                        getAssignmentStatus(ticketMap);

                    final assignmentColor =
                        getAssignmentColor(assignmentStatus);

                    final isAssigned =
                        assignmentStatus == 'Assigned';

                    return Card(
                      margin: const EdgeInsets.only(
                        bottom: 12,
                      ),
                      child: ListTile(
                        onTap: () async {
                          await openTicket(ticketMap);
                        },

                        leading: const Icon(
                          Icons.confirmation_number_outlined,
                          color: Colors.indigo,
                        ),

                        title: Text(
                          ticket['title'] ?? 'Untitled Ticket',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        subtitle: Text(
                          '${ticket['ticketId']} • ${ticket['category']}',
                        ),

                        trailing: Column(
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          crossAxisAlignment:
                              CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              ticket['status'] ?? 'Open',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            Text(
                              ticket['priority'] ?? 'Medium',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),

                            const SizedBox(height: 4),

                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isAssigned
                                      ? Icons.person_outline
                                      : Icons.person_off_outlined,
                                  size: 13,
                                  color: assignmentColor,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  assignmentStatus,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: assignmentColor,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // Dashboard summary card.
  Widget _buildSummaryCard(
    String title,
    int count,
    Color color,
    IconData icon,
  ) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                color: color,
                size: 28,
              ),
              const SizedBox(height: 12),
              Text(
                count.toString(),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
