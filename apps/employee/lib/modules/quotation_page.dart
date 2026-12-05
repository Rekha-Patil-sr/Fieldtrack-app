import 'package:flutter/material.dart';
import 'package:ft_supabase/ft_supabase.dart';
import 'package:ft_ui/ft_ui.dart';

List<QuotationItem> filterQuotations(
  List<QuotationItem> quotations, {
  String query = '',
  String status = 'all',
}) {
  final normalizedQuery = query.trim().toLowerCase();
  final normalizedStatus = status.toLowerCase();
  return quotations.where((quotation) {
    final matchesQuery = normalizedQuery.isEmpty ||
        quotation.customerName.toLowerCase().contains(normalizedQuery) ||
        quotation.title.toLowerCase().contains(normalizedQuery);
    final matchesStatus = normalizedStatus == 'all' ||
        quotation.status.toLowerCase() == normalizedStatus;
    return matchesQuery && matchesStatus;
  }).toList();
}

class QuotationCreatorPage extends StatefulWidget {
  const QuotationCreatorPage({super.key, this.onOpenProfile});

  final VoidCallback? onOpenProfile;

  @override
  State<QuotationCreatorPage> createState() => _QuotationCreatorPageState();
}

class _QuotationCreatorPageState extends State<QuotationCreatorPage> {
  final _searchController = TextEditingController();
  bool _loading = true;
  String? _error;
  List<QuotationItem> _quotations = [];
  String _selectedStatus = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await QuotationsRepository().listMine();
    if (!mounted) return;
    result.when(
      ok: (quotations) => setState(() {
        _quotations = quotations;
        _loading = false;
      }),
      err: (message) => setState(() {
        _error = message;
        _loading = false;
      }),
    );
  }

  Future<void> _create() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            _QuotationEditorPage(onOpenProfile: widget.onOpenProfile),
      ),
    );
    if (saved == true) _load();
  }

  Future<void> _showDetails(
    QuotationItem quote, {
    required bool preview,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(quote.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (preview) ...[
              const FtStatusChip(label: 'PREVIEW ONLY', ok: false),
              const SizedBox(height: 10),
            ],
            Text('Customer · ${quote.customerName}'),
            Text('Status · ${_quotationStatusLabel(quote.status)}'),
            Text('Items · ${quote.lines.length}'),
            const SizedBox(height: 8),
            for (final line in quote.lines)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '${line.description} · ${line.quantity} × '
                  '₹${line.unitPrice.toStringAsFixed(2)}',
                ),
              ),
            const SizedBox(height: 10),
            Text(
              'Total · ₹${quote.total.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final preview = !_loading && _quotations.isEmpty;
    final source = preview ? _previewQuotations : _quotations;
    final visibleQuotations = filterQuotations(
      source,
      query: _searchController.text,
      status: _selectedStatus,
    );
    const statuses = [
      (id: 'all', label: 'All'),
      (id: 'draft', label: 'Draft'),
      (id: 'sent', label: 'Sent'),
      (id: 'accepted', label: 'Accepted'),
      (id: 'rejected', label: 'Rejected'),
    ];
    final counts = <String, int>{
      'all': source.length,
      for (final status in statuses.skip(1))
        status.id: source
            .where((quote) => quote.status.toLowerCase() == status.id)
            .length,
    };
    final total = source.fold<double>(0, (sum, quote) => sum + quote.total);
    return Scaffold(
      backgroundColor: FtTheme.slate50,
      appBar: AppBar(
        title: const Text('Quotations'),
        actions: [
          if (widget.onOpenProfile != null)
            FtProfileMenuButton(
              displayName: FtSupabase.user?.email ?? 'Employee',
              onOpenProfile: widget.onOpenProfile!,
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            SizedBox(
              height: 70,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: statuses.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final status = statuses[index];
                  return FtCountFilterCard(
                    label: status.label,
                    count: counts[status.id] ?? 0,
                    selected: _selectedStatus == status.id,
                    onTap: () => setState(() => _selectedStatus = status.id),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search quotations or customers',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _create,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Create'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (preview)
              const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: FtStatusChip(
                  label: 'PREVIEW EXAMPLES · NOT SAVED',
                  ok: false,
                ),
              ),
            if (_error != null) _LoadError(message: _error!, onRetry: _load),
            FtCard(
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: FtTheme.emeraldSoft,
                    foregroundColor: FtTheme.emeraldDark,
                    child: Icon(Icons.request_quote_outlined),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Your quotations',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${source.length} records · '
                          '₹${total.toStringAsFixed(2)} total',
                          style: const TextStyle(color: FtTheme.slate700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (visibleQuotations.isEmpty)
              const _NoMatchingQuotations()
            else
              ...visibleQuotations.map(
                (quote) => _QuotationCard(
                  quote: quote,
                  onDetails: () => _showDetails(quote, preview: preview),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

final _previewQuotations = <QuotationItem>[
  const QuotationItem(
    id: 'preview-quotation-metro',
    customerName: 'Metro Retail',
    title: 'Store launch supply',
    lines: [
      QuotationLine(
        description: 'Retail display units',
        quantity: 2,
        unitPrice: 120000,
      ),
    ],
    total: 240000,
    status: 'draft',
    createdAt: '2026-12-04T05:30:00Z',
  ),
  const QuotationItem(
    id: 'preview-quotation-nova',
    customerName: 'Nova Traders',
    title: 'Quarterly replenishment',
    lines: [
      QuotationLine(
        description: 'Starter inventory',
        quantity: 3,
        unitPrice: 25000,
      ),
    ],
    total: 75000,
    status: 'sent',
    createdAt: '2026-12-03T07:15:00Z',
  ),
];

String _quotationStatusLabel(String status) => switch (status.toLowerCase()) {
      'draft' => 'Draft',
      'sent' => 'Sent',
      'accepted' => 'Accepted',
      'rejected' => 'Rejected',
      _ => status.isEmpty
          ? 'Unknown'
          : '${status[0].toUpperCase()}${status.substring(1)}',
    };

class _NoMatchingQuotations extends StatelessWidget {
  const _NoMatchingQuotations();

  @override
  Widget build(BuildContext context) => const FtCard(
        child: Column(
          children: [
            Icon(Icons.search_off_rounded, color: FtTheme.slate700, size: 30),
            SizedBox(height: 8),
            Text(
              'No quotations match these filters',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 4),
            Text(
              'Try another search or quotation status.',
              textAlign: TextAlign.center,
              style: TextStyle(color: FtTheme.slate700),
            ),
          ],
        ),
      );
}

class _QuotationCard extends StatelessWidget {
  const _QuotationCard({
    required this.quote,
    required this.onDetails,
  });

  final QuotationItem quote;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final created = DateTime.parse(quote.createdAt).toLocal();
    final date =
        '${created.day.toString().padLeft(2, '0')}/${created.month.toString().padLeft(2, '0')}/${created.year}';
    return Card(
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
                Expanded(
                  child: Text(
                    quote.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                _StatusPill(status: quote.status),
                PopupMenuButton<String>(
                  tooltip: 'Quotation actions',
                  onSelected: (value) {
                    if (value == 'details') onDetails();
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'details',
                      child: Text('View details'),
                    ),
                  ],
                  icon: const Icon(Icons.more_vert_rounded),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              quote.customerName,
              style: const TextStyle(color: FtTheme.slate700),
            ),
            const Divider(height: 22),
            Row(
              children: [
                Icon(Icons.inventory_2_outlined,
                    size: 17, color: Colors.blueGrey.shade500),
                const SizedBox(width: 6),
                Text(
                  '${quote.lines.length} items · $date',
                  style: const TextStyle(color: FtTheme.slate700),
                ),
                const Spacer(),
                Text(
                  '₹${quote.total.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: FtTheme.emeraldDark,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final color = switch (normalized) {
      'accepted' => const Color(0xFF15803D),
      'rejected' => const Color(0xFFB91C1C),
      'sent' => const Color(0xFF1D4ED8),
      _ => const Color(0xFF6B7280),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _quotationStatusLabel(normalized).toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          letterSpacing: .5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => FtCard(
        child: Column(
          children: [
            const Icon(Icons.cloud_off_outlined, color: Colors.deepOrange),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      );
}

class _QuotationEditorPage extends StatefulWidget {
  const _QuotationEditorPage({this.onOpenProfile});

  final VoidCallback? onOpenProfile;

  @override
  State<_QuotationEditorPage> createState() => _QuotationEditorPageState();
}

class _QuotationEditorPageState extends State<_QuotationEditorPage> {
  final _formKey = GlobalKey<FormState>();
  final _customer = TextEditingController();
  final _title = TextEditingController();
  final List<_QuotationLineDraft> _lines = [_QuotationLineDraft()];
  bool _saving = false;
  String? _error;

  double get _total => _lines.fold<double>(
        0,
        (sum, line) =>
            sum +
            ((double.tryParse(line.quantity.text.trim()) ?? 0) *
                (double.tryParse(line.unitPrice.text.trim()) ?? 0)),
      );

  void _addLine() => setState(() => _lines.add(_QuotationLineDraft()));

  void _removeLine(int index) {
    if (_lines.length == 1) return;
    setState(() {
      final removed = _lines.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final lines = <QuotationLine>[];
    for (final draft in _lines) {
      final quantity = double.tryParse(draft.quantity.text.trim());
      final unitPrice = double.tryParse(draft.unitPrice.text.trim());
      if (quantity == null ||
          unitPrice == null ||
          !quantity.isFinite ||
          !unitPrice.isFinite ||
          quantity <= 0 ||
          unitPrice < 0) {
        setState(() => _error = 'Enter a valid quantity and unit price.');
        return;
      }
      lines.add(
        QuotationLine(
          description: draft.description.text.trim(),
          quantity: quantity,
          unitPrice: unitPrice,
        ),
      );
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final result = await QuotationsRepository().create(
      customerName: _customer.text,
      title: _title.text,
      lines: lines,
    );
    if (!mounted) return;
    result.when(
      ok: (_) => Navigator.of(context).pop(true),
      err: (message) => setState(() {
        _saving = false;
        _error = message;
      }),
    );
  }

  @override
  void dispose() {
    _customer.dispose();
    _title.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FtTheme.slate50,
      appBar: AppBar(
        title: const Text('New quotation'),
        actions: [
          if (widget.onOpenProfile != null)
            FtProfileMenuButton(
              displayName: FtSupabase.user?.email ?? 'Employee',
              onOpenProfile: widget.onOpenProfile!,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            FtCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Customer details',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _customer,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Customer name',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a customer name'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _title,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Quotation title',
                      prefixIcon: Icon(Icons.description_outlined),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a quotation title'
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ...List.generate(
              _lines.length,
              (index) => _QuotationLineCard(
                key: ObjectKey(_lines[index]),
                index: index,
                draft: _lines[index],
                canRemove: _lines.length > 1,
                onRemove: () => _removeLine(index),
                onChanged: () => setState(() {}),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _saving ? null : _addLine,
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Add item'),
              ),
            ),
            FtCard(
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Quotation total',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    '₹${_total.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: FtTheme.emeraldDark,
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_saving ? 'Saving…' : 'Save quotation'),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuotationLineDraft {
  final description = TextEditingController();
  final quantity = TextEditingController(text: '1');
  final unitPrice = TextEditingController();

  void dispose() {
    description.dispose();
    quantity.dispose();
    unitPrice.dispose();
  }
}

class _QuotationLineCard extends StatelessWidget {
  const _QuotationLineCard({
    super.key,
    required this.index,
    required this.draft,
    required this.canRemove,
    required this.onRemove,
    required this.onChanged,
  });

  final int index;
  final _QuotationLineDraft draft;
  final bool canRemove;
  final VoidCallback onRemove;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => FtCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Item ${index + 1}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                if (canRemove)
                  IconButton(
                    onPressed: onRemove,
                    tooltip: 'Remove item',
                    icon: const Icon(Icons.delete_outline),
                  ),
              ],
            ),
            TextFormField(
              controller: draft.description,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Description'),
              onChanged: (_) => onChanged(),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: draft.quantity,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Quantity'),
                    onChanged: (_) => onChanged(),
                    validator: _positiveNumber,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: draft.unitPrice,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        const InputDecoration(labelText: 'Unit price (₹)'),
                    onChanged: (_) => onChanged(),
                    validator: _price,
                  ),
                ),
              ],
            ),
          ],
        ),
      );

  String? _positiveNumber(String? value) {
    final number = double.tryParse((value ?? '').trim());
    if (number == null || !number.isFinite || number <= 0) {
      return 'Enter a value above 0';
    }
    return null;
  }

  String? _price(String? value) {
    final number = double.tryParse((value ?? '').trim());
    if (number == null || !number.isFinite || number < 0) {
      return 'Enter a valid price';
    }
    return null;
  }
}
