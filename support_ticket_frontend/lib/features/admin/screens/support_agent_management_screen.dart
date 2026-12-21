
import 'package:flutter/material.dart';
import '../../../services/api_service.dart';

class SupportAgentManagementScreen extends StatefulWidget {
  const SupportAgentManagementScreen({super.key});

  @override
  State<SupportAgentManagementScreen> createState() =>
      _SupportAgentManagementScreenState();
}

class _SupportAgentManagementScreenState
    extends State<SupportAgentManagementScreen> {
  final ApiService _apiService = ApiService();

  final List<String> _categories = [
    'IT Support',
    'Software Bug',
    'Hardware',
    'Access Request',
    'General',
  ];

  List<dynamic> _agents = [];

  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchAgents();
  }

  Future<void> _fetchAgents() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await _apiService.getSupportAgents();

      if (!mounted) return;

      setState(() {
        _agents = response['agents'] ?? [];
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

  Future<void> _openCreateAgentDialog() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _CreateAgentDialog(
        categories: _categories,
        apiService: _apiService,
      ),
    );

    if (result == true && mounted) {
      await _fetchAgents();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Support agent created successfully'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  // DEACTIVATE AGENT
  Future<void> _deactivateAgent(
    Map<String, dynamic> agent,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Deactivate Agent?'),
        content: Text(
          'Are you sure you want to deactivate ${agent['name']}?\n\n'
          'They will no longer be able to log in.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Deactivate'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final response =
          await _apiService.deactivateSupportAgent(
        agentId: agent['uid'].toString(),
      );

      if (!mounted) return;

      await _fetchAgents();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            response['message'] ??
                'Agent deactivated successfully',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // REACTIVATE AGENT
  Future<void> _activateAgent(
    Map<String, dynamic> agent,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reactivate Agent?'),
        content: Text(
          'Are you sure you want to reactivate ${agent['name']}?\n\n'
          'They will be able to log in again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reactivate'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final response =
          await _apiService.activateSupportAgent(
        agentId: agent['uid'].toString(),
      );

      if (!mounted) return;

      await _fetchAgents();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            response['message'] ??
                'Agent reactivated successfully',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = _agents.where(
      (agent) => agent['isActive'] == true,
    ).length;

    final inactiveCount = _agents.length - activeCount;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        title: const Text(
          'Support Agents',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateAgentDialog,
        backgroundColor: const Color(0xFF3949AB),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add Agent'),
      ),
      body: _buildBody(activeCount, inactiveCount),
    );
  }

  Widget _buildBody(
    int activeCount,
    int inactiveCount,
  ) {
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
                'Failed to load support agents',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _fetchAgents,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchAgents,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSummary(activeCount, inactiveCount),

          const SizedBox(height: 24),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'All Support Agents',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${_agents.length} agents',
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          if (_agents.isEmpty)
            _buildEmptyState()
          else
            ..._agents.map(
              (agent) => _buildAgentCard(
                Map<String, dynamic>.from(agent),
              ),
            ),

          const SizedBox(height: 90),
        ],
      ),
    );
  }

  Widget _buildSummary(
    int activeCount,
    int inactiveCount,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: _summaryItem(
              'Total Agents',
              _agents.length,
              Colors.indigo,
              Icons.groups_outlined,
            ),
          ),
          Container(
            width: 1,
            height: 55,
            color: Colors.grey.shade200,
          ),
          Expanded(
            child: _summaryItem(
              'Active',
              activeCount,
              Colors.green,
              Icons.check_circle_outline,
            ),
          ),
          Container(
            width: 1,
            height: 55,
            color: Colors.grey.shade200,
          ),
          Expanded(
            child: _summaryItem(
              'Inactive',
              inactiveCount,
              Colors.red,
              Icons.block_outlined,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(
    String title,
    int count,
    Color color,
    IconData icon,
  ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 25),
        const SizedBox(height: 8),
        Text(
          '$count',
          style: TextStyle(
            color: color,
            fontSize: 25,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          title,
          style: const TextStyle(
            color: Colors.grey,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildAgentCard(
    Map<String, dynamic> agent,
  ) {
    final name = agent['name'] ?? 'Unknown';
    final email = agent['email'] ?? '';
    final isActive = agent['isActive'] == true;

    final assignedCategories =
        List<dynamic>.from(
      agent['assignedCategories'] ?? [],
    );

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 23,
                  backgroundColor: const Color(0xFFE9EDFF),
                  child: const Icon(
                    Icons.support_agent,
                    color: Color(0xFF3949AB),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        name.toString(),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        email.toString(),
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                _statusBadge(isActive),
              ],
            ),

            const SizedBox(height: 16),

            const Text(
              'Assigned Categories',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),

            const SizedBox(height: 8),

            if (assignedCategories.isEmpty)
              const Text(
                'No categories assigned',
                style: TextStyle(color: Colors.grey),
              )
            else
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children:
                    assignedCategories.map((category) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE9EDFF),
                      borderRadius:
                          BorderRadius.circular(20),
                    ),
                    child: Text(
                      category.toString(),
                      style: const TextStyle(
                        color: Color(0xFF3949AB),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                }).toList(),
              ),

            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 8),

            Align(
              alignment: Alignment.centerRight,

              // Active = Deactivate
              // Inactive = Reactivate
              child: isActive
                  ? TextButton.icon(
                      onPressed: () =>
                          _deactivateAgent(agent),
                      icon: const Icon(
                        Icons.block,
                        color: Colors.red,
                        size: 18,
                      ),
                      label: const Text(
                        'Deactivate Agent',
                        style: TextStyle(
                          color: Colors.red,
                        ),
                      ),
                    )
                  : ElevatedButton.icon(
                      onPressed: () =>
                          _activateAgent(agent),
                      icon: const Icon(
                        Icons.check_circle_outline,
                        size: 18,
                      ),
                      label: const Text(
                        'Reactivate Agent',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(bool isActive) {
    final color = isActive ? Colors.green : Colors.red;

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

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(35),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.people_outline,
            size: 55,
            color: Colors.grey,
          ),
          SizedBox(height: 12),
          Text(
            'No support agents found',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Create your first support agent using the button below.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

// CREATE AGENT DIALOG

class _CreateAgentDialog extends StatefulWidget {
  final List<String> categories;
  final ApiService apiService;

  const _CreateAgentDialog({
    required this.categories,
    required this.apiService,
  });

  @override
  State<_CreateAgentDialog> createState() =>
      _CreateAgentDialogState();
}

class _CreateAgentDialogState
    extends State<_CreateAgentDialog> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  final Set<String> _selectedCategories = {};

  bool _isSubmitting = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _createAgent() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select at least one category'),
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      await widget.apiService.createSupportAgent(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        categories: _selectedCategories.toList(),
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'Create Support Agent',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      content: SizedBox(
        width: 450,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _inputField(
                  controller: _nameController,
                  label: 'Full Name',
                  hint: 'Enter agent name',
                  validator: (value) {
                    if (value == null ||
                        value.trim().length < 2) {
                      return 'Name must contain at least 2 characters';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 15),

                _inputField(
                  controller: _emailController,
                  label: 'Email Address',
                  hint: 'Enter email address',
                  keyboardType:
                      TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null ||
                        !RegExp(
                          r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                        ).hasMatch(value.trim())) {
                      return 'Enter a valid email address';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 15),

                _inputField(
                  controller: _passwordController,
                  label: 'Temporary Password',
                  hint: 'Minimum 8 characters',
                  obscureText: _obscurePassword,
                  suffixIcon: IconButton(
                    onPressed: () {
                      setState(() {
                        _obscurePassword =
                            !_obscurePassword;
                      });
                    },
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                  ),
                  validator: (value) {
                    if (value == null ||
                        value.length < 8) {
                      return 'Password must contain at least 8 characters';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 20),

                const Text(
                  'Assign Ticket Categories',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 8),

                ...widget.categories.map((category) {
                  return CheckboxListTile(
                    value: _selectedCategories
                        .contains(category),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    activeColor:
                        const Color(0xFF3949AB),
                    title: Text(
                      category,
                      style:
                          const TextStyle(fontSize: 13),
                    ),
                    onChanged: _isSubmitting
                        ? null
                        : (selected) {
                            setState(() {
                              if (selected == true) {
                                _selectedCategories
                                    .add(category);
                              } else {
                                _selectedCategories
                                    .remove(category);
                              }
                            });
                          },
                  );
                }),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting
              ? null
              : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed:
              _isSubmitting ? null : _createAgent,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF3949AB),
            foregroundColor: Colors.white,
          ),
          child: _isSubmitting
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Create Agent'),
        ),
      ],
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    String? Function(String?)? validator,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 7),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: suffixIcon,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            contentPadding:
                const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 13,
            ),
          ),
        ),
      ],
    );
  }
}
