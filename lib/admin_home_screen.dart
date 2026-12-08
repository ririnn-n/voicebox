import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'admin_analytics_screen.dart';
import 'admin_submission_detail_screen.dart';
import 'app_settings.dart';
import 'app_widgets.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  String selectedTypeFilter = 'All';
  String selectedStatusFilter = 'All';
  String selectedSort = 'Newest';
  final searchController = TextEditingController();

  final typeFilters = ['All', 'Complaint', 'Suggestion', 'Feedback'];
  final statusFilters = ['All', 'Pending', 'In Progress', 'Solved'];
  final sortOptions = ['Newest', 'Oldest', 'Priority', 'Needs Attention'];

  List<Map<String, dynamic>> submissions = [];
  List<Map<String, dynamic>> subAdmins = [];
  bool _isLoading = true;
  String _adminRole = 'main_admin';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    await Future.wait([_fetchSubmissions(), _fetchSubAdmins(), _fetchMyRole()]);
  }

  Future<void> _fetchMyRole() async {
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) return;
      final res = await Supabase.instance.client
          .from('profiles')
          .select('role')
          .eq('id', userId)
          .single();
      if (mounted) setState(() => _adminRole = res['role'] ?? 'main_admin');
    } catch (_) {}
  }

  Future<void> _fetchSubmissions() async {
    setState(() => _isLoading = true);
    try {
      final data = await Supabase.instance.client
          .from('submissions')
          .select()
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          submissions = List<Map<String, dynamic>>.from(data);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading submissions: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchSubAdmins() async {
    try {
      final data = await Supabase.instance.client
          .from('profiles')
          .select('id, assigned_category')
          .eq('role', 'sub_admin');
      if (mounted) {
        setState(() {
          subAdmins = List<Map<String, dynamic>>.from(data);
        });
      }
    } catch (_) {}
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await Supabase.instance.client.auth.signOut();
    }
  }

  Color _statusColor(String? status) {
    switch (status) {
      case 'solved':
        return Colors.green;
      case 'in_progress':
        return Colors.orange;
      default:
        return Colors.red;
    }
  }

  String _statusLabel(String? status) {
    switch (status) {
      case 'solved':
        return 'Solved';
      case 'in_progress':
        return 'In Progress';
      default:
        return 'Pending';
    }
  }

  Color _priorityColor(String? priority) {
    switch ((priority ?? 'medium').toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'low':
        return Colors.green;
      default:
        return Colors.orange;
    }
  }

  String _priorityLabel(String? priority) {
    switch ((priority ?? 'medium').toLowerCase()) {
      case 'high':
        return 'High';
      case 'low':
        return 'Low';
      default:
        return 'Medium';
    }
  }

  DateTime _dueDate(Map<String, dynamic> item) {
    final dueAt = DateTime.tryParse(item['due_at']?.toString() ?? '');
    if (dueAt != null) return dueAt.toLocal();
    final createdAt = DateTime.tryParse(item['created_at']?.toString() ?? '');
    return (createdAt ?? DateTime.now()).toLocal().add(const Duration(days: 3));
  }

  bool _matchesSearch(Map<String, dynamic> item) {
    final query = searchController.text.trim().toLowerCase();
    if (query.isEmpty) return true;
    final text = [
      item['title'],
      item['description'],
      item['category'],
      item['submission_type'],
      item['priority'],
      item['status'],
    ].join(' ').toLowerCase();
    return text.contains(query);
  }

  List<Map<String, dynamic>> get filteredSubmissions {
    final items = submissions.where((s) {
      final typeMatch =
          selectedTypeFilter == 'All' ||
          s['submission_type'] == selectedTypeFilter;
      final statusMatch =
          selectedStatusFilter == 'All' ||
          s['status']?.toString().toLowerCase() ==
              selectedStatusFilter.toLowerCase().replaceAll(' ', '_');
      return typeMatch && statusMatch && _matchesSearch(s);
    }).toList();

    items.sort((a, b) {
      switch (selectedSort) {
        case 'Oldest':
          return (DateTime.tryParse(a['created_at']?.toString() ?? '') ??
                  DateTime.now())
              .compareTo(
                DateTime.tryParse(b['created_at']?.toString() ?? '') ??
                    DateTime.now(),
              );
        case 'Priority':
          int rank(String? p) {
            switch ((p ?? 'medium').toLowerCase()) {
              case 'high':
                return 0;
              case 'medium':
                return 1;
              default:
                return 2;
            }
          }

          return rank(
            a['priority']?.toString(),
          ).compareTo(rank(b['priority']?.toString()));
        case 'Needs Attention':
          int attention(Map<String, dynamic> item) {
            if (item['reopen_requested'] == true) return 0;
            if (item['satisfaction'] == 'not_satisfied') return 1;
            if (item['status'] == 'pending') return 2;
            if (item['status'] == 'in_progress') return 3;
            return 4;
          }

          return attention(a).compareTo(attention(b));
        default:
          return (DateTime.tryParse(b['created_at']?.toString() ?? '') ??
                  DateTime.now())
              .compareTo(
                DateTime.tryParse(a['created_at']?.toString() ?? '') ??
                    DateTime.now(),
              );
      }
    });

    return items;
  }

  String _timeAgo(String? createdAt) {
    if (createdAt == null) return '';
    final dt = DateTime.tryParse(createdAt)?.toLocal();
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }

  Future<void> _copyCsv() async {
    final buffer = StringBuffer();
    buffer.writeln(
      'title,status,category,type,priority,assigned_to,reopen_requested,created_at',
    );
    for (final item in filteredSubmissions) {
      String cell(dynamic value) =>
          '"${(value ?? '').toString().replaceAll('"', '""')}"';
      buffer.writeln(
        [
          cell(item['title']),
          cell(item['status']),
          cell(item['category']),
          cell(item['submission_type']),
          cell(item['priority']),
          cell(item['assigned_to']),
          cell(item['reopen_requested']),
          cell(item['created_at']),
        ].join(','),
      );
    }

    await Clipboard.setData(ClipboardData(text: buffer.toString()));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Current list copied as CSV')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalSolved = submissions
        .where((s) => s['status'] == 'solved')
        .length;
    final totalPending = submissions
        .where((s) => s['status'] == 'pending')
        .length;
    final totalInProgress = submissions
        .where((s) => s['status'] == 'in_progress')
        .length;
    final unsatisfied = submissions
        .where((s) => s['satisfaction'] == 'not_satisfied')
        .length;
    final overdue = submissions.where((s) {
      final status = s['status']?.toString() ?? 'pending';
      return status != 'solved' && DateTime.now().isAfter(_dueDate(s));
    }).length;
    final reopenRequested = submissions
        .where((s) => s['reopen_requested'] == true)
        .length;
    final isMainAdmin = _adminRole == 'main_admin';

    return Scaffold(
      appBar: AppBar(
        title: Text(isMainAdmin ? 'DSW Dashboard' : 'Category Admin Dashboard'),
        automaticallyImplyLeading: false,
        actions: [
          if (isMainAdmin)
            IconButton(
              icon: const Icon(Icons.analytics_outlined),
              tooltip: 'Analytics',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        AdminAnalyticsScreen(submissions: submissions),
                  ),
                );
              },
            ),
          IconButton(
            icon: const Icon(Icons.copy_all_rounded),
            tooltip: 'Copy CSV',
            onPressed: _copyCsv,
          ),
          IconButton(
            icon: const Icon(Icons.dark_mode_outlined),
            tooltip: 'Toggle theme',
            onPressed: AppSettings.toggleThemeMode,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: _loadData,
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _fetchSubmissions,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  AppGradientPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isMainAdmin
                              ? 'Manage all submissions'
                              : 'Manage assigned submissions',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        // const SizedBox(height: 10),
                        // Text(
                        //   'Search faster, sort by urgency, review reopen requests, track SLA risk, and export quick reports.',
                        //   style: theme.textTheme.bodyLarge?.copyWith(
                        //     color: Colors.white.withValues(alpha: 0.9),
                        //     height: 1.4,
                        //   ),
                        // ),
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            AppTagChip(
                              label: '${submissions.length} total',
                              icon: Icons.inbox_outlined,
                              color: Colors.white.withValues(alpha: 0.14),
                              foregroundColor: Colors.white,
                            ),
                            AppTagChip(
                              label: '$reopenRequested reopen requested',
                              icon: Icons.replay_circle_filled_outlined,
                              color: Colors.white.withValues(alpha: 0.14),
                              foregroundColor: Colors.white,
                            ),
                            AppTagChip(
                              label: '$overdue overdue',
                              icon: Icons.timer_off_outlined,
                              color: Colors.white.withValues(alpha: 0.14),
                              foregroundColor: Colors.white,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 150,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        AppStatCard(
                          title: 'Total',
                          value: '${submissions.length}',
                          icon: Icons.inbox_rounded,
                          color: Colors.deepPurple,
                        ),
                        const SizedBox(width: 12),
                        AppStatCard(
                          title: 'Pending',
                          value: '$totalPending',
                          icon: Icons.pending_actions_rounded,
                          color: Colors.red,
                        ),
                        const SizedBox(width: 12),
                        AppStatCard(
                          title: 'In Progress',
                          value: '$totalInProgress',
                          icon: Icons.timelapse_rounded,
                          color: Colors.orange,
                        ),
                        const SizedBox(width: 12),
                        AppStatCard(
                          title: 'Solved',
                          value: '$totalSolved',
                          icon: Icons.task_alt_rounded,
                          color: Colors.green,
                        ),
                        const SizedBox(width: 12),
                        AppStatCard(
                          title: 'Unsatisfied',
                          value: '$unsatisfied',
                          icon: Icons.sentiment_dissatisfied_rounded,
                          color: Colors.pink,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  AppSurface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const AppSectionTitle(
                          title: 'Search, filter, and sort',
                          subtitle:
                              'Narrow the queue by keyword, type, status, or urgency.',
                          icon: Icons.filter_alt_outlined,
                        ),
                        const SizedBox(height: 16),
                        AppSearchField(
                          controller: searchController,
                          hintText:
                              'Search by title, description, category, status, or priority',
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: typeFilters.map((f) {
                            return ChoiceChip(
                              label: Text(f),
                              selected: selectedTypeFilter == f,
                              onSelected: (_) =>
                                  setState(() => selectedTypeFilter = f),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: statusFilters.map((f) {
                            return ChoiceChip(
                              label: Text(f),
                              selected: selectedStatusFilter == f,
                              onSelected: (_) =>
                                  setState(() => selectedStatusFilter = f),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: selectedSort,
                          decoration: const InputDecoration(
                            labelText: 'Sort by',
                            prefixIcon: Icon(Icons.sort_rounded),
                          ),
                          items: sortOptions
                              .map(
                                (s) =>
                                    DropdownMenuItem(value: s, child: Text(s)),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => selectedSort = value);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (filteredSubmissions.isEmpty)
                    const SizedBox(
                      height: 320,
                      child: AppEmptyState(
                        title: 'No submissions found',
                        subtitle:
                            'Try clearing the search or changing the filters.',
                        icon: Icons.search_off_rounded,
                      ),
                    )
                  else
                    ...filteredSubmissions.map((item) {
                      final status = item['status'] ?? 'pending';
                      final statusColor = _statusColor(status);
                      final hasUnsatisfied =
                          item['satisfaction'] == 'not_satisfied';
                      final isOverdue =
                          status != 'solved' &&
                          DateTime.now().isAfter(_dueDate(item));

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: AppSurface(
                          padding: const EdgeInsets.all(18),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(22),
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AdminSubmissionDetailScreen(
                                    submission: item,
                                    subAdmins: subAdmins,
                                    isMainAdmin: isMainAdmin,
                                  ),
                                ),
                              );
                              _fetchSubmissions();
                            },
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item['title'] ?? '',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    AppStatusChip(
                                      label: _statusLabel(status),
                                      color: statusColor,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  item['description'] ?? '',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    height: 1.45,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    AppTagChip(
                                      label: item['submission_type'] ?? '',
                                    ),
                                    AppTagChip(label: item['category'] ?? ''),
                                    AppTagChip(
                                      label:
                                          '${_priorityLabel(item['priority'])} Priority',
                                      color: _priorityColor(item['priority']),
                                      foregroundColor: _priorityColor(
                                        item['priority'],
                                      ),
                                      outlined: true,
                                      icon: Icons.flag_outlined,
                                    ),
                                    AppTagChip(
                                      label:
                                          'Created ${_timeAgo(item['created_at'])}',
                                      icon: Icons.schedule_outlined,
                                    ),
                                    if (hasUnsatisfied)
                                      const AppTagChip(
                                        label: 'Not satisfied',
                                        color: Colors.pink,
                                        foregroundColor: Colors.pink,
                                        outlined: true,
                                        icon: Icons
                                            .sentiment_dissatisfied_rounded,
                                      ),
                                    if (item['reopen_requested'] == true)
                                      const AppTagChip(
                                        label: 'Reopen requested',
                                        color: Colors.orange,
                                        foregroundColor: Colors.orange,
                                        outlined: true,
                                        icon:
                                            Icons.replay_circle_filled_outlined,
                                      ),
                                    if (isOverdue)
                                      const AppTagChip(
                                        label: 'Overdue',
                                        color: Colors.red,
                                        foregroundColor: Colors.red,
                                        outlined: true,
                                        icon: Icons.timer_off_outlined,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }
}
