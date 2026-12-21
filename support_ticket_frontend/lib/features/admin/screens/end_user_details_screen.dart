
import 'package:flutter/material.dart';

import '../../../services/api_service.dart';

class EndUserDetailsScreen extends StatefulWidget {
  final String userId;

  const EndUserDetailsScreen({
    super.key,
    required this.userId,
  });

  @override
  State<EndUserDetailsScreen> createState() =>
      _EndUserDetailsScreenState();
}

class _EndUserDetailsScreenState extends State<EndUserDetailsScreen> {
  final ApiService _apiService = ApiService();

  bool _isLoading = true;
  String? _error;

  Map<String, dynamic>? _user;
  Map<String, dynamic> _statistics = {};
  List<Map<String, dynamic>> _tickets = [];

  static const Color primary = Color(0xFF3949AB);
  static const Color background = Color(0xFFF5F6FA);

  @override
  void initState() {
    super.initState();
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await _apiService.getEndUserDetails(
        userId: widget.userId,
      );

      if (!mounted) return;

      setState(() {
        _user = Map<String, dynamic>.from(
          response['user'] ?? {},
        );

        _statistics = Map<String, dynamic>.from(
          response['statistics'] ?? {},
        );

        final rawTickets = response['tickets'] as List<dynamic>? ?? [];

        _tickets = rawTickets
            .map((ticket) => Map<String, dynamic>.from(ticket))
            .toList();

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

  String _formatDate(dynamic value) {
    if (value == null) return 'Not available';

    try {
      DateTime date;

      if (value is Map) {
        final seconds = value['_seconds'] ?? value['seconds'];

        if (seconds == null) return 'Not available';

        final nanoseconds = value['_nanoseconds'] ??
            value['nanoseconds'] ??
            0;

        final milliseconds = (seconds as num).toInt() * 1000 +
            ((nanoseconds as num).toInt() ~/ 1000000);

        date = DateTime.fromMillisecondsSinceEpoch(milliseconds);
      } else {
        date = DateTime.parse(value.toString());
      }

      date = date.toLocal();

      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    } catch (_) {
      return 'Not available';
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'open':
        return Colors.blue;
      case 'in progress':
        return Colors.orange;
      case 'pending info':
        return Colors.deepPurple;
      case 'resolved':
        return Colors.green;
      case 'closed':
        return Colors.grey;
      case 'reopened':
        return Colors.red;
      default:
        return Colors.blueGrey;
    }
  }

  Color _priorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'low':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'high':
        return Colors.deepOrange;
      case 'critical':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  void _openImage(String imageUrl) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _FullScreenImage(imageUrl: imageUrl),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'End User Details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _fetchDetails,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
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
                'Failed to load user details',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _fetchDetails,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final user = _user ?? {};

    return RefreshIndicator(
      onRefresh: _fetchDetails,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildProfileCard(user),
          const SizedBox(height: 22),
          _buildSectionTitle('Ticket Statistics'),
          const SizedBox(height: 12),
          _buildStatistics(),
          const SizedBox(height: 24),
          _buildSectionTitle('Ticket History'),
          const SizedBox(height: 12),
          if (_tickets.isEmpty)
            _buildEmptyTickets()
          else
            ..._tickets.map(_buildTicketCard),
        ],
      ),
    );
  }

