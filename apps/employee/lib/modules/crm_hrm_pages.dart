import 'dart:convert';
import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:ft_supabase/ft_supabase.dart';
import 'package:ft_ui/ft_ui.dart';

import 'clients_page.dart';
import 'leads_page.dart';
import 'lists_pages.dart';
import 'quotation_page.dart';

class CrmHubPage extends StatelessWidget {
  const CrmHubPage({
    super.key,
    this.onOpenProfile,
    this.attendanceId,
  });

  final VoidCallback? onOpenProfile;
  final String? attendanceId;

  @override
  Widget build(BuildContext context) => _ModuleHubPage(
        title: 'CRM',
        subtitle: 'Manage your customers and sales activity.',
        onOpenProfile: onOpenProfile,
        sections: [
          _HubSection(
            title: 'Leads',
            detail: 'Track prospects and follow-ups',
            icon: Icons.business_center_outlined,
            page: LeadsPage(onOpenProfile: onOpenProfile),
          ),
          _HubSection(
            title: 'Clients',
            detail: 'Customer profiles and locations',
            icon: Icons.groups_2_outlined,
            page: ClientsPage(onOpenProfile: onOpenProfile),
          ),
          _HubSection(
            title: 'Visits',
            detail: 'Customer visit history and routes',
            icon: Icons.route_outlined,
            page: VisitsPage(
              attendanceId: attendanceId,
              onOpenProfile: onOpenProfile,
            ),
          ),
          _HubSection(
            title: 'Deals',
            detail: 'Review your sales pipeline',
            icon: Icons.handshake_outlined,
            page: DealsPage(onOpenProfile: onOpenProfile),
          ),
          _HubSection(
            title: 'Quotations',
            detail: 'Create and review quotations',
            icon: Icons.request_quote_outlined,
            page: QuotationCreatorPage(onOpenProfile: onOpenProfile),
          ),
        ],
      );
}

class HrmPage extends StatelessWidget {
  const HrmPage({super.key, this.onOpenProfile});

  final VoidCallback? onOpenProfile;

  @override
  Widget build(BuildContext context) => _ModuleHubPage(
        title: 'HRM',
        subtitle: 'Your attendance, leave and payslips in one place.',
        onOpenProfile: onOpenProfile,
        sections: [
          _HubSection(
            title: 'Attendance',
            detail: 'Weekly view and saved attendance history',
            icon: Icons.calendar_month_outlined,
            page: AttendanceHistoryPage(onOpenProfile: onOpenProfile),
          ),
          _HubSection(
            title: 'Leave',
            detail: 'Requests and available balance information',
            icon: Icons.beach_access_outlined,
            page: LeavePage(onOpenProfile: onOpenProfile),
          ),
          _HubSection(
            title: 'Payslips',
            detail: 'Download your monthly payslips',
            icon: Icons.receipt_long_outlined,
            page: PayslipsPage(onOpenProfile: onOpenProfile),
          ),
        ],
      );
}

class _ModuleHubPage extends StatelessWidget {
  const _ModuleHubPage({
    required this.title,
    required this.subtitle,
    required this.sections,
    this.onOpenProfile,
  });

  final String title;
  final String subtitle;
  final List<_HubSection> sections;
  final VoidCallback? onOpenProfile;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: FtTheme.slate50,
        appBar: AppBar(
          title: Text(title),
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
            FtCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: FtTheme.slate700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (var index = 0; index < sections.length; index++) ...[
                    if (index > 0) const SizedBox(height: 10),
                    _HubSectionTile(section: sections[index]),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
}

class _HubSection {
  const _HubSection({
    required this.title,
    required this.detail,
    required this.icon,
    required this.page,
  });

  final String title;
  final String detail;
  final IconData icon;
  final Widget page;
}

class _HubSectionTile extends StatelessWidget {
  const _HubSectionTile({required this.section});

  final _HubSection section;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => section.page),
          ),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: FtTheme.border),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: FtTheme.emeraldSoft,
                  foregroundColor: FtTheme.emeraldDark,
                  child: Icon(section.icon),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        section.title,
                        style: const TextStyle(
                          color: FtTheme.slate900,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        section.detail,
                        style: const TextStyle(
                          color: FtTheme.slate700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        ),
      );
}

class DealsPage extends StatefulWidget {
  const DealsPage({super.key, this.onOpenProfile});

  final VoidCallback? onOpenProfile;

  @override
  State<DealsPage> createState() => _DealsPageState();
}

class _DealsPageState extends State<DealsPage> {
  static const _stages = [
    (id: 'prospecting', label: 'Prospecting'),
    (id: 'proposal', label: 'Proposal'),
    (id: 'negotiation', label: 'Negotiation'),
    (id: 'won', label: 'Won'),
  ];

