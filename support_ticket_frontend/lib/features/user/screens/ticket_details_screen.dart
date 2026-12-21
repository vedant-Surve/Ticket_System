
import 'package:flutter/material.dart';
import '../../../services/api_service.dart';

class TicketDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> ticket;

  const TicketDetailsScreen({
    super.key,
    required this.ticket,
  });

  @override
  State<TicketDetailsScreen> createState() =>
      _TicketDetailsScreenState();
}

class _TicketDetailsScreenState extends State<TicketDetailsScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _commentController =
      TextEditingController();

  late Map<String, dynamic> _ticket;

  List<dynamic> comments = [];

  bool isLoadingComments = true;
  bool isSendingComment = false;
  bool isUpdatingStatus = false;

  String? commentError;

  @override
  void initState() {
    super.initState();

    _ticket = Map<String, dynamic>.from(widget.ticket);

    fetchComments();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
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
        comments = response['comments'] ?? [];
        isLoadingComments = false;
        commentError = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        isLoadingComments = false;
        commentError = error.toString();
      });
    }
  }

  // ============================
  // TICKET IMAGE ATTACHMENTS
  // ============================

  Widget _buildTicketImages() {
    final rawImages = _ticket['images'];

    if (rawImages == null || rawImages is! List) {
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
        const SizedBox(height: 25),

        _buildSectionTitle('Ticket Attachments'),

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
                _openFullScreenImage(imageUrl);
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
                              color: Colors.red,
                              size: 36,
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

        const SizedBox(height: 8),

        const Text(
          'Tap an image to view it in full screen.',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  // ============================
  // FULL SCREEN IMAGE
  // ============================

  void _openFullScreenImage(String imageUrl) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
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
                errorBuilder: (context, error, stackTrace) {
                  return const Text(
                    'Unable to load image',
                    style: TextStyle(color: Colors.white),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============================
  // SEND COMMENT
  // ============================

  Future<void> sendComment() async {
    final message = _commentController.text.trim();

    if (message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a comment'),
        ),
      );
      return;
    }

    setState(() {
      isSendingComment = true;
    });

    try {
      await _apiService.addComment(
        ticketId: _ticket['ticketId'],
        message: message,
        visibility: 'public',
      );

      if (!mounted) return;

      _commentController.clear();

      await fetchComments();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Comment added successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSendingComment = false;
        });
      }
    }
  }

  // ============================
  // UPDATE TICKET STATUS
  // ============================

  Future<void> updateTicketStatus({
    required String status,
    String? reason,
  }) async {
    setState(() {
      isUpdatingStatus = true;
    });

    try {
      await _apiService.updateTicketStatus(
        ticketId: _ticket['ticketId'],
        status: status,
        reason: reason,
      );

      if (!mounted) return;

      setState(() {
        _ticket['status'] = status;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'Closed'
                ? 'Ticket closed successfully'
                : 'Ticket reopened successfully',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update ticket: $error'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isUpdatingStatus = false;
        });
      }
    }
  }

  // ============================
  // CONFIRM RESOLUTION
  // ============================

  Future<void> confirmResolution() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Resolution'),
        content: const Text(
          'Are you sure your issue has been resolved? '
          'Confirming will close this ticket.',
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
      ),
    );

    if (confirmed == true && mounted) {
      await updateTicketStatus(status: 'Closed');
    }
  }

  // ============================
  // REOPEN TICKET
  // ============================

  Future<void> reopenTicket() async {
    String reason = '';

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Reopen Ticket'),
          content: TextField(
            maxLength: 500,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Explain why the issue is not resolved...',
              border: OutlineInputBorder(),
            ),
            onChanged: (value) {
              reason = value;
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final trimmedReason = reason.trim();

                if (trimmedReason.length < 5) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Please enter at least 5 characters',
                      ),
                    ),
                  );
                  return;
                }

                Navigator.pop(dialogContext, trimmedReason);
              },
              child: const Text('Reopen'),
            ),
          ],
        );
      },
    );

    if (result != null && mounted) {
      await updateTicketStatus(
        status: 'Reopened',
        reason: result,
      );
    }
  }

  // ============================
  // BUILD SCREEN
  // ============================

  @override
  Widget build(BuildContext context) {
    final ticket = _ticket;
    final status = ticket['status'] ?? 'Open';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ticket Details'),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ticket['ticketId'] ?? 'Unknown Ticket',
              style: const TextStyle(
                fontSize: 15,
                color: Colors.grey,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              ticket['title'] ?? 'Untitled Ticket',
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 25),

            Row(
              children: [
                _buildInfoCard('Status', status, Colors.blue),
                const SizedBox(width: 12),
                _buildInfoCard(
                  'Priority',
                  ticket['priority'] ?? 'Medium',
                  Colors.orange,
                ),
              ],
            ),

            // Resolution controls
            if (status == 'Resolved') ...[
              const SizedBox(height: 25),

              _buildSectionTitle('Ticket Resolution'),

              const SizedBox(height: 10),

              const Text(
                'The support agent has marked this issue as resolved. '
                'Please confirm whether your problem is fixed.',
              ),

              const SizedBox(height: 15),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: isUpdatingStatus
                      ? null
                      : confirmResolution,
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Confirm Resolution'),
                ),
              ),

              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: isUpdatingStatus
                      ? null
                      : reopenTicket,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reopen Ticket'),
                ),
              ),

              if (isUpdatingStatus)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                ),
            ],

            if (status == 'Closed') ...[
              const SizedBox(height: 20),
              const Text(
                'This ticket has been closed.',
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],

            if (status == 'Reopened') ...[
              const SizedBox(height: 20),
              const Text(
                'This ticket has been reopened and is awaiting support.',
                style: TextStyle(
                  color: Colors.orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],

            const SizedBox(height: 25),

            // DESCRIPTION
            _buildSectionTitle('Description'),

            const SizedBox(height: 10),

            Text(
              ticket['description'] ?? 'No description available',
              style: const TextStyle(
                fontSize: 16,
                height: 1.5,
              ),
            ),

            // TICKET ATTACHMENTS
            _buildTicketImages(),

            const SizedBox(height: 25),

            // TICKET INFORMATION
            _buildSectionTitle('Ticket Information'),

            const SizedBox(height: 15),

            _buildDetailRow(
              Icons.category_outlined,
              'Category',
              ticket['category'] ?? 'Not specified',
            ),

            _buildDetailRow(
              Icons.person_outline,
              'Assigned Agent',
              ticket['assignedTo'] ?? 'Not assigned yet',
            ),

            _buildDetailRow(
              Icons.calendar_today_outlined,
              'Created On',
              _formatDate(ticket['createdAt']),
            ),

            _buildDetailRow(
              Icons.update,
              'Last Updated',
              _formatDate(ticket['updatedAt']),
            ),

            const SizedBox(height: 30),

            // PUBLIC COMMENTS
            _buildSectionTitle('Comments'),

            const SizedBox(height: 15),

            if (isLoadingComments)
              const Center(
                child: CircularProgressIndicator(),
              )
            else if (commentError != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Failed to load comments',
                    style: TextStyle(color: Colors.red),
                  ),
                  TextButton(
                    onPressed: fetchComments,
                    child: const Text('Retry'),
                  ),
                ],
              )
            else if (comments.isEmpty)
              const Text(
                'No comments yet. Start the conversation.',
                style: TextStyle(color: Colors.grey),
              )
            else
              ...comments.map((comment) {
                return _buildCommentCard(
                  Map<String, dynamic>.from(comment),
                );
              }),

            const SizedBox(height: 20),

            // COMMENT COMPOSER
            TextField(
              controller: _commentController,
              maxLines: 3,
              maxLength: 1000,
              decoration: InputDecoration(
                hintText: 'Write your comment...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isSendingComment
                    ? null
                    : sendComment,
                icon: isSendingComment
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.send),
                label: Text(
                  isSendingComment
                      ? 'Sending...'
                      : 'Send Comment',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================
  // COMMENT CARD
  // ============================

  Widget _buildCommentCard(Map<String, dynamic> comment) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.person_outline,
                  color: Colors.indigo,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    comment['userName'] ??
                        comment['userId'] ??
                        'Unknown User',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                Text(
                  _formatDate(comment['createdAt']),
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 11,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            Text(
              comment['message'] ?? '',
              style: const TextStyle(
                fontSize: 15,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================
  // REUSABLE UI COMPONENTS
  // ============================

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildInfoCard(
    String title,
    String value,
    Color color,
  ) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    IconData icon,
    String title,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        children: [
          Icon(icon, color: Colors.indigo),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================
  // DATE FORMAT
  // ============================

  String _formatDate(dynamic date) {
    if (date == null) return 'Not available';

    try {
      DateTime parsedDate;

      if (date is String) {
        parsedDate = DateTime.parse(date);
      } else if (date is Map && date['_seconds'] != null) {
        parsedDate = DateTime.fromMillisecondsSinceEpoch(
          (date['_seconds'] as num).toInt() * 1000,
        );
      } else {
        return 'Not available';
      }

      return '${parsedDate.day.toString().padLeft(2, '0')}/'
          '${parsedDate.month.toString().padLeft(2, '0')}/'
          '${parsedDate.year}';
    } catch (_) {
      return 'Not available';
    }
  }
}
