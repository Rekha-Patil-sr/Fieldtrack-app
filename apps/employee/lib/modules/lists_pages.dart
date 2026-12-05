import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:ft_core/ft_core.dart';
import 'package:ft_supabase/ft_supabase.dart';
import 'package:ft_ui/ft_ui.dart';
import 'package:latlong2/latlong.dart';

import 'create_flows.dart';
import 'visit_route_map.dart';

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  List<TaskItem> _items = [];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final r = await TasksRepository().listMine();
    if (!mounted) return;
    r.when(
      ok: (list) => setState(() {
        _items = list;
        _loading = false;
        _error = null;
      }),
      err: (m) => setState(() {
        _error = m;
        _loading = false;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final openCount = _items.where((task) => task.status != 'completed').length;
    final completedCount = _items.length - openCount;
    return Scaffold(
      backgroundColor: FtTheme.slate50,
      appBar: AppBar(title: const Text('Tasks')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  _ModuleSummary(
                    icon: Icons.task_alt_rounded,
                    title: 'Your work queue',
                    subtitle: '$openCount open · $completedCount completed',
                    color: const Color(0xFF2563EB),
                  ),
                  const SizedBox(height: 12),
                  if (_error != null) _ErrorCard(message: _error!),
                  if (_items.isEmpty && _error == null)
                    const _EmptyCard(
                      icon: Icons.task_alt_outlined,
                      title: 'No tasks assigned',
                      message: 'New tasks assigned to you will appear here.',
                    ),
                  ..._items.map(
                    (task) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(FtTheme.cardRadius),
                        side: const BorderSide(color: FtTheme.border),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: FtTheme.emeraldSoft,
                                  foregroundColor: FtTheme.emeraldDark,
                                  child: Icon(task.status == 'completed'
                                      ? Icons.check_rounded
                                      : Icons.assignment_outlined),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        task.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${_titleCase(task.priority)} priority · due ${task.dueDate}',
                                        style: const TextStyle(
                                          color: FtTheme.slate700,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: DropdownButton<String>(
                                value: task.status,
                                underline: const SizedBox.shrink(),
                                items: const [
                                  DropdownMenuItem(
                                      value: 'pending', child: Text('Pending')),
                                  DropdownMenuItem(
                                      value: 'in_progress',
                                      child: Text('In progress')),
                                  DropdownMenuItem(
                                      value: 'completed',
                                      child: Text('Completed')),
                                ],
                                onChanged: (value) async {
                                  if (value == null) return;
                                  final result = await TasksRepository()
                                      .updateStatus(task.id, value);
                                  if (!context.mounted) return;
                                  result.when(
                                    ok: (_) => _load(),
                                    err: (message) =>
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                      SnackBar(
                                        content: Text(
                                            'Could not update task: $message'),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<NotificationItem> _items = [];
  String? _error;
  bool _loading = true;
  bool _unreadOnly = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final r = await NotificationsRepository().listMine();
    if (!mounted) return;
    r.when(
      ok: (list) => setState(() {
        _items = list;
        _loading = false;
      }),
      err: (m) => setState(() {
        _error = m;
        _loading = false;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount =
        _items.where((notification) => !notification.isRead).length;
    final visible = _unreadOnly
        ? _items.where((notification) => !notification.isRead).toList()
        : _items;
    return Scaffold(
      backgroundColor: FtTheme.slate50,
      appBar: AppBar(title: const Text('Alerts')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  _ModuleSummary(
                    icon: Icons.notifications_active_outlined,
                    title: 'Notifications',
                    subtitle: '$unreadCount unread updates',
                    color: FtTheme.emerald,
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('All')),
                      ButtonSegment(value: true, label: Text('Unread')),
                    ],
                    selected: {_unreadOnly},
                    onSelectionChanged: (selected) =>
                        setState(() => _unreadOnly = selected.first),
                  ),
                  const SizedBox(height: 12),
                  if (_error != null) _ErrorCard(message: _error!),
                  if (visible.isEmpty && _error == null)
                    _EmptyCard(
                      icon: Icons.notifications_none_rounded,
                      title: _unreadOnly ? 'All caught up' : 'No notifications',
                      message: _unreadOnly
                          ? 'There are no unread notifications.'
                          : 'New alerts and updates will appear here.',
                    ),
                  ...visible.map(
                    (notification) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(FtTheme.cardRadius),
                        side: BorderSide(
                          color: notification.isRead
                              ? FtTheme.border
                              : const Color(0xFFB8CCF2),
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        leading: CircleAvatar(
                          backgroundColor: notification.isRead
                              ? FtTheme.slate100
                              : FtTheme.emeraldSoft,
                          foregroundColor: FtTheme.emeraldDark,
                          child: Icon(notification.isRead
                              ? Icons.notifications_none
                              : Icons.notifications_active),
                        ),
                        title: Text(
                          notification.title,
                          style: TextStyle(
                            fontWeight: notification.isRead
                                ? FontWeight.w600
                                : FontWeight.w800,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Text(
                            notification.body.isEmpty
                                ? notification.createdAt
                                : '${notification.body}\n${notification.createdAt}',
                          ),
                        ),
                        isThreeLine: notification.body.isNotEmpty,
                        trailing: notification.isRead
                            ? null
                            : const Icon(Icons.circle,
                                size: 9, color: FtTheme.emerald),
                        onTap: notification.isRead
                            ? null
                            : () async {
                                final result = await NotificationsRepository()
                                    .markRead(notification.id);
                                if (!context.mounted) return;
                                result.when(
                                  ok: (_) => _load(),
                                  err: (message) =>
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Could not mark as read: $message',
                                      ),
                                    ),
                                  ),
                                );
                              },
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class ExpensesPage extends StatefulWidget {
  const ExpensesPage({super.key, this.attendanceId, this.expenseDate});

  final String? attendanceId;
  final String? expenseDate;

  @override
  State<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends State<ExpensesPage> {
  List<ExpenseItem> _items = [];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final r = await ExpensesRepository().listMine();
    if (!mounted) return;
    r.when(
      ok: (list) => setState(() {
        _items = list;
        _loading = false;
        _error = null;
      }),
      err: (m) => setState(() {
        _error = m;
        _loading = false;
      }),
    );
  }

  Future<void> _add() async {
    final id = widget.attendanceId;
    final date = widget.expenseDate;
    if (id == null || date == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Mark Present attendance first to add an expense.')),
      );
      return;
    }
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CreateExpensePage(attendanceId: id, expenseDate: date),
      ),
    );
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final total = _items.fold<double>(
      0,
      (sum, expense) => sum + expense.amount,
    );
    final pending =
        _items.where((expense) => expense.approvalStatus == 'pending').length;
    return Scaffold(
      backgroundColor: FtTheme.slate50,
      appBar: AppBar(title: const Text('Expenses')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: const Text('Add expense'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                children: [
                  _ModuleSummary(
                    icon: Icons.payments_outlined,
                    title: 'Expense claims',
                    subtitle:
                        '${_items.length} submitted · $pending pending review',
                    color: FtTheme.emerald,
                  ),
                  const SizedBox(height: 12),
                  FtCard(
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Total submitted',
                            style: TextStyle(
                                color: FtTheme.slate700,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                        Text(
                          '₹${total.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: FtTheme.emeraldDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_error != null) _ErrorCard(message: _error!),
                  if (_items.isEmpty && _error == null)
                    const _EmptyCard(
                      icon: Icons.receipt_long_outlined,
                      title: 'No expenses submitted',
                      message:
                          'Expense claims you create for a checked-in workday will appear here.',
                    ),
                  ..._items.map(
                    (expense) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(FtTheme.cardRadius),
                        side: const BorderSide(color: FtTheme.border),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: FtTheme.emeraldSoft,
                                  foregroundColor: FtTheme.emeraldDark,
                                  child: Icon(_expenseIcon(expense.category)),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _titleCase(expense.category),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800),
                                      ),
                                      Text(
                                        expense.expenseDate,
                                        style: const TextStyle(
                                            color: FtTheme.slate700,
                                            fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                _StatusPill(status: expense.approvalStatus),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(expense.description),
                            const Divider(height: 20),
                            Row(
                              children: [
                                if (expense.receiptPath.isNotEmpty) ...[
                                  const Icon(Icons.attach_file,
                                      size: 15, color: Colors.black45),
                                  const SizedBox(width: 4),
                                  const Text('Receipt attached',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: FtTheme.slate700,
                                      )),
                                  const Spacer(),
                                ] else
                                  const Spacer(),
                                Text(
                                  '₹${expense.amount.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class VisitsPage extends StatefulWidget {
  const VisitsPage({
    super.key,
    this.attendanceId,
    this.onOpenProfile,
  });

  final String? attendanceId;
  final VoidCallback? onOpenProfile;

  @override
  State<VisitsPage> createState() => _VisitsPageState();
}

class _VisitsPageState extends State<VisitsPage> {
  List<VisitItem> _items = [];
  List<VisitItem> _todayItems = [];
  List<DistributorItem> _customers = [];
  String? _error;
  String _fromPlaceFilter = '';
  String _toPlaceFilter = '';
  String _statusFilter = 'all';
  String _dateFilter = 'all';
  DateTime? _selectedVisitDate;
  bool _showMap = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final r = await VisitsRepository().listMine(limit: 1000);
    final todayResult = widget.attendanceId == null
        ? null
        : await VisitsRepository().listForAttendance(widget.attendanceId!);
    final customersResult = await DistributorsRepository().listMine();
    if (!mounted) return;
    List<DistributorItem> customers = [];
    String? customerError;
    customersResult.when(
      ok: (list) => customers = list,
      err: (message) =>
          customerError = 'Customer details unavailable: $message',
    );
    r.when(
      ok: (list) => setState(() {
        _items = list;
        _customers = customers;
        _fromPlaceFilter = '';
        _toPlaceFilter = '';
        _loading = false;
        _error = customerError;
      }),
      err: (m) => setState(() {
        _error = m;
        _loading = false;
      }),
    );
    todayResult?.when(
      ok: (visits) => setState(() => _todayItems = visits),
      err: (message) => setState(() {
        _error = _error == null ? message : '$_error\n$message';
      }),
    );
  }

  String _fromPlaceFor(VisitItem visit) {
    final place = visit.fromPlaceName.trim();
    if (place.isNotEmpty) return place;
    return visit.checkInLat != null && visit.checkInLng != null
        ? 'Starting location (GPS)'
        : 'Starting location';
  }

  String _toPlaceFor(VisitItem visit) {
    final place = visit.toPlaceName.trim();
    if (place.isNotEmpty) return place;
    if (visit.toPlaceAddress.trim().isNotEmpty) {
      return visit.toPlaceAddress.trim();
    }
    for (final customer in _customers) {
      if (customer.id == visit.distributorId) {
        if (customer.address.trim().isNotEmpty) return customer.address.trim();
        if (customer.city.trim().isNotEmpty) return customer.city.trim();
        break;
      }
    }
    return visit.distributorName;
  }

  List<String> _placeOptions(
    Iterable<VisitItem> visits, {
    required bool from,
  }) {
    final places = visits
        .map((visit) => from ? _fromPlaceFor(visit) : _toPlaceFor(visit))
        .toSet()
        .toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return places;
  }

  List<VisitItem> _filterPlaces(Iterable<VisitItem> visits) =>
      visits.where((visit) {
        final matchesFrom = _fromPlaceFilter.isEmpty ||
            _fromPlaceFor(visit) == _fromPlaceFilter;
        final matchesTo =
            _toPlaceFilter.isEmpty || _toPlaceFor(visit) == _toPlaceFilter;
        return matchesFrom && matchesTo;
      }).toList();

  bool _isToday(VisitItem visit) {
    final checkIn = DateTime.tryParse(visit.checkIn)?.toLocal();
    if (checkIn == null) return false;
    final now = DateTime.now();
    return checkIn.year == now.year &&
        checkIn.month == now.month &&
        checkIn.day == now.day;
  }

  void _clearPlaceFilters() {
    setState(() {
      _fromPlaceFilter = '';
      _toPlaceFilter = '';
    });
  }

  Future<void> _start() async {
    final id = widget.attendanceId;
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Check in before starting a visit.')),
      );
      return;
    }
    if (_todayItems.length >= FtConstants.maxVisitsPerDay ||
        _todayItems.any((visit) => visit.isOpen)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Finish the open visit before starting another.'),
        ),
      );
      return;
    }
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => StartVisitPage(
          attendanceId: id,
          onOpenProfile: widget.onOpenProfile,
        ),
      ),
    );
    if (ok == true) _load();
  }

  Future<void> _checkout(VisitItem v) async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CheckOutVisitPage(
          visit: v,
          onOpenProfile: widget.onOpenProfile,
        ),
      ),
    );
    if (ok == true) _load();
  }

  Future<void> _showDetails(VisitItem visit) async {
    final customers = _customers.where(
      (customer) => customer.id == visit.distributorId,
    );
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _VisitDetailsPage(
          visit: visit,
          customer: customers.isEmpty ? null : customers.first,
          preview: visit.id.startsWith('preview-'),
          onOpenProfile: widget.onOpenProfile,
        ),
      ),
    );
  }

  String _visitStatus(VisitItem visit) => _visitStatusFor(visit);

  bool _matchesDate(VisitItem visit) {
    if (_dateFilter == 'today') return _isToday(visit);
    final selectedDate = _selectedVisitDate;
    if (_dateFilter != 'date' || selectedDate == null) return true;
    final checkIn = DateTime.tryParse(visit.checkIn)?.toLocal();
    return checkIn != null &&
        checkIn.year == selectedDate.year &&
        checkIn.month == selectedDate.month &&
        checkIn.day == selectedDate.day;
  }

  Future<void> _selectVisitDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _selectedVisitDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _dateFilter = 'date';
      _selectedVisitDate = selected;
    });
  }

  @override
  Widget build(BuildContext context) {
    final preview = !_loading && _items.isEmpty;
    final sourceItems = preview ? _previewVisitExamples() : _items;
    final visibleItems = _filterPlaces(sourceItems).where((visit) {
      final matchesStatus =
          _statusFilter == 'all' || _visitStatus(visit) == _statusFilter;
      return matchesStatus && _matchesDate(visit);
    }).toList();
    final fromPlaces = _placeOptions(sourceItems, from: true);
    final toPlaces = _placeOptions(sourceItems, from: false);
    final openVisits = visibleItems
        .where((visit) => _visitStatus(visit) == 'in_progress')
        .length;
    final statusCounts = <String, int>{
      'all': sourceItems.length,
      for (final status in ['completed', 'upcoming', 'in_progress'])
        status:
            sourceItems.where((visit) => _visitStatus(visit) == status).length,
    };

    return Scaffold(
      backgroundColor: FtTheme.slate50,
      appBar: AppBar(
        title: const Text('Visits'),
        actions: [
          if (widget.onOpenProfile != null)
            FtProfileMenuButton(
              displayName: FtSupabase.user?.email ?? 'Employee',
              onOpenProfile: widget.onOpenProfile!,
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                children: [
                  _ModuleSummary(
                    icon: Icons.storefront_outlined,
                    title: 'Field visits',
                    subtitle: '${visibleItems.length} visits shown · '
                        '$openVisits open',
                    color: FtTheme.emerald,
                  ),
                  if (preview) ...[
                    const SizedBox(height: 8),
                    const FtStatusChip(
                      label: 'PREVIEW EXAMPLES · NOT SAVED',
                      ok: false,
                    ),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 70,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: 4,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        const categories = [
                          (id: 'all', label: 'All visits'),
                          (id: 'completed', label: 'Completed'),
                          (id: 'upcoming', label: 'Upcoming'),
                          (id: 'in_progress', label: 'In progress'),
                        ];
                        final category = categories[index];
                        return FtCountFilterCard(
                          label: category.label,
                          count: statusCounts[category.id] ?? 0,
                          selected: _statusFilter == category.id,
                          onTap: () =>
                              setState(() => _statusFilter = category.id),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _dateFilter,
                          decoration: const InputDecoration(
                            labelText: 'Date',
                            prefixIcon: Icon(Icons.calendar_today_outlined),
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: 'all',
                              child: Text('All dates'),
                            ),
                            const DropdownMenuItem(
                              value: 'today',
                              child: Text('Today'),
                            ),
                            DropdownMenuItem(
                              value: 'date',
                              child: Text(
                                _selectedVisitDate == null
                                    ? 'Choose date'
                                    : _dateOnly(
                                        _selectedVisitDate!.toIso8601String(),
                                      ),
                              ),
                            ),
                          ],
                          onChanged: (value) {
                            if (value == 'date') {
                              unawaited(_selectVisitDate());
                            } else {
                              setState(() => _dateFilter = value ?? 'all');
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      SegmentedButton<bool>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: false,
                            icon: Icon(Icons.view_list_outlined),
                            label: Text('List'),
                          ),
                          ButtonSegment(
                            value: true,
                            icon: Icon(Icons.map_outlined),
                            label: Text('Map'),
                          ),
                        ],
                        selected: {_showMap},
                        onSelectionChanged: (selection) =>
                            setState(() => _showMap = selection.first),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _start,
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Start Visit'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _start,
                          icon: const Icon(Icons.add_location_alt_outlined),
                          label: const Text('Add Visit'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FtCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Filter visit history by place',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: _fromPlaceFilter,
                          decoration: const InputDecoration(
                            labelText: 'From place',
                            prefixIcon: Icon(Icons.trip_origin),
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: '',
                              child: Text('All starting places'),
                            ),
                            ...fromPlaces.map(
                              (place) => DropdownMenuItem(
                                value: place,
                                child: Text(
                                  place,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (value) => setState(
                            () => _fromPlaceFilter = value ?? '',
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: _toPlaceFilter,
                          decoration: const InputDecoration(
                            labelText: 'To place',
                            prefixIcon: Icon(Icons.place_outlined),
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: '',
                              child: Text('All destinations'),
                            ),
                            ...toPlaces.map(
                              (place) => DropdownMenuItem(
                                value: place,
                                child: Text(
                                  place,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (value) =>
                              setState(() => _toPlaceFilter = value ?? ''),
                        ),
                        if (_fromPlaceFilter.isNotEmpty ||
                            _toPlaceFilter.isNotEmpty)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _clearPlaceFilters,
                              child: const Text('Clear filters'),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const FtCard(
                    child: Row(
                      children: [
                        Icon(Icons.my_location, color: FtTheme.emerald),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Visit check-in and check-out are GPS verified within 50 metres of the customer.',
                            style: TextStyle(color: FtTheme.slate700),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_error != null) _ErrorCard(message: _error!),
                  if (visibleItems.isEmpty && _error == null)
                    _EmptyCard(
                      icon: Icons.storefront_outlined,
                      title: _dateFilter == 'today'
                          ? 'No visits today'
                          : 'No visits match these filters',
                      message: _dateFilter == 'today'
                          ? 'No customer visits have been recorded today.'
                          : 'Adjust the status, date, or place filters and try again.',
                    ),
                  if (_showMap && visibleItems.isNotEmpty)
                    _VisitHistoryMap(
                      visits: visibleItems,
                      onVisitTap: _showDetails,
                    ),
                  if (!_showMap)
                    ...visibleItems.map(
                      (visit) => Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(FtTheme.cardRadius),
                          side: const BorderSide(color: FtTheme.border),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const CircleAvatar(
                                    backgroundColor: FtTheme.emeraldSoft,
                                    foregroundColor: FtTheme.emeraldDark,
                                    child: Icon(Icons.storefront_outlined),
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Text(
                                      visit.distributorName,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  _StatusPill(status: _visitStatus(visit)),
                                ],
                              ),
                              const SizedBox(height: 10),
                              const SizedBox(height: 8),
                              _VisitInfoLine(
                                icon: Icons.calendar_today_outlined,
                                text: _dateOnly(visit.checkIn),
                              ),
                              _VisitInfoLine(
                                icon: Icons.login_rounded,
                                text: 'Start · ${_formatClock(visit.checkIn)}',
                              ),
                              if (visit.checkOut != null)
                                _VisitInfoLine(
                                  icon: Icons.logout_rounded,
                                  text:
                                      'End · ${_formatClock(visit.checkOut!)}',
                                ),
                              _VisitInfoLine(
                                icon: Icons.place_outlined,
                                text: 'From ${_fromPlaceFor(visit)} → '
                                    'To ${_toPlaceFor(visit)}',
                              ),
                              if (visit.remarks.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  visit.remarks,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                              const Divider(height: 20),
                              Row(
                                children: [
                                  TextButton.icon(
                                    onPressed: () => _showDetails(visit),
                                    icon: const Icon(Icons.info_outline),
                                    label: const Text('Details'),
                                  ),
                                  const Spacer(),
                                  if (visit.isOpen &&
                                      !visit.id.startsWith('preview-'))
                                    FilledButton.tonalIcon(
                                      onPressed: () => _checkout(visit),
                                      icon: const Icon(Icons.logout),
                                      label: const Text('Check out'),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _VisitHistoryMap extends StatelessWidget {
  const _VisitHistoryMap({
    required this.visits,
    required this.onVisitTap,
  });

  final List<VisitItem> visits;
  final ValueChanged<VisitItem> onVisitTap;

  @override
  Widget build(BuildContext context) {
    final plottedVisits = visits
        .map((visit) => (visit: visit, point: _visitPoint(visit)))
        .where((entry) => entry.point != null)
        .toList();
    if (plottedVisits.isEmpty) {
      return const _EmptyCard(
        icon: Icons.location_off_outlined,
        title: 'No visit GPS points',
        message: 'Map view needs saved visit coordinates. Open a visit for '
            'its location details or return to the list.',
      );
    }

    final points = plottedVisits.map((entry) => entry.point!).toList();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 360,
        child: Stack(
          children: [
            FlutterMap(
              options: MapOptions(
                initialCenter: points.first,
                initialZoom: 13,
                initialCameraFit: points.length > 1
                    ? CameraFit.bounds(
                        bounds: LatLngBounds.fromPoints(points),
                        padding: const EdgeInsets.all(48),
                      )
                    : null,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'app.fieldtrack.employee',
                ),
                MarkerLayer(
                  markers: plottedVisits.map((entry) {
                    final visit = entry.visit;
                    return Marker(
                      point: entry.point!,
                      width: 48,
                      height: 48,
                      child: GestureDetector(
                        onTap: () => onVisitTap(visit),
                        child: Tooltip(
                          message: visit.distributorName,
                          child: Icon(
                            Icons.location_on_rounded,
                            color: switch (_visitStatusFor(visit)) {
                              'upcoming' => const Color(0xFFB45309),
                              'in_progress' => const Color(0xFF15803D),
                              _ => const Color(0xFF2563EB),
                            },
                            size: 38,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
            Positioned(
              right: 8,
              bottom: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  child: Text(
                    '© OpenStreetMap contributors',
                    style: TextStyle(fontSize: 10, color: Colors.black87),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

List<VisitItem> _previewVisitExamples() {
  final now = DateTime.now();
  final completedStart = DateTime(now.year, now.month, now.day, 9, 6);
  final completedEnd = completedStart.add(const Duration(hours: 1, minutes: 6));
  final upcomingStart = now.add(const Duration(hours: 1));
  return [
    VisitItem(
      id: 'preview-completed',
      distributorId: 'preview-customer-metro',
      distributorName: 'Metro Retail',
      attendanceId: 'preview-attendance',
      checkIn: completedStart.toIso8601String(),
      checkOut: completedEnd.toIso8601String(),
      fromPlaceName: 'Indiranagar',
      fromPlaceAddress: 'Indiranagar, Bengaluru',
      fromPlaceLatitude: 12.9716,
      fromPlaceLongitude: 77.5946,
      toPlaceName: 'Metro Retail',
      toPlaceAddress: '100 Feet Road, Bengaluru',
      toPlaceLatitude: 12.9784,
      toPlaceLongitude: 77.6408,
      remarks: 'Preview visit · product walkthrough completed.',
    ),
    VisitItem(
      id: 'preview-upcoming',
      distributorId: 'preview-customer-nova',
      distributorName: 'Nova Traders',
      attendanceId: 'preview-attendance',
      checkIn: upcomingStart.toIso8601String(),
      fromPlaceName: 'Whitefield',
      fromPlaceAddress: 'Whitefield, Bengaluru',
      fromPlaceLatitude: 12.9698,
      fromPlaceLongitude: 77.7499,
      toPlaceName: 'Nova Traders',
      toPlaceAddress: 'ITPL Main Road, Bengaluru',
      toPlaceLatitude: 12.9865,
      toPlaceLongitude: 77.7362,
      remarks: 'Preview visit · scheduled customer meeting.',
    ),
  ];
}

String _visitStatusFor(VisitItem visit) {
  final checkIn = DateTime.tryParse(visit.checkIn)?.toLocal();
  if (visit.id == 'preview-upcoming' ||
      (checkIn != null && checkIn.isAfter(DateTime.now()))) {
    return 'upcoming';
  }
  if (visit.isOpen) return 'in_progress';
  return 'completed';
}

String _visitStatusText(VisitItem visit) => switch (_visitStatusFor(visit)) {
      'in_progress' => 'In progress',
      'upcoming' => 'Upcoming',
      _ => 'Completed',
    };

LatLng? _visitPoint(VisitItem visit) {
  final candidates = [
    (visit.toPlaceLatitude, visit.toPlaceLongitude),
    (visit.checkInLat, visit.checkInLng),
    (visit.checkOutLat, visit.checkOutLng),
  ];
  for (final (latitude, longitude) in candidates) {
    if (latitude == null ||
        longitude == null ||
        !latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      continue;
    }
    return LatLng(latitude, longitude);
  }
  return null;
}

class _VisitDetailsPage extends StatelessWidget {
  const _VisitDetailsPage({
    required this.visit,
    this.customer,
    this.preview = false,
    this.onOpenProfile,
  });

  final VisitItem visit;
  final DistributorItem? customer;
  final bool preview;
  final VoidCallback? onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final savedToPlace = visit.toPlaceName.trim();
    final fromPlace = visit.fromPlaceName.trim().isEmpty
        ? visit.checkInLat != null && visit.checkInLng != null
            ? 'Starting location (GPS)'
            : 'Starting location'
        : visit.fromPlaceName.trim();
    final toPlace = savedToPlace.isNotEmpty
        ? savedToPlace
        : visit.toPlaceAddress.trim().isNotEmpty
            ? visit.toPlaceAddress.trim()
            : customer?.address.trim().isNotEmpty == true
                ? customer!.address.trim()
                : customer?.city.trim().isNotEmpty == true
                    ? customer!.city.trim()
                    : visit.distributorName;
    final fromLatitude = visit.fromPlaceLatitude ?? visit.checkInLat;
    final fromLongitude = visit.fromPlaceLongitude ?? visit.checkInLng;
    final from = fromLatitude == null || fromLongitude == null
        ? null
        : LatLng(fromLatitude, fromLongitude);
    final to = visit.toPlaceLatitude != null && visit.toPlaceLongitude != null
        ? LatLng(visit.toPlaceLatitude!, visit.toPlaceLongitude!)
        : customer?.latitude != null && customer?.longitude != null
            ? LatLng(customer!.latitude!, customer!.longitude!)
            : null;
    final savedCustomerLocation =
        customer?.latitude != null && customer?.longitude != null
            ? LatLng(customer!.latitude!, customer!.longitude!)
            : null;
    final distanceMeters = from == null || to == null
        ? null
        : FtGeo.distanceMeters(
            from.latitude,
            from.longitude,
            to.latitude,
            to.longitude,
          );
    return Scaffold(
      backgroundColor: FtTheme.slate50,
      appBar: AppBar(
        title: const Text('Visit details'),
        actions: [
          if (onOpenProfile != null)
            FtProfileMenuButton(
              displayName: FtSupabase.user?.email ?? 'Employee',
              onOpenProfile: onOpenProfile!,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (preview)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: FtStatusChip(
                label: 'PREVIEW EXAMPLE · NOT SAVED',
                ok: false,
              ),
            ),
          _ModuleSummary(
            icon: Icons.storefront_outlined,
            title: visit.distributorName,
            subtitle: _visitStatusText(visit),
            color: FtTheme.emerald,
          ),
          const SizedBox(height: 12),
          FtCard(
            child: Column(
              children: [
                _DetailRow('Customer', visit.distributorName),
                _DetailRow('From place', fromPlace),
                _DetailRow('To place', toPlace),
                if (customer?.mobile.isNotEmpty == true)
                  _DetailRow('Customer phone', customer!.mobile),
                if (visit.toPlaceAddress.isNotEmpty)
                  _DetailRow('To address', visit.toPlaceAddress)
                else if (customer?.address.isNotEmpty == true)
                  _DetailRow(
                    'To address',
                    [
                      customer!.address,
                      customer!.city,
                    ].where((part) => part.trim().isNotEmpty).join(', '),
                  ),
                _DetailRow('Visit date', _dateOnly(visit.checkIn)),
                _DetailRow('Start time', _formatClock(visit.checkIn)),
                if (visit.checkOut != null)
                  _DetailRow('End time', _formatClock(visit.checkOut!)),
                _DetailRow('Status', _visitStatusText(visit)),
                if (visit.checkOut != null)
                  _DetailRow(
                    'Duration',
                    _visitDuration(visit.checkIn, visit.checkOut!),
                  ),
                if (visit.feedback != null)
                  _DetailRow('Feedback', _titleCase(visit.feedback!)),
                if (visit.remarks.isNotEmpty)
                  _DetailRow('Visit notes', visit.remarks),
                if (visit.sitePhotoPath?.isNotEmpty == true)
                  _DetailRow('Photo file', visit.sitePhotoPath!),
              ],
            ),
          ),
          if (visit.sitePhotoPath?.isNotEmpty == true) ...[
            const SizedBox(height: 12),
            _VisitPhotoPreview(path: visit.sitePhotoPath!),
          ],
          const SizedBox(height: 12),
          FtCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('From / To locations',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                if (from != null)
                  _DetailRow(
                    'From · $fromPlace',
                    '${from.latitude.toStringAsFixed(5)}, '
                        '${from.longitude.toStringAsFixed(5)}',
                  ),
                if (visit.fromPlaceAddress.isNotEmpty)
                  _DetailRow('From address', visit.fromPlaceAddress),
                if (visit.checkInLat != null && visit.checkInLng != null)
                  _DetailRow(
                    'Actual check-in GPS',
                    '${visit.checkInLat!.toStringAsFixed(5)}, '
                        '${visit.checkInLng!.toStringAsFixed(5)}',
                  ),
                if (to != null)
                  _DetailRow(
                    'To · $toPlace selected pin',
                    '${to.latitude.toStringAsFixed(5)}, '
                        '${to.longitude.toStringAsFixed(5)}',
                  ),
                if (savedCustomerLocation != null &&
                    savedCustomerLocation != to)
                  _DetailRow(
                    'Customer geofence pin',
                    '${savedCustomerLocation.latitude.toStringAsFixed(5)}, '
                        '${savedCustomerLocation.longitude.toStringAsFixed(5)}',
                  ),
                if (distanceMeters != null)
                  _DetailRow(
                    'Direct distance',
                    distanceMeters < 1000
                        ? '${distanceMeters.round()} m'
                        : '${(distanceMeters / 1000).toStringAsFixed(2)} km',
                  ),
                if (visit.checkOutLat != null && visit.checkOutLng != null)
                  _DetailRow(
                    'End location',
                    '${visit.checkOutLat!.toStringAsFixed(5)}, '
                        '${visit.checkOutLng!.toStringAsFixed(5)}',
                  ),
              ],
            ),
          ),
          if (from != null || to != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 280,
              child: VisitRouteMap(
                center: to ?? from!,
                from: from,
                to: to,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _VisitInfoLine extends StatelessWidget {
  const _VisitInfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Row(
          children: [
            Icon(icon, size: 15, color: const Color(0xFF64748B)),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(color: Color(0xFF475569), fontSize: 12),
              ),
            ),
          ],
        ),
      );
}

class _VisitPhotoPreview extends StatefulWidget {
  const _VisitPhotoPreview({required this.path});

  final String path;

  @override
  State<_VisitPhotoPreview> createState() => _VisitPhotoPreviewState();
}

class _VisitPhotoPreviewState extends State<_VisitPhotoPreview> {
  String? _url;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final url = await FtSupabase.client.storage
          .from('fieldtrack-attachments')
          .createSignedUrl(widget.path, 300);
      if (mounted) setState(() => _url = url);
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not load visit photo: $error');
      }
    }
  }

  @override
  Widget build(BuildContext context) => FtCard(
        child: _url == null
            ? _error == null
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ),
                  )
                : Text(_error!, style: const TextStyle(color: Colors.red))
            : ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  _url!,
                  width: double.infinity,
                  height: 240,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Text(
                    'Could not display the visit photo.',
                    style: TextStyle(color: FtTheme.slate700),
                  ),
                ),
              ),
      );
}

class LeavePage extends StatefulWidget {
  const LeavePage({super.key, this.onOpenProfile});

  final VoidCallback? onOpenProfile;

  @override
  State<LeavePage> createState() => _LeavePageState();
}

class _LeavePageState extends State<LeavePage> {
  List<LeaveItem> _items = [];
  String? _error;
  bool _loading = true;
  bool _showBalance = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final r = await LeaveRepository().listMine();
    if (!mounted) return;
    r.when(
      ok: (list) => setState(() {
        _items = list;
        _loading = false;
        _error = null;
      }),
      err: (m) => setState(() {
        _error = m;
        _loading = false;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final preview = !_loading && _items.isEmpty && _error == null;
    final source = preview ? _previewLeaveRequest : _items;
    final pending = source.where((item) => item.status == 'pending').length;
    final approved = source.where((item) => item.status == 'approved').length;
    final approvedDays = _items
        .where((item) => item.status == 'approved')
        .fold<int>(0, (total, item) => total + _leaveDays(item));
    return Scaffold(
      backgroundColor: FtTheme.slate50,
      appBar: AppBar(
        title: const Text('Leave'),
        actions: [
          if (widget.onOpenProfile != null)
            FtProfileMenuButton(
              displayName: FtSupabase.user?.email ?? 'Employee',
              onOpenProfile: widget.onOpenProfile!,
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final ok = await Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (_) =>
                  CreateLeavePage(onOpenProfile: widget.onOpenProfile),
            ),
          );
          if (ok == true) _load();
        },
        icon: const Icon(Icons.add),
        label: const Text('Request leave'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                children: [
                  _ModuleSummary(
                    icon: Icons.beach_access_rounded,
                    title: 'Leave requests',
                    subtitle: '$pending pending · $approved approved',
                    color: FtTheme.emerald,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 66,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        const _LeaveSummaryCard(
                          label: 'Total leave',
                          value: '—',
                        ),
                        const _LeaveSummaryCard(
                          label: 'Available',
                          value: '—',
                        ),
                        _LeaveSummaryCard(
                          label: 'Used',
                          value: '$approvedDays days',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: false,
                        icon: Icon(Icons.list_alt_outlined),
                        label: Text('My Requests'),
                      ),
                      ButtonSegment(
                        value: true,
                        icon: Icon(Icons.account_balance_wallet_outlined),
                        label: Text('Leave Balance'),
                      ),
                    ],
                    selected: {_showBalance},
                    onSelectionChanged: (selection) =>
                        setState(() => _showBalance = selection.first),
                  ),
                  const SizedBox(height: 12),
                  if (preview && !_showBalance)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: FtStatusChip(
                        label: 'PREVIEW EXAMPLE · NOT SAVED',
                        ok: false,
                      ),
                    ),
                  if (_error != null) _ErrorCard(message: _error!),
                  if (_showBalance)
                    FtCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Leave balance',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'The current account does not provide an annual '
                            'leave allowance, so total and available days '
                            'cannot be calculated.',
                            style: TextStyle(color: FtTheme.slate700),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Approved leave recorded: $approvedDays days',
                            style: const TextStyle(
                              color: FtTheme.emeraldDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (source.isEmpty && _error == null)
                    const _EmptyCard(
                      icon: Icons.event_busy_outlined,
                      title: 'No leave history',
                      message:
                          'Submit a leave request to see its application status here.',
                    ),
                  if (!_showBalance)
                    ...source.map(
                      (leave) => Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(FtTheme.cardRadius),
                          side: const BorderSide(color: FtTheme.border),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const CircleAvatar(
                                    backgroundColor: FtTheme.emeraldSoft,
                                    foregroundColor: FtTheme.emeraldDark,
                                    child: Icon(Icons.event_available),
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Text(
                                      _titleCase(leave.leaveType),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                  _StatusPill(status: leave.status),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                '${leave.startDate}  →  ${leave.endDate}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                              if (leave.reason.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(leave.reason,
                                    style: const TextStyle(
                                        color: FtTheme.slate700)),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _LeaveSummaryCard extends StatelessWidget {
  const _LeaveSummaryCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
        width: 122,
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: FtTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: FtTheme.slate700,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                color: FtTheme.slate900,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      );
}

int _leaveDays(LeaveItem leave) {
  final start = DateTime.tryParse(leave.startDate);
  final end = DateTime.tryParse(leave.endDate);
  if (start == null || end == null || end.isBefore(start)) return 0;
  return end.difference(start).inDays + 1;
}

final _previewLeaveRequest = [
  LeaveItem(
    id: 'preview-leave-request',
    leaveType: 'Personal leave',
    startDate: '2026-12-18',
    endDate: '2026-12-18',
    reason: 'Preview example only',
    status: 'pending',
  ),
];

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  List<ReportItem> _items = [];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final r = await ReportsRepository().listMine();
    if (!mounted) return;
    r.when(
      ok: (list) => setState(() {
        _items = list;
        _loading = false;
        _error = null;
      }),
      err: (m) => setState(() {
        _error = m;
        _loading = false;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final latest = _items.isEmpty ? null : _items.first.createdAt;
    return Scaffold(
      backgroundColor: FtTheme.slate50,
      appBar: AppBar(title: const Text('Work reports')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final ok = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => const CreateReportPage()),
          );
          if (ok == true) _load();
        },
        icon: const Icon(Icons.add),
        label: const Text('New report'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                children: [
                  _ModuleSummary(
                    icon: Icons.analytics_outlined,
                    title: 'Work reports',
                    subtitle: _items.isEmpty
                        ? 'No reports have been filed yet'
                        : '${_items.length} saved · latest ${_dateOnly(latest!)}',
                    color: const Color(0xFF2563EB),
                  ),
                  const SizedBox(height: 12),
                  if (_error != null) _ErrorCard(message: _error!),
                  if (_items.isEmpty && _error == null)
                    const _EmptyCard(
                      icon: Icons.description_outlined,
                      title: 'No reports yet',
                      message:
                          'Work reports you submit will be saved here for review.',
                    ),
                  ..._items.map(
                    (report) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(FtTheme.cardRadius),
                        side: const BorderSide(color: FtTheme.border),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.article_outlined,
                                    color: Color(0xFF2563EB)),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    report.title,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              report.summary,
                              maxLines: 5,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _dateOnly(report.createdAt),
                              style: const TextStyle(
                                  fontSize: 12, color: FtTheme.slate700),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class AttendanceHistoryPage extends StatefulWidget {
  const AttendanceHistoryPage({super.key, this.onOpenProfile});

  final VoidCallback? onOpenProfile;

  @override
  State<AttendanceHistoryPage> createState() => _AttendanceHistoryPageState();
}

class _AttendanceHistoryPageState extends State<AttendanceHistoryPage> {
  List<DailyAttendance> _items = [];
  List<VisitItem> _selectedVisits = [];
  String? _error;
  String? _visitsError;
  String? _visitsAttendanceId;
  bool _loading = true;
  bool _visitsLoading = false;
  late final DateTime _today;
  late DateTime _selectedDate;
  late final PageController _monthController;

  List<DateTime> get _months => List.generate(
        12,
        (index) => DateTime(_today.year, _today.month - 5 + index, 1),
      );

  @override
  void initState() {
    super.initState();
    _today = DateTime.parse(AttendanceRepository.todayWorkDate());
    _selectedDate = _today;
    _monthController = PageController(initialPage: 5);
    _load();
  }

  @override
  void dispose() {
    _monthController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final r = await AttendanceRepository().history(limit: 400);
    if (!mounted) return;
    r.when(
      ok: (list) => setState(() {
        _items = list;
        _loading = false;
      }),
      err: (m) => setState(() {
        _error = m;
        _loading = false;
      }),
    );
    await _loadVisitsForSelectedDate(force: true);
  }

  Future<void> _loadVisitsForSelectedDate({bool force = false}) async {
    final selectedKey = _workDateKey(_selectedDate);
    final record = _items.cast<DailyAttendance?>().firstWhere(
          (item) => item?.workDate == selectedKey,
          orElse: () => null,
        );
    final attendanceId = record?.id;
    if (!force && attendanceId == _visitsAttendanceId && !_visitsLoading) {
      return;
    }
    if (attendanceId == null) {
      setState(() {
        _visitsAttendanceId = null;
        _selectedVisits = [];
        _visitsError = null;
        _visitsLoading = false;
      });
      return;
    }
    setState(() {
      _visitsAttendanceId = attendanceId;
      _selectedVisits = [];
      _visitsError = null;
      _visitsLoading = true;
    });
    final result = await VisitsRepository().listForAttendance(attendanceId);
    if (!mounted || _visitsAttendanceId != attendanceId) return;
    result.when(
      ok: (visits) => setState(() {
        _selectedVisits = visits;
        _visitsLoading = false;
      }),
      err: (message) => setState(() {
        _visitsError = message;
        _visitsLoading = false;
      }),
    );
  }

  Future<void> _selectDate(DateTime date) async {
    setState(() => _selectedDate = date);
    await _loadVisitsForSelectedDate();
  }

  @override
  Widget build(BuildContext context) {
    final selectedKey = _workDateKey(_selectedDate);
    final selectedRecord = _items.cast<DailyAttendance?>().firstWhere(
          (item) => item?.workDate == selectedKey,
          orElse: () => null,
        );
    final monthIndex = _months.indexWhere(
      (month) =>
          month.year == _selectedDate.year &&
          month.month == _selectedDate.month,
    );
    final weekStart = _startOfWeek(_selectedDate);
    final weekEnd = weekStart.add(const Duration(days: 6));
    final weekLabel = _weekRangeLabel(weekStart, weekEnd);
    final weekTitle =
        _weekContainsDate(_today, weekStart) ? 'This Week' : 'Week';
    return Scaffold(
      backgroundColor: FtTheme.slate50,
      appBar: AppBar(
        title: const Text('Attendance'),
        actions: [
          if (widget.onOpenProfile != null)
            FtProfileMenuButton(
              displayName: FtSupabase.user?.email ?? 'Employee',
              onOpenProfile: widget.onOpenProfile!,
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  FtCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$weekTitle ($weekLabel)',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Select a day to view its saved attendance details.',
                          style: TextStyle(color: FtTheme.slate700),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 77,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: 7,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 7),
                            itemBuilder: (context, index) {
                              final date = weekStart.add(Duration(days: index));
                              final key = _workDateKey(date);
                              final record =
                                  _items.cast<DailyAttendance?>().firstWhere(
                                        (item) => item?.workDate == key,
                                        orElse: () => null,
                                      );
                              final selected =
                                  _workDateKey(_selectedDate) == key;
                              return Material(
                                color: selected
                                    ? FtTheme.emeraldSoft
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(13),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(13),
                                  onTap: () => _selectDate(date),
                                  child: Container(
                                    width: 58,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                      horizontal: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(13),
                                      border: Border.all(
                                        color: selected
                                            ? FtTheme.emerald
                                            : FtTheme.border,
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          _weekdayLabel(date.weekday),
                                          style: const TextStyle(
                                            color: FtTheme.slate700,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          '${date.day}',
                                          style: TextStyle(
                                            color: selected
                                                ? FtTheme.emeraldDark
                                                : FtTheme.slate900,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 16,
                                          ),
                                        ),
                                        Icon(
                                          record?.isPresent == true
                                              ? Icons.check_circle_rounded
                                              : Icons.circle_outlined,
                                          size: 12,
                                          color: record?.isPresent == true
                                              ? FtTheme.success
                                              : FtTheme.slate700,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const FtCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '12-month attendance overview',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Swipe between months. Swipe right for future months '
                          'and left for previous months.',
                          style: TextStyle(color: FtTheme.slate700),
                        ),
                        SizedBox(height: 14),
                        Wrap(
                          spacing: 16,
                          runSpacing: 8,
                          children: [
                            _CalendarLegend(
                              color: Color(0xFF16A34A),
                              label: 'Present',
                            ),
                            _CalendarLegend(
                              color: Color(0xFFDC2626),
                              label: 'Absent',
                            ),
                            _CalendarLegend(
                              color: Colors.transparent,
                              label: 'Holiday / no record',
                              outlined: true,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_error != null)
                    _CalendarError(message: _error!, onRetry: _load)
                  else ...[
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Previous month',
                          onPressed: monthIndex <= 0
                              ? null
                              : () => _monthController.previousPage(
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOut,
                                  ),
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        Expanded(
                          child: Text(
                            '${_monthLabel(_selectedDate.month)} ${_selectedDate.year}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: FtTheme.slate900,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Next month',
                          onPressed: monthIndex >= _months.length - 1
                              ? null
                              : () => _monthController.nextPage(
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOut,
                                  ),
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ],
                    ),
                    SizedBox(
                      height: 350,
                      child: PageView.builder(
                        controller: _monthController,
                        itemCount: _months.length,
                        onPageChanged: (index) {
                          final month = _months[index];
                          _selectDate(
                            month.year == _today.year &&
                                    month.month == _today.month
                                ? _today
                                : month,
                          );
                        },
                        itemBuilder: (context, index) => _AttendanceMonthCard(
                          monthStart: _months[index],
                          currentDate: _today,
                          selectedDate: _selectedDate,
                          records: _items,
                          onDateSelected: _selectDate,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _AttendanceDayDetails(
                      date: _selectedDate,
                      record: selectedRecord,
                      visits: _selectedVisits,
                      visitsLoading: _visitsLoading,
                      visitsError: _visitsError,
                    ),
                    if (monthIndex == 5)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Current month',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF2563EB),
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    const Text(
                      'Daily times and working hours are shown from saved attendance records.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: FtTheme.slate700, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _CalendarLegend extends StatelessWidget {
  const _CalendarLegend({
    required this.color,
    required this.label,
    this.outlined = false,
  });

  final Color color;
  final String label;
  final bool outlined;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: outlined ? Border.all(color: Colors.black26) : null,
            ),
          ),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      );
}

class _AttendanceDayDetails extends StatelessWidget {
  const _AttendanceDayDetails({
    required this.date,
    required this.record,
    required this.visits,
    required this.visitsLoading,
    required this.visitsError,
  });

  final DateTime date;
  final DailyAttendance? record;
  final List<VisitItem> visits;
  final bool visitsLoading;
  final String? visitsError;

  @override
  Widget build(BuildContext context) {
    final checkIn = record?.checkIn;
    final checkOut = record?.checkOut;
    final start = checkIn == null ? null : DateTime.tryParse(checkIn);
    final end = checkOut == null ? null : DateTime.tryParse(checkOut);
    final now = DateTime.now();
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;
    final endTime = end ?? (isToday ? now : null);
    final duration =
        start == null || endTime == null ? null : endTime.difference(start);
    final hours = duration == null || duration.isNegative
        ? '—'
        : '${duration.inHours}h ${duration.inMinutes % 60}m';
    final dateKey = _workDateKey(date);
    final status = record?.status;

    return FtCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _dateOnly(dateKey),
            style: const TextStyle(
              color: FtTheme.slate900,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          _DetailRow(
            'Attendance',
            status == null ? 'No record' : _titleCase(status),
          ),
          _DetailRow(
            'Check in',
            checkIn == null ? '—' : _formatClock(checkIn),
          ),
          _DetailRow(
            'Check out',
            checkOut == null ? '—' : _formatClock(checkOut),
          ),
          _DetailRow('Working hours', hours),
          const Divider(height: 24),
          Text(
            'Customer visits · ${visits.length}',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          if (visitsLoading)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (visitsError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                visitsError!,
                style: const TextStyle(color: Colors.red),
              ),
            )
          else if (visits.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'No customer visits recorded for this attendance.',
                style: TextStyle(color: FtTheme.slate700),
              ),
            )
          else
            ...visits.map(
              (visit) => Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      visit.distributorName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '${visit.fromPlaceName.trim().isEmpty ? 'Starting location' : visit.fromPlaceName.trim()} '
                      '→ ${visit.toPlaceName.trim().isEmpty ? visit.distributorName : visit.toPlaceName.trim()}',
                      style: const TextStyle(
                        color: FtTheme.slate700,
                        fontSize: 12,
                      ),
                    ),
                    _VisitInfoLine(
                      icon: Icons.login_rounded,
                      text: 'Start · ${_formatClock(visit.checkIn)}',
                    ),
                    if (visit.checkOut != null)
                      _VisitInfoLine(
                        icon: Icons.logout_rounded,
                        text: 'End · ${_formatClock(visit.checkOut!)}',
                      ),
                    if (visit.remarks.isNotEmpty)
                      Text('Notes · ${visit.remarks}'),
                    if (visit.sitePhotoPath?.isNotEmpty == true)
                      _VisitPhotoPreview(path: visit.sitePhotoPath!),
                    if (visit != visits.last) const Divider(height: 18),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CalendarError extends StatelessWidget {
  const _CalendarError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => FtCard(
        child: Column(
          children: [
            Text(message, textAlign: TextAlign.center),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
}

class _AttendanceMonthCard extends StatelessWidget {
  const _AttendanceMonthCard({
    required this.monthStart,
    required this.currentDate,
    required this.selectedDate,
    required this.records,
    required this.onDateSelected,
  });

  final DateTime monthStart;
  final DateTime currentDate;
  final DateTime selectedDate;
  final List<DailyAttendance> records;
  final ValueChanged<DateTime> onDateSelected;

  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const _weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final year = monthStart.year;
    final month = monthStart.month;
    final isCurrentMonth =
        currentDate.year == year && currentDate.month == month;
    final firstWeekday = DateTime(year, month, 1).weekday - 1;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final recordsByDay = <String, DailyAttendance>{
      for (final record in records) record.workDate: record,
    };

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: isCurrentMonth ? const Color(0xFFF0F7FF) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(FtTheme.cardRadius),
        side: BorderSide(
          color: isCurrentMonth ? const Color(0xFF3B82F6) : FtTheme.border,
          width: isCurrentMonth ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    year == currentDate.year
                        ? _months[month - 1]
                        : '${_months[month - 1]} $year',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (isCurrentMonth)
                  const Text(
                    'CURRENT',
                    style: TextStyle(
                      color: Color(0xFF2563EB),
                      fontSize: 9,
                      letterSpacing: .7,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Expanded(
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                itemCount: 7 + firstWeekday + daysInMonth,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  childAspectRatio: 1.05,
                ),
                itemBuilder: (context, index) {
                  if (index < 7) {
                    return Center(
                      child: Text(
                        _weekdays[index],
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.black45,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    );
                  }
                  final dayIndex = index - 7 - firstWeekday;
                  if (dayIndex < 0 || dayIndex >= daysInMonth) {
                    return const SizedBox.shrink();
                  }
                  final day = dayIndex + 1;
                  final dateKey =
                      '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
                  final record = recordsByDay[dateKey];
                  final status = record?.status.toLowerCase();
                  final isToday = currentDate.year == year &&
                      currentDate.month == month &&
                      currentDate.day == day;
                  final isSelected = selectedDate.year == year &&
                      selectedDate.month == month &&
                      selectedDate.day == day;
                  final dotColor = status == 'present'
                      ? const Color(0xFF16A34A)
                      : status == 'absent'
                          ? const Color(0xFFDC2626)
                          : null;
                  return Tooltip(
                    message: dotColor == null ? dateKey : '$dateKey · $status',
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => onDateSelected(DateTime(year, month, day)),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 27,
                            height: 27,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isToday
                                  ? const Color(0xFF1D4ED8)
                                  : Colors.transparent,
                              shape: BoxShape.circle,
                              border: isSelected && !isToday
                                  ? Border.all(
                                      color: const Color(0xFF1D4ED8),
                                      width: 1.5,
                                    )
                                  : null,
                            ),
                            child: Text(
                              '$day',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: isToday || isSelected
                                    ? FontWeight.w900
                                    : FontWeight.w500,
                                color:
                                    isToday ? Colors.white : FtTheme.slate900,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: dotColor ?? Colors.transparent,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModuleSummary extends StatelessWidget {
  const _ModuleSummary({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) => FtCard(
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: color, size: 25),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: FtTheme.slate900,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: FtTheme.slate700),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
        color: const Color(0xFFFFF7ED),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FtTheme.cardRadius),
          side: const BorderSide(color: Color(0xFFFED7AA)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.error_outline, color: Color(0xFFC2410C)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(color: Color(0xFF9A3412)),
                ),
              ),
            ],
          ),
        ),
      );
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => FtCard(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
        child: Column(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: FtTheme.emeraldSoft,
                borderRadius: BorderRadius.circular(FtTheme.cardRadius),
              ),
              child: Icon(icon, size: 29, color: FtTheme.emeraldDark),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: FtTheme.slate900,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: FtTheme.slate700, height: 1.4),
            ),
          ],
        ),
      );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final color = switch (normalized) {
      'approved' || 'accepted' || 'completed' => const Color(0xFF15803D),
      'rejected' => const Color(0xFFB91C1C),
      'open' ||
      'pending' ||
      'in_progress' ||
      'upcoming' =>
        const Color(0xFFB45309),
      'sent' => const Color(0xFF1D4ED8),
      _ => const Color(0xFF6B7280),
    };
    final label =
        normalized == 'in_progress' ? 'In progress' : _titleCase(normalized);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: MediaQuery.sizeOf(context).width < 380 ? 88 : 108,
              child: Text(
                label,
                style: const TextStyle(
                  color: FtTheme.slate700,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(child: Text(value)),
          ],
        ),
      );
}

IconData _expenseIcon(String category) {
  switch (category.toLowerCase()) {
    case 'travel':
      return Icons.directions_car_outlined;
    case 'fuel':
      return Icons.local_gas_station_outlined;
    case 'food':
      return Icons.restaurant_outlined;
    case 'parking':
      return Icons.local_parking_outlined;
    case 'toll':
      return Icons.toll_outlined;
    default:
      return Icons.receipt_long_outlined;
  }
}

String _titleCase(String value) => value
    .replaceAll('_', ' ')
    .split(' ')
    .map(
      (part) => part.isEmpty
          ? part
          : '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}',
    )
    .join(' ');

String _dateOnly(String value) {
  final parsed = DateTime.tryParse(value);
  if (parsed == null) return value;
  final local = parsed.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/'
      '${local.month.toString().padLeft(2, '0')}/${local.year}';
}

String _workDateKey(DateTime date) => '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

DateTime _startOfWeek(DateTime date) => DateTime(
      date.year,
      date.month,
      date.day - ((date.weekday + 6) % 7),
    );

bool _weekContainsDate(DateTime date, DateTime weekStart) {
  final day = DateTime(date.year, date.month, date.day);
  return !day.isBefore(weekStart) &&
      day.isBefore(weekStart.add(const Duration(days: 7)));
}

String _weekRangeLabel(DateTime start, DateTime end) {
  if (start.month == end.month) {
    return '${start.day}-${end.day} ${_monthLabel(end.month)}';
  }
  return '${start.day} ${_monthLabel(start.month)} - '
      '${end.day} ${_monthLabel(end.month)}';
}

String _weekdayLabel(int weekday) => const [
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun',
    ][weekday - 1];

String _monthLabel(int month) => const [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ][month - 1];

String _formatClock(String value) {
  final parsed = DateTime.tryParse(value);
  if (parsed == null) return value;
  final local = parsed.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final period = local.hour < 12 ? 'AM' : 'PM';
  return '$hour:$minute $period';
}

String _visitDuration(String start, String end) {
  final startTime = DateTime.tryParse(start);
  final endTime = DateTime.tryParse(end);
  if (startTime == null || endTime == null) return 'Unavailable';
  final duration = endTime.difference(startTime);
  if (duration.isNegative) return 'Unavailable';
  final hours = duration.inHours;
  final minutes = duration.inMinutes % 60;
  return hours > 0 ? '${hours}h ${minutes}m' : '${minutes}m';
}
