
import 'package:flutter/material.dart';
import '../../../services/api_service.dart';

class AgentTicketDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> ticket;

  const AgentTicketDetailsScreen({
    super.key,
    required this.ticket,
  });

  @override
  State<AgentTicketDetailsScreen> createState() =>
      _AgentTicketDetailsScreenState();
}

class _AgentTicketDetailsScreenState
    extends State<AgentTicketDetailsScreen> {
  final ApiService _apiService = ApiService();

  final TextEditingController _messageController =
      TextEditingController();

  late Map<String, dynamic> _ticket;

  List<dynamic> _comments = [];

  bool _isLoading = true;
  bool _isSending = false;
  bool _isUpdatingStatus = false;

  String? _errorMessage;
  String _selectedVisibility = 'public';
  String? _selectedStatus;

  final Map<String, List<String>> _allowedTransitions = {
    'Open': ['In Progress'],
    'In Progress': ['Pending Info', 'Resolved'],
    'Pending Info': ['In Progress', 'Resolved'],
    'Reopened': ['In Progress'],
    'Resolved': [],
    'Closed': [],
  };

  @override
  void initState() {
    super.initState();

    _ticket = Map<String, dynamic>.from(widget.ticket);

    fetchComments();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  List<String> get availableStatuses {
    return _allowedTransitions[_ticket['status']] ?? [];
  }

  // ============================
  // TICKET IMAGE ATTACHMENTS
  // ============================

  Widget buildTicketImages() {
    final rawImages = _ticket['images'];

    if (rawImages == null || rawImages is! List || rawImages.isEmpty) {
      return const SizedBox.shrink();
    }

    final images = rawImages.where((image) {
      return image is Map &&
          image['url'] != null &&
          image['url'].toString().trim().isNotEmpty;
    }).toList();

    if (images.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),

        const Text(
          'Attached Images',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 12),

        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: images.length,
          gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
          ),
          itemBuilder: (context, index) {
            final imageUrl = images[index]['url'].toString();

            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      backgroundColor: Colors.black,
                      appBar: AppBar(
                        backgroundColor: Colors.black,
                        foregroundColor: Colors.white,
                        title: const Text('Ticket Attachment'),
                      ),
                      body: Center(
                        child: InteractiveViewer(
                          minScale: 0.5,
                          maxScale: 5,
                          child: Image.network(
                            imageUrl,
                            fit: BoxFit.contain,
                            errorBuilder: (
                              context,
                              error,
                              stackTrace,
                            ) {
                              return const Text(
                                'Unable to load image',
                                style: TextStyle(
                                  color: Colors.white,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  loadingBuilder: (
                    context,
                    child,
                    loadingProgress,
                  ) {
                    if (loadingProgress == null) {
                      return child;
                    }

                    return Container(
                      color: Colors.grey.shade100,
                      child: const Center(
                        child: CircularProgressIndicator(),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: Colors.grey.shade200,
                      child: const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.broken_image,
                              size: 40,
                              color: Colors.red,
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Image unavailable',
                              style: TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  // ============================
  // FETCH COMMENTS
  // ============================

  Future<void> fetchComments() async {
    try {
      final response = await _apiService.getComments(
        ticketId: _ticket['ticketId'],
      );

      if (!mounted) return;

      setState(() {
        _comments = response['comments'] ?? [];
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = error.toString();
        _isLoading = false;
      });
    }
  }

  // ============================
  // UPDATE TICKET STATUS
  // ============================

  Future<void> updateStatus() async {
    if (_selectedStatus == null) return;

    final newStatus = _selectedStatus!;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Confirm Status Change'),
          content: Text(
            'Are you sure you want to change the ticket status '
            'to "$newStatus"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isUpdatingStatus = true;
    });

    try {
      final response = await _apiService.updateTicketStatus(
        ticketId: _ticket['ticketId'],
        status: newStatus,
      );

      if (!mounted) return;

      setState(() {
        _ticket['status'] =
            response['ticket']?['newStatus'] ?? newStatus;
        _selectedStatus = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ticket status updated successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _selectedStatus = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update status: $error'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingStatus = false;
        });
      }
    }
  }

  // ============================
  // SEND COMMENT
  // ============================

  Future<void> sendComment() async {
    final message = _messageController.text.trim();

    if (message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a message'),
        ),
      );
      return;
    }

    setState(() {
      _isSending = true;
    });

    try {
      await _apiService.addComment(
        ticketId: _ticket['ticketId'],
        message: message,
        visibility: _selectedVisibility,
      );

      if (!mounted) return;

      _messageController.clear();

      await fetchComments();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Message sent successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send message: $error'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  // ============================
  // FORMAT DATE
  // ============================

  String formatDate(dynamic date) {
    if (date == null) return 'Unknown date';

    DateTime? parsedDate;

    if (date is String) {
      parsedDate = DateTime.tryParse(date);
    } else if (date is Map && date['_seconds'] != null) {
      parsedDate = DateTime.fromMillisecondsSinceEpoch(
        (date['_seconds'] as num).toInt() * 1000,
      );
    }

    if (parsedDate == null) return 'Unknown date';

    return '${parsedDate.day}/${parsedDate.month}/${parsedDate.year} '
        '${parsedDate.hour.toString().padLeft(2, '0')}:'
        '${parsedDate.minute.toString().padLeft(2, '0')}';
  }

  // ============================
  // BUILD SCREEN
  // ============================

  @override
  Widget build(BuildContext context) {
    final ticket = _ticket;

    return Scaffold(
      appBar: AppBar(
        title: Text(ticket['ticketId'] ?? 'Ticket Details'),
        actions: [
          IconButton(
            onPressed: fetchComments,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ============================
          // TICKET INFORMATION
          // ============================

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ticket['title'] ?? 'No title',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 16),

                  Text(
                    'Description: ${ticket['description'] ?? ''}',
                  ),

                  // Display uploaded images.
                  buildTicketImages(),

                  const SizedBox(height: 12),

                  Text('Category: ${ticket['category'] ?? ''}'),

                  const SizedBox(height: 12),

                  Text('Priority: ${ticket['priority'] ?? ''}'),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      const Text(
                        'Current Status: ',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Chip(
                        label: Text(ticket['status'] ?? 'Unknown'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // ============================
          // STATUS MANAGEMENT
          // ============================

          const Text(
            'Manage Ticket Status',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          if (availableStatuses.isEmpty)
            const Text('No further status changes available.')
          else ...[
            DropdownButtonFormField<String>(
              key: ValueKey(ticket['status']),
              initialValue: _selectedStatus,
              decoration: const InputDecoration(
                labelText: 'Select New Status',
                border: OutlineInputBorder(),
              ),
              items: availableStatuses.map((status) {
                return DropdownMenuItem(
                  value: status,
                  child: Text(status),
                );
              }).toList(),
              onChanged: _isUpdatingStatus
                  ? null
                  : (value) {
                      setState(() {
                        _selectedStatus = value;
                      });
                    },
            ),

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _selectedStatus == null ||
                        _isUpdatingStatus
                    ? null
                    : updateStatus,
                icon: _isUpdatingStatus
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.update),
                label: Text(
                  _isUpdatingStatus
                      ? 'Updating...'
                      : 'Update Status',
                ),
              ),
            ),
          ],

          const SizedBox(height: 24),

          const Divider(),

          const SizedBox(height: 12),

          // ============================
          // CONVERSATION
          // ============================

          const Text(
            'Conversation & Internal Notes',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_errorMessage != null)
            Center(
              child: Column(
                children: [
                  Text(_errorMessage!),
                  TextButton(
                    onPressed: fetchComments,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          else if (_comments.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text('No comments available yet.'),
              ),
            )
          else
            ..._comments.map((comment) {
              final isInternal =
                  comment['visibility'] == 'internal';

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                color: isInternal
                    ? Colors.orange.withValues(alpha: 0.08)
                    : null,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              comment['userName'] ?? 'Unknown User',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Chip(
                            label: Text(
                              isInternal
                                  ? 'Internal Note'
                                  : 'Public Reply',
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      Text(comment['message'] ?? ''),

                      const SizedBox(height: 8),

                      Text(
                        formatDate(comment['createdAt']),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),

          const SizedBox(height: 24),

          const Divider(),

          const SizedBox(height: 12),

          // ============================
          // MESSAGE COMPOSER
          // ============================

          const Text(
            'Write a Message',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            initialValue: _selectedVisibility,
            decoration: const InputDecoration(
              labelText: 'Message Type',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: 'public',
                child: Text('Public Reply'),
              ),
              DropdownMenuItem(
                value: 'internal',
                child: Text('Internal Note'),
              ),
            ],
            onChanged: _isSending
                ? null
                : (value) {
                    if (value != null) {
                      setState(() {
                        _selectedVisibility = value;
                      });
                    }
                  },
          ),

          const SizedBox(height: 12),

          TextField(
            controller: _messageController,
            maxLength: 1000,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Write your message here...',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),

          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isSending ? null : sendComment,
              icon: _isSending
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.send),
              label: Text(
                _isSending ? 'Sending...' : 'Send Message',
              ),
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
