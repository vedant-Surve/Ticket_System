
import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../services/api_service.dart';
import '../../../services/auth_service.dart';
import '../../auth/screens/login_screen.dart';
import 'support_agent_management_screen.dart';
import 'end_user_management_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final ApiService _apiService = ApiService();
  final AuthService _authService = AuthService();

  bool _isLoggingOut = false;

  Map<String, dynamic>? _analytics;
  bool _isLoading = true;
  String? _error;

  static const Color primary = Color(0xFF3949AB);
  static const Color background = Color(0xFFF5F6FA);

  @override
  void initState() {
    super.initState();
    _fetchAnalytics();
  }

  Future<void> _fetchAnalytics() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await _apiService.getDashboardAnalytics();

      if (!mounted) return;

      setState(() {
        _analytics = response['analytics'];
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  // LOGOUT FUNCTION
  Future<void> _logout() async {
    if (_isLoggingOut) return;

    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout'),
        content: const Text(
          'Are you sure you want to logout?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout != true || !mounted) return;

    setState(() {
      _isLoggingOut = true;
    });

    try {
      await _authService.logout();

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (context) => const LoginScreen(),
        ),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoggingOut = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Logout failed: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Admin Dashboard',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 21,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _isLoggingOut ? null : _logout,
            icon: _isLoggingOut
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                color: Colors.red,
                size: 45,
              ),
              const SizedBox(height: 12),
              const Text(
                'Failed to load dashboard',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _fetchAnalytics,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final totalTickets =
        (_analytics?['totalTickets'] as num?)?.toInt() ?? 0;

    final statusCounts = Map<String, dynamic>.from(
      _analytics?['statusCounts'] ?? {},
    );

    final priorityCounts = Map<String, dynamic>.from(
      _analytics?['priorityCounts'] ?? {},
    );

    final categoryCounts = Map<String, dynamic>.from(
      _analytics?['categoryCounts'] ?? {},
    );

    final agentWorkload = List<dynamic>.from(
      _analytics?['agentWorkload'] ?? [],
    );

    final resolved =
        (statusCounts['Resolved'] as num?)?.toInt() ?? 0;

    final inProgress =
        (statusCounts['In Progress'] as num?)?.toInt() ?? 0;

    final critical =
        (priorityCounts['Critical'] as num?)?.toInt() ?? 0;

    return RefreshIndicator(
      onRefresh: _fetchAnalytics,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionTitle('Overview'),
          const SizedBox(height: 14),

          // Summary cards
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.65,
            children: [
              _summaryCard(
                title: 'Total Tickets',
                value: totalTickets,
                icon: Icons.confirmation_number_outlined,
                color: primary,
              ),
              _summaryCard(
                title: 'Resolved',
                value: resolved,
                icon: Icons.check_circle_outline,
                color: Colors.green,
              ),
              _summaryCard(
                title: 'In Progress',
                value: inProgress,
                icon: Icons.pending_actions,
                color: Colors.orange,
              ),
              _summaryCard(
                title: 'Critical',
                value: critical,
                icon: Icons.warning_amber_rounded,
                color: Colors.red,
              ),
            ],
          ),

          const SizedBox(height: 28),

          // Ticket status chart
          _sectionTitle('Ticket Status'),
          const SizedBox(height: 12),
          _buildStatusChart(statusCounts),

          const SizedBox(height: 28),

          // Priority chart
          _sectionTitle('Ticket Priority'),
          const SizedBox(height: 12),
          _buildPriorityChart(priorityCounts),

          const SizedBox(height: 28),

          // Category section
          _sectionTitle('Ticket Categories'),
          const SizedBox(height: 12),
          _buildCategorySection(categoryCounts),

          const SizedBox(height: 28),

          // Agent workload
          _sectionTitle('Support Agent Workload'),
          const SizedBox(height: 12),

          if (agentWorkload.isEmpty)
            _emptyCard('No support agents found')
          else
            ...agentWorkload.map(
              (agent) => _buildAgentCard(
                Map<String, dynamic>.from(agent),
              ),
            ),

          const SizedBox(height: 28),

          // Management shortcuts
          _sectionTitle('Management'),
          const SizedBox(height: 12),

          _managementCard(
            title: 'Support Agent Management',
            subtitle: 'Create and manage support agents',
            icon: Icons.support_agent,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      const SupportAgentManagementScreen(),
                ),
              );
            },
          ),

          // Actual End User Management screen
          _managementCard(
            title: 'End User Management',
            subtitle: 'View and search registered end users',
            icon: Icons.people_outline,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      const EndUserManagementScreen(),
                ),
              );
            },
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // Summary card
  Widget _summaryCard({
    required String title,
    required int value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 24),
          Text(
            '$value',
            style: TextStyle(
              color: color,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // Section heading
  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.bold,
        color: Color(0xFF202124),
      ),
    );
  }

  // Donut chart
  Widget _buildStatusChart(
    Map<String, dynamic> statusCounts,
  ) {
    final colors = <String, Color>{
      'Open': Colors.blue,
      'In Progress': Colors.orange,
      'Pending Info': Colors.deepPurple,
      'Resolved': Colors.green,
      'Closed': Colors.grey,
      'Reopened': Colors.red,
    };

    final entries = statusCounts.entries.toList();

    final total = entries.fold<int>(
      0,
      (sum, entry) =>
          sum + ((entry.value as num?)?.toInt() ?? 0),
    );

    return _chartCard(
      child: Column(
        children: [
          SizedBox(
            height: 190,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(180, 180),
                  painter: _DonutChartPainter(
                    values: entries
                        .map(
                          (entry) =>
                              (entry.value as num?)?.toDouble() ?? 0,
                        )
                        .toList(),
                    colors: entries
                        .map(
                          (entry) =>
                              colors[entry.key] ?? Colors.indigo,
                        )
                        .toList(),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$total',
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'Tickets',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: entries.map((entry) {
              final count =
                  (entry.value as num?)?.toInt() ?? 0;
              final color =
                  colors[entry.key] ?? Colors.indigo;

              return _chartLegend(
                entry.key,
                count,
                color,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // Priority bar chart
  Widget _buildPriorityChart(
    Map<String, dynamic> priorityCounts,
  ) {
    final colors = <String, Color>{
      'Low': Colors.green,
      'Medium': Colors.orange,
      'High': Colors.deepOrange,
      'Critical': Colors.red,
    };

    final entries = priorityCounts.entries.toList();

    final maxValue = entries.fold<int>(
      0,
      (max, entry) {
        final value =
            (entry.value as num?)?.toInt() ?? 0;
        return math.max(max, value);
      },
    );

    return _chartCard(
      child: Column(
        children: entries.map((entry) {
          final value =
              (entry.value as num?)?.toInt() ?? 0;
          final color = colors[entry.key] ?? primary;

          final percentage =
              maxValue == 0 ? 0.0 : value / maxValue;

          return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      entry.key,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '$value',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: percentage,
                    minHeight: 11,
                    backgroundColor:
                        const Color(0xFFEEEEF3),
                    valueColor:
                        AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // Category distribution
  Widget _buildCategorySection(
    Map<String, dynamic> categoryCounts,
  ) {
    return _chartCard(
      child: Column(
        children: categoryCounts.entries.map((entry) {
          final value =
              (entry.value as num?)?.toInt() ?? 0;

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 9,
                  height: 32,
                  decoration: BoxDecoration(
                    color: primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    entry.key,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Text(
                  '$value',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: primary,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // Agent workload card
  Widget _buildAgentCard(
    Map<String, dynamic> agent,
  ) {
    final name = agent['name'] ?? 'Unknown';
    final email = agent['email'] ?? '';
    final activeTickets =
        agent['activeTicketCount'] ?? 0;
    final isActive = agent['isActive'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFFE9EDFF),
            child: const Icon(
              Icons.support_agent,
              color: primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.toString(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email.toString(),
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  'Active tickets: $activeTickets',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _statusBadge(isActive),
        ],
      ),
    );
  }

  Widget _statusBadge(bool isActive) {
    final color =
        isActive ? Colors.green : Colors.red;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isActive ? 'Active' : 'Inactive',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // Reusable white chart container
  Widget _chartCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }

  Widget _chartLegend(
    String title,
    int count,
    Color color,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '$title ($count)',
          style: const TextStyle(fontSize: 11),
        ),
      ],
    );
  }

  Widget _managementCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 6,
        ),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFE9EDFF),
          child: Icon(icon, color: primary),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 12),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: Colors.grey,
        ),
      ),
    );
  }

  Widget _emptyCard(String message) {
    return _chartCard(
      child: Center(
        child: Text(
          message,
          style: const TextStyle(color: Colors.grey),
        ),
      ),
    );
  }
}

// Custom donut chart painter.
class _DonutChartPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;

  _DonutChartPainter({
    required this.values,
    required this.colors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(
      0,
      (sum, value) => sum + value,
    );

    if (total <= 0) {
      final paint = Paint()
        ..color = const Color(0xFFE6E7ED)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 20;

      canvas.drawCircle(
        size.center(Offset.zero),
        size.width / 2 - 15,
        paint,
      );
      return;
    }

    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.width / 2 - 15,
    );

    double startAngle = -math.pi / 2;

    for (int i = 0; i < values.length; i++) {
      if (values[i] <= 0) continue;

      final sweepAngle =
          (values[i] / total) * 2 * math.pi;

      final paint = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = 20
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(
        rect,
        startAngle,
        sweepAngle,
        false,
        paint,
      );

      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(
    covariant _DonutChartPainter oldDelegate,
  ) {
    return oldDelegate.values != values ||
        oldDelegate.colors != colors;
  }
}