  Widget _buildProfileCard(Map<String, dynamic> user) {
    final name = (user['name'] ?? 'Unknown User').toString();
    final email = (user['email'] ?? '').toString();
    final uid = (user['uid'] ?? widget.userId).toString();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 35,
            backgroundColor: const Color(0xFFE9EDFF),
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: const TextStyle(
                color: primary,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            email,
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'END USER',
              style: TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ),
          const Divider(height: 28),
          _profileInfoRow(
            Icons.email_outlined,
            'Email',
            email,
          ),
          const SizedBox(height: 12),
          _profileInfoRow(
            Icons.calendar_today_outlined,
            'Registered',
            _formatDate(user['createdAt']),
          ),
          const SizedBox(height: 12),
          _profileInfoRow(
            Icons.fingerprint,
            'User ID',
            uid,
          ),
        ],
      ),
    );
  }

  Widget _profileInfoRow(
    IconData icon,
    String label,
    String value,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: primary),
        const SizedBox(width: 10),
        SizedBox(
          width: 85,
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildStatistics() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.8,
      children: [
        _statCard(
          'Total Tickets',
          _statistics['totalTickets'] ?? 0,
          Colors.blue,
          Icons.confirmation_number_outlined,
        ),
        _statCard(
          'Active Tickets',
          _statistics['activeTickets'] ?? 0,
          Colors.orange,
          Icons.pending_actions,
        ),
        _statCard(
          'Resolved',
          _statistics['resolvedTickets'] ?? 0,
          Colors.green,
          Icons.check_circle_outline,
        ),
        _statCard(
          'Closed',
          _statistics['closedTickets'] ?? 0,
          Colors.grey,
          Icons.lock_outline,
        ),
      ],
    );
  }

  Widget _statCard(
    String title,
    dynamic count,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 25),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  count.toString(),
                  style: TextStyle(
                    color: color,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTicketCard(Map<String, dynamic> ticket) {
    final ticketId = (ticket['ticketId'] ?? ticket['id'] ?? 'N/A')
        .toString();

    final title = (ticket['title'] ?? 'Untitled Ticket').toString();
    final description = (ticket['description'] ?? '').toString();
    final category = (ticket['category'] ?? 'General').toString();
    final priority = (ticket['priority'] ?? 'Medium').toString();
    final status = (ticket['status'] ?? 'Unknown').toString();

    final assignedTo = ticket['assignedTo']?.toString();

    final images = ticket['images'] is List
        ? (ticket['images'] as List)
            .whereType<Map>()
            .map((image) => Map<String, dynamic>.from(image))
            .toList()
        : <Map<String, dynamic>>[];

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    ticketId,
                    style: const TextStyle(
                      color: primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                _statusBadge(status),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 7),
              Text(
                description,
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 13,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _smallBadge(category, primary),
                _smallBadge(priority, _priorityColor(priority)),
              ],
            ),
            const SizedBox(height: 14),
            _ticketInfoRow(
              Icons.calendar_today_outlined,
              'Created',
              _formatDate(ticket['createdAt']),
            ),
            const SizedBox(height: 8),
            _ticketInfoRow(
              Icons.person_outline,
              'Assigned Agent',
              assignedTo == null || assignedTo.isEmpty
                  ? 'Unassigned'
                  : assignedTo,
            ),
            if (images.isNotEmpty) ...[
              const SizedBox(height: 15),
              const Text(
                'Attachments',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 9),
              _buildTicketImages(images),
            ],
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(String status) {
    final color = _statusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _smallBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 11,
        ),
      ),
    );
  }

  Widget _ticketInfoRow(
    IconData icon,
    String label,
    String value,
  ) {
    return Row(
      children: [
        Icon(icon, size: 17, color: Colors.grey),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTicketImages(List<Map<String, dynamic>> images) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: images.map((image) {
        final imageUrl = (image['url'] ?? '').toString();

        if (imageUrl.isEmpty) {
          return const SizedBox.shrink();
        }

        return InkWell(
          onTap: () => _openImage(imageUrl),
          borderRadius: BorderRadius.circular(10),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              imageUrl,
              width: 100,
              height: 100,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;

                return Container(
                  width: 100,
                  height: 100,
                  color: Colors.grey.shade200,
                  child: const Center(
                    child: CircularProgressIndicator(),
                  ),
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: 100,
                  height: 100,
                  color: Colors.grey.shade200,
                  child: const Icon(
                    Icons.broken_image_outlined,
                    color: Colors.grey,
                  ),
                );
              },
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildEmptyTickets() {
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.confirmation_number_outlined,
            size: 45,
            color: Colors.grey,
          ),
          SizedBox(height: 10),
          Text(
            'No tickets found',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'This user has not raised any tickets yet.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _FullScreenImage extends StatelessWidget {
  final String imageUrl;

  const _FullScreenImage({
    required this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 4,
          child: Image.network(
            imageUrl,
            fit: BoxFit.contain,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;

              return const Center(
                child: CircularProgressIndicator(
                  color: Colors.white,
                ),
              );
            },
            errorBuilder: (context, error, stackTrace) {
              return const Center(
                child: Icon(
                  Icons.broken_image_outlined,
                  color: Colors.white,
                  size: 50,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