  final _search = TextEditingController();
  final List<_DealPreview> _deals = List.of(_dealPreviews);
  String _selectedStage = 'all';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _addDeal() async {
    final deal = await showDialog<_DealPreview>(
      context: context,
      builder: (context) => const _DealEditorDialog(),
    );
    if (deal == null || !mounted) return;
    setState(() => _deals.insert(0, deal));
  }

  Future<void> _showDeal(_DealPreview deal) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(deal.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const FtStatusChip(label: 'PREVIEW ONLY', ok: false),
            const SizedBox(height: 12),
            Text('Company · ${deal.company}'),
            Text('Stage · ${_dealStageLabel(deal.stage)}'),
            Text('Owner · ${deal.owner}'),
            Text('Expected close · ${deal.expectedClose}'),
            Text('Next step · ${deal.nextStep}'),
            const SizedBox(height: 8),
            Text(
              'Value · ₹${deal.value.toStringAsFixed(0)}',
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
    final query = _search.text.trim().toLowerCase();
    final filtered = _deals.where((deal) {
      final matchesStage =
          _selectedStage == 'all' || deal.stage == _selectedStage;
      final matchesSearch = query.isEmpty ||
          deal.name.toLowerCase().contains(query) ||
          deal.company.toLowerCase().contains(query);
      return matchesStage && matchesSearch;
    }).toList();
    final previewOnly = _deals.every((deal) => deal.preview);

    return Scaffold(
      backgroundColor: FtTheme.slate50,
      appBar: AppBar(
        title: const Text('Deals'),
        actions: [
          if (widget.onOpenProfile != null)
            FtProfileMenuButton(
              displayName: FtSupabase.user?.email ?? 'Employee',
              onOpenProfile: widget.onOpenProfile!,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          if (previewOnly)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: FtStatusChip(
                label: 'PREVIEW EXAMPLES · NOT SAVED',
                ok: false,
              ),
            ),
          SizedBox(
            height: 70,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _stages.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final stage = _stages[index];
                return FtCountFilterCard(
                  label: stage.label,
                  count: _deals.where((deal) => deal.stage == stage.id).length,
                  selected: _selectedStage == stage.id,
                  onTap: () => setState(() => _selectedStage = stage.id),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search deals or companies',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _search.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: _addDeal,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Deal'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final deal in filtered)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(FtTheme.cardRadius),
                side: const BorderSide(color: FtTheme.border),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(FtTheme.cardRadius),
                onTap: () => _showDeal(deal),
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              deal.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          Text(
                            '₹${deal.value.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: FtTheme.emeraldDark,
                            ),
                          ),
                          PopupMenuButton<String>(
                            tooltip: 'Deal actions',
                            onSelected: (value) {
                              if (value == 'details') _showDeal(deal);
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'details',
                                child: Text('View details'),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Text(
                        deal.company,
                        style: const TextStyle(color: FtTheme.slate700),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _DealTag(_dealStageLabel(deal.stage)),
                          _DealTag('Owner · ${deal.owner}'),
                          _DealTag('Close · ${deal.expectedClose}'),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Next step · ${deal.nextStep}',
                        style: const TextStyle(
                          color: FtTheme.slate700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (filtered.isEmpty)
            const FtCard(
              child: Text(
                'No deals match this stage or search.',
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }
}

class _DealTag extends StatelessWidget {
  const _DealTag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: FtTheme.emeraldSoft,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: FtTheme.emeraldDark,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}

class _DealEditorDialog extends StatefulWidget {
  const _DealEditorDialog();

  @override
  State<_DealEditorDialog> createState() => _DealEditorDialogState();
}

class _DealEditorDialogState extends State<_DealEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _company = TextEditingController();
  final _value = TextEditingController();
  String _stage = 'prospecting';

  @override
  void dispose() {
    _name.dispose();
    _company.dispose();
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Add preview deal'),
        content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const FtStatusChip(label: 'LOCAL ONLY · NOT SAVED', ok: false),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Deal name'),
                  validator: _required,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _company,
                  decoration: const InputDecoration(labelText: 'Company'),
                  validator: _required,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _value,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Deal value (₹)',
                  ),
                  validator: (value) {
                    final amount = double.tryParse(value?.trim() ?? '');
                    return amount == null || !amount.isFinite || amount < 0
                        ? 'Enter a valid value'
                        : null;
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _stage,
                  decoration: const InputDecoration(labelText: 'Stage'),
                  items: _DealsPageState._stages
                      .map(
                        (stage) => DropdownMenuItem(
                          value: stage.id,
                          child: Text(stage.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _stage = value);
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!_formKey.currentState!.validate()) return;
              Navigator.of(context).pop(
                _DealPreview(
                  name: _name.text.trim(),
                  company: _company.text.trim(),
                  stage: _stage,
                  value: double.parse(_value.text.trim()),
                  owner: 'You',
                  expectedClose: 'Not set',
                  nextStep: 'Add a next step',
                  preview: true,
                ),
              );
            },
            child: const Text('Add locally'),
          ),
        ],
      );

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Required' : null;
}

class _DealPreview {
  const _DealPreview({
    required this.name,
    required this.company,
    required this.stage,
    required this.value,
    required this.owner,
    required this.expectedClose,
    required this.nextStep,
    this.preview = true,
  });

  final String name;
  final String company;
  final String stage;
  final double value;
  final String owner;
  final String expectedClose;
  final String nextStep;
  final bool preview;
}

const _dealPreviews = [
  _DealPreview(
    name: 'Retail expansion',
    company: 'Southside Mart',
    stage: 'prospecting',
    value: 185000,
    owner: 'You',
    expectedClose: '20 Dec 2026',
    nextStep: 'Confirm product requirements',
  ),
  _DealPreview(
    name: 'Quarterly supply',
    company: 'Bangalore Retail Group',
    stage: 'proposal',
    value: 320000,
    owner: 'You',
    expectedClose: '28 Dec 2026',
    nextStep: 'Review quotation with buyer',
  ),
];

String _dealStageLabel(String stage) => switch (stage) {
      'prospecting' => 'Prospecting',
      'proposal' => 'Proposal',
      'negotiation' => 'Negotiation',
      'won' => 'Won',
      _ => stage,
    };

class PayslipsPage extends StatefulWidget {
  const PayslipsPage({super.key, this.onOpenProfile});

  final VoidCallback? onOpenProfile;

  @override
  State<PayslipsPage> createState() => _PayslipsPageState();
}

class _PayslipsPageState extends State<PayslipsPage> {
  bool _downloading = false;
  String? _error;

  Future<void> _downloadPreview() async {
    setState(() {
      _downloading = true;
      _error = null;
    });
    try {
      final path = await FileSaver.instance.saveAs(
        name: 'fieldtrack-payslip-preview-november-2026',
        bytes: Uint8List.fromList(
          utf8.encode(
            'FieldTrack preview payslip,November 2026\n'
            'NOTICE,Preview only - not an actual payroll record\n'
            'Employee,Preview Employee\n'
            'Basic pay,45000\n'
            'Allowances,8000\n'
            'Deductions,5000\n'
            'Net pay,48000\n',
          ),
        ),
        fileExtension: 'csv',
        mimeType: MimeType.csv,
        dialogTitle: 'Save preview payslip',
      );
      if (!mounted) return;
      if (path == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payslip download cancelled.')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Preview payslip downloaded as CSV.')),
        );
      }
    } catch (error) {
      if (mounted) setState(() => _error = 'Download failed: $error');
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: FtTheme.slate50,
        appBar: AppBar(
          title: const Text('Payslips'),
          actions: [
            if (widget.onOpenProfile != null)
              FtProfileMenuButton(
                displayName: FtSupabase.user?.email ?? 'Employee',
                onOpenProfile: widget.onOpenProfile!,
              ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const FtStatusChip(
              label: 'PREVIEW EXAMPLE · NO PAYROLL DATA CONNECTED',
              ok: false,
            ),
            const SizedBox(height: 12),
            FtCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: FtTheme.emeraldSoft,
                        foregroundColor: FtTheme.emeraldDark,
                        child: Icon(Icons.receipt_long_outlined),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'November 2026',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Preview payslip · not an actual payroll record',
                              style: TextStyle(
                                color: FtTheme.slate700,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  const _PayslipLine(label: 'Basic pay', value: '₹45,000'),
                  const _PayslipLine(label: 'Allowances', value: '₹8,000'),
                  const _PayslipLine(label: 'Deductions', value: '₹5,000'),
                  const Divider(height: 18),
                  const _PayslipLine(
                    label: 'Net pay',
                    value: '₹48,000',
                    strong: true,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _downloading ? null : _downloadPreview,
                      icon: _downloading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.download_outlined),
                      label: const Text('Download CSV'),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
}

class _PayslipLine extends StatelessWidget {
  const _PayslipLine({
    required this.label,
    required this.value,
    this.strong = false,
  });

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: strong ? FtTheme.slate900 : FtTheme.slate700,
                  fontWeight: strong ? FontWeight.w800 : FontWeight.normal,
                ),
              ),
            ),
            Text(
              value,
              style: TextStyle(
                color: strong ? FtTheme.emeraldDark : FtTheme.slate900,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
}
