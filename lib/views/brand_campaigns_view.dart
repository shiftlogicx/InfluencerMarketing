import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/campaign.dart';
import '../models/influencer.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';

class BrandCampaignsView extends StatefulWidget {
  final AppState appState;

  const BrandCampaignsView({super.key, required this.appState});

  @override
  State<BrandCampaignsView> createState() => _BrandCampaignsViewState();
}

class _BrandCampaignsViewState extends State<BrandCampaignsView> {
  final DateFormat _dateFmt = DateFormat('dd MMM yyyy, hh:mm a');

  void _openCreateCampaignModal() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => _CreateCampaignDialog(
        appState: widget.appState,
        onCreated: (created) {
          if (mounted) {
            _openQrPassModal(created);
          }
        },
      ),
    );
  }

  void _openQrPassModal(BrandCampaign campaign) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => _CampaignQrPassDialog(
        campaign: campaign,
        dateFmt: _dateFmt,
      ),
    );
  }

  void _openVerifyQrModal({BrandCampaign? initialCampaign}) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => _VerifyQrDialog(
        appState: widget.appState,
        initialCampaignId: initialCampaign?.id,
      ),
    );
  }

  Future<void> _handleCompleteCampaign(BrandCampaign campaign) async {
    final completed = await widget.appState.completeCampaign(campaign.id);
    if (!mounted || completed == null) return;
    showDialog(
      context: context,
      builder: (ctx) => _CampaignCompletionReportDialog(
        campaign: completed,
        appState: widget.appState,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    final campaigns = state.campaigns;
    final isWide = MediaQuery.of(context).size.width > 860;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: isWide ? 32 : 16, vertical: 24),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header + Actions
              Wrap(
                spacing: 16,
                runSpacing: 14,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: isWide ? 660 : double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Brand Campaigns & QR Check-Ins",
                          style: Theme.of(context).textTheme.displayMedium,
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          "Create inauguration or launch campaigns with linked creators, share a common event QR code, verify attending guests, and track turnaround ratios.",
                          style: TextStyle(color: AppTheme.textSecondary, fontSize: 13.5, height: 1.45),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      OutlinedButton.icon(
                        onPressed: campaigns.isEmpty ? null : () => _openVerifyQrModal(),
                        icon: const Icon(Icons.qr_code_scanner, size: 16),
                        label: const Text("Verify Guest QR"),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: AppTheme.borderSubtle),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        onPressed: _openCreateCampaignModal,
                        icon: const Icon(Icons.add_circle_outline, size: 17),
                        label: const Text("Create Campaign", style: TextStyle(fontWeight: FontWeight.w700)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.appleBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // 4 KPI Metric Tiles
              _buildKpiRow(state),

              const SizedBox(height: 26),

              if (campaigns.isEmpty)
                _buildEmptyState()
              else ...[
                Text(
                  "Hosted Campaigns (${campaigns.length})",
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 14),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: campaigns.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (ctx, idx) => _buildCampaignCard(campaigns[idx], isWide),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKpiRow(AppState state) {
    final tiles = [
      _buildKpiTile(
        "Campaigns Hosted",
        "${state.campaignsHostedCount}",
        "Total launched events",
        Icons.campaign_outlined,
        AppTheme.appleBlue,
      ),
      _buildKpiTile(
        "Successful Campaigns",
        "${state.successfulCampaignsCount}",
        "Events with guest check-ins",
        Icons.emoji_events_outlined,
        AppTheme.appleGreen,
      ),
      _buildKpiTile(
        "Customers Attended",
        "${state.totalCampaignCheckIns}",
        "Verified via campaign QR",
        Icons.groups_outlined,
        AppTheme.appleGold,
      ),
      _buildKpiTile(
        "Turnaround Ratio",
        "${state.averageTurnaroundRatioPercent.toStringAsFixed(1)}%",
        "Creator audience conversion",
        Icons.trending_up,
        AppTheme.appleOrange,
      ),
    ];

    return LayoutBuilder(
      builder: (ctx, constraints) {
        if (constraints.maxWidth < 680) {
          return Column(
            children: [
              Row(children: [Expanded(child: tiles[0]), const SizedBox(width: 12), Expanded(child: tiles[1])]),
              const SizedBox(height: 12),
              Row(children: [Expanded(child: tiles[2]), const SizedBox(width: 12), Expanded(child: tiles[3])]),
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int i = 0; i < tiles.length; i++) ...[
                if (i > 0) const SizedBox(width: 14),
                Expanded(child: tiles[i]),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildKpiTile(String title, String value, String sub, IconData icon, Color accent) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(width: 6),
              Icon(icon, size: 16, color: accent),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: 4),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: accent, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.appleBlue.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.qr_code_2_rounded, size: 40, color: AppTheme.appleBlue),
          ),
          const SizedBox(height: 16),
          const Text(
            "No Campaigns Hosted Yet",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: const Text(
              "Launch your first store inauguration or brand event, link an onboarded creator, generate a common QR code to share with them, and verify attending guests right at your venue.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary, height: 1.5),
            ),
          ),
          const SizedBox(height: 22),
          ElevatedButton.icon(
            onPressed: _openCreateCampaignModal,
            icon: const Icon(Icons.add_circle_outline, size: 17),
            label: const Text("Create Your First Campaign", style: TextStyle(fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.appleBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCampaignCard(BrandCampaign campaign, bool isWide) {
    final effectiveStatus = campaign.effectiveStatus();
    final isCompleted = effectiveStatus == 'completed';
    final isLive = effectiveStatus == 'active';
    final statusColor = isCompleted
        ? AppTheme.appleGold
        : (isLive ? AppTheme.appleGreen : AppTheme.appleBlue);
    final statusLabel = isCompleted ? "COMPLETED" : (isLive ? "LIVE NOW" : "UPCOMING");
    final checkIns = widget.appState.checkInsForCampaign(campaign.id);
    final progressValue = campaign.expectedGuests > 0
        ? (campaign.actualCheckIns / campaign.expectedGuests).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isCompleted
              ? AppTheme.appleGold.withValues(alpha: 0.35)
              : AppTheme.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: statusColor.withValues(alpha: 0.5)),
                          ),
                          child: Text(
                            statusLabel,
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: statusColor),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceElevated,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            campaign.eventType,
                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppTheme.appleBlue),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceElevated,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            "QR: ${campaign.qrCodeToken}",
                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      campaign.name,
                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                    if (campaign.description.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        campaign.description,
                        style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary, height: 1.45),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      children: [
                        _metaChip(Icons.person_outline, "Creator: ${campaign.influencerName} (${campaign.influencerPhone})"),
                        _metaChip(Icons.location_on_outlined, campaign.venue),
                        _metaChip(Icons.phone_outlined, "Phones: ${campaign.associatedPhones}"),
                        _metaChip(
                          Icons.schedule,
                          "${_dateFmt.format(campaign.startDate)} → ${_dateFmt.format(campaign.endDate)}",
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (isWide) ...[
                const SizedBox(width: 20),
                InkWell(
                  onTap: () => _openQrPassModal(campaign),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: QrImageView(
                      data: campaign.qrCodeToken,
                      version: QrVersions.auto,
                      size: 92,
                      backgroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),

          const SizedBox(height: 14),

          // Creator Handoff Note
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.appleBlue.withValues(alpha: 0.25)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, size: 16, color: AppTheme.appleBlue),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    campaign.handoffNotes.isNotEmpty
                        ? campaign.handoffNotes
                        : "Hand over QR Code ${campaign.qrCodeToken} to ${campaign.influencerName} so guests can present it at entry for verification.",
                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.4),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Turnout & Turnaround Ratio Progress
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF161620),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Verified Customer Attendance: ${campaign.actualCheckIns} / ${campaign.expectedGuests} expected",
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.white),
                    ),
                    Text(
                      "Turnaround Ratio: ${campaign.turnaroundRatioFormatted}",
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.appleGreen),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progressValue,
                    minHeight: 7,
                    backgroundColor: AppTheme.surfaceHigh,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isCompleted ? AppTheme.appleGold : AppTheme.appleGreen,
                    ),
                  ),
                ),
                if (checkIns.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    "Latest Check-in: ${checkIns.first.guestLabel} at ${DateFormat('hh:mm a').format(checkIns.first.verifiedAt)}",
                    style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                  ),
                ],
                if (isCompleted) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        campaign.summaryMailSent ? Icons.mark_email_read : Icons.summarize_outlined,
                        size: 14,
                        color: AppTheme.appleGold,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          campaign.summaryMailSent
                              ? "End-of-campaign turnaround report emailed to ${campaign.brandEmail}."
                              : "Campaign completed • Final turnout: ${campaign.actualCheckIns} guests (${campaign.turnaroundRatioFormatted} creator turnaround).",
                          style: const TextStyle(fontSize: 11.5, color: AppTheme.appleGold, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Action Row
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: () => _openQrPassModal(campaign),
                icon: const Icon(Icons.qr_code_2, size: 16),
                label: const Text("View / Handover QR"),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: AppTheme.borderSubtle),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              if (!isCompleted) ...[
                ElevatedButton.icon(
                  onPressed: () => _openVerifyQrModal(initialCampaign: campaign),
                  icon: const Icon(Icons.qr_code_scanner, size: 16),
                  label: const Text("Verify Guest QR", style: TextStyle(fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.appleBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _handleCompleteCampaign(campaign),
                  icon: const Icon(Icons.flag_outlined, size: 16, color: AppTheme.appleGold),
                  label: const Text("End Campaign & Send Summary", style: TextStyle(color: AppTheme.appleGold)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppTheme.appleGold.withValues(alpha: 0.5)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ] else
                OutlinedButton.icon(
                  onPressed: () => _handleCompleteCampaign(campaign),
                  icon: const Icon(Icons.analytics_outlined, size: 16, color: AppTheme.appleGold),
                  label: const Text("View Final Summary Report", style: TextStyle(color: AppTheme.appleGold)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppTheme.appleGold.withValues(alpha: 0.5)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metaChip(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppTheme.appleBlue),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
      ],
    );
  }
}

class _CreateCampaignDialog extends StatefulWidget {
  final AppState appState;
  final void Function(BrandCampaign) onCreated;

  const _CreateCampaignDialog({
    required this.appState,
    required this.onCreated,
  });

  @override
  State<_CreateCampaignDialog> createState() => _CreateCampaignDialogState();
}

class _CreateCampaignDialogState extends State<_CreateCampaignDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _venueController = TextEditingController();
  final _phonesController = TextEditingController();
  final _expectedGuestsController = TextEditingController(text: '50');

  String _eventType = 'Inauguration';
  late Influencer _selectedInfluencer;
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 2));
  bool _submitting = false;

  static const List<String> _eventTypes = [
    'Inauguration',
    'Store Launch',
    'Pop-Up Party',
    'Product Tasting',
    'VIP Launch Night',
  ];

  @override
  void initState() {
    super.initState();
    final creators = widget.appState.influencers;
    _selectedInfluencer = creators.first;
    final brand = widget.appState.brandUser;
    _venueController.text = brand.address.isNotEmpty
        ? '${brand.address}, ${brand.city}'
        : widget.appState.selectedCity;
    _syncPhonesField();
  }

  void _syncPhonesField() {
    final brandPhone = widget.appState.brandUser.phone.trim();
    final creatorPhone = _selectedInfluencer.canShareDirectPhone
        ? _selectedInfluencer.contactPrimary.trim()
        : '';
    final phones = [
      if (brandPhone.isNotEmpty) 'Brand: $brandPhone',
      if (creatorPhone.isNotEmpty) 'Creator: $creatorPhone',
    ].join(' | ');
    _phonesController.text = phones;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _venueController.dispose();
    _phonesController.dispose();
    _expectedGuestsController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    final base = isStart ? _startDate : _endDate;
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (pickedDate == null || !mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
    );
    final combined = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime?.hour ?? base.hour,
      pickedTime?.minute ?? base.minute,
    );
    setState(() {
      if (isStart) {
        _startDate = combined;
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate.add(const Duration(hours: 6));
        }
      } else {
        _endDate = combined.isBefore(_startDate)
            ? _startDate.add(const Duration(hours: 6))
            : combined;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    final expected = int.tryParse(_expectedGuestsController.text.trim()) ?? 50;
    final created = await widget.appState.createCampaign(
      name: _nameController.text,
      eventType: _eventType,
      description: _descController.text,
      influencer: _selectedInfluencer,
      associatedPhones: _phonesController.text,
      venue: _venueController.text,
      startDate: _startDate,
      endDate: _endDate,
      expectedGuests: expected,
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    widget.onCreated(created);
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('dd MMM yyyy, hh:mm a');
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 780),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        "Create Campaign & Generate QR",
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppTheme.textSecondary),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  "Link an onboarded creator and generate a common QR code to share for your inauguration or event.",
                  style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: "Campaign Name *",
                    hintText: "e.g. Store Inauguration VIP Night",
                    prefixIcon: Icon(Icons.campaign_outlined, size: 18),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? "Campaign name is required" : null,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: _eventType,
                  dropdownColor: AppTheme.surfaceElevated,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: "Event Type *",
                    prefixIcon: Icon(Icons.celebration_outlined, size: 18),
                  ),
                  items: _eventTypes.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _eventType = v);
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _descController,
                  maxLines: 2,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: "Campaign Description *",
                    hintText: "What guests & creator should know (perks, ribbon-cutting time, dress code)...",
                    prefixIcon: Icon(Icons.notes_outlined, size: 18),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? "Description is required" : null,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<Influencer>(
                  value: _selectedInfluencer,
                  isExpanded: true,
                  dropdownColor: AppTheme.surfaceElevated,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: "Select Onboarded Creator *",
                    prefixIcon: Icon(Icons.person_search_outlined, size: 18),
                  ),
                  items: widget.appState.influencers.map((inf) {
                    return DropdownMenuItem(
                      value: inf,
                      child: Text(
                        "${inf.name} • ${inf.category} (${inf.city}, ${inf.followersCount})",
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedInfluencer = val;
                        _syncPhonesField();
                      });
                    }
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _phonesController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: "Associated Mobile Numbers *",
                    hintText: "Brand & creator coordination phone numbers",
                    prefixIcon: Icon(Icons.phone_outlined, size: 18),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? "Associated phone number is required" : null,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _venueController,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: "Event Venue *",
                          prefixIcon: Icon(Icons.location_on_outlined, size: 18),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty) ? "Venue is required" : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _expectedGuestsController,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: "Target Guests *",
                          prefixIcon: Icon(Icons.groups_outlined, size: 18),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDateTime(isStart: true),
                        icon: const Icon(Icons.calendar_today_outlined, size: 15),
                        label: Text("Start: ${df.format(_startDate)}", style: const TextStyle(fontSize: 11.5)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDateTime(isStart: false),
                        icon: const Icon(Icons.event_available_outlined, size: 15),
                        label: Text("End: ${df.format(_endDate)}", style: const TextStyle(fontSize: 11.5)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _submitting ? null : _submit,
                    icon: const Icon(Icons.qr_code_2, size: 18),
                    label: Text(
                      _submitting ? "Generating Common QR..." : "Generate Common QR & Launch Campaign",
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.appleBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CampaignQrPassDialog extends StatelessWidget {
  final BrandCampaign campaign;
  final DateFormat dateFmt;

  const _CampaignQrPassDialog({required this.campaign, required this.dateFmt});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        padding: const EdgeInsets.all(26),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppTheme.appleBlue.withValues(alpha: 0.45)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      "Common Campaign QR Code",
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppTheme.textSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: QrImageView(
                  data: campaign.qrCodeToken,
                  version: QrVersions.auto,
                  size: 196,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 14),
              SelectableText(
                campaign.qrCodeToken,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                  color: AppTheme.appleGreen,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "${campaign.name} • ${campaign.eventType}",
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
              ),
              Text(
                "${dateFmt.format(campaign.startDate)} → ${dateFmt.format(campaign.endDate)}",
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.appleGold.withValues(alpha: 0.35)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.handshake_outlined, size: 15, color: AppTheme.appleGold),
                        SizedBox(width: 6),
                        Text(
                          "Handoff Note for Creator",
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.appleGold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Share this QR code physically or digitally with ${campaign.influencerName} (${campaign.influencerPhone}). Every customer sent by the creator presents this QR code at ${campaign.venue}, and your team checks them in using Verify Guest QR.",
                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.45),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: campaign.qrCodeToken));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AppTheme.appleGreen,
                            content: Text(
                              "Copied QR code ${campaign.qrCodeToken}!",
                              style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w700),
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text("Copy QR Code"),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.appleBlue,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text("Done"),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VerifyQrDialog extends StatefulWidget {
  final AppState appState;
  final String? initialCampaignId;

  const _VerifyQrDialog({required this.appState, this.initialCampaignId});

  @override
  State<_VerifyQrDialog> createState() => _VerifyQrDialogState();
}

class _VerifyQrDialogState extends State<_VerifyQrDialog> {
  final _codeController = TextEditingController();
  final _guestController = TextEditingController();
  String? _selectedCampaignId;
  QrVerificationResult? _lastResult;

  @override
  void initState() {
    super.initState();
    _selectedCampaignId = widget.initialCampaignId;
  }

  @override
  void dispose() {
    _codeController.dispose();
    _guestController.dispose();
    super.dispose();
  }

  void _verify() {
    final res = widget.appState.verifyCampaignQrCode(
      _codeController.text,
      campaignId: _selectedCampaignId,
      guestLabel: _guestController.text.trim().isEmpty ? 'Inauguration Guest' : _guestController.text,
    );
    setState(() {
      _lastResult = res;
      if (res.isValid) {
        _guestController.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final campaigns = widget.appState.campaigns;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      "Verify Customer QR Code",
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppTheme.textSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                "Scan or enter the QR code presented by the customer at check-in to confirm it matches your campaign's generated QR code.",
                style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String?>(
                value: _selectedCampaignId,
                isExpanded: true,
                dropdownColor: AppTheme.surfaceElevated,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: "Target Campaign",
                  prefixIcon: Icon(Icons.campaign_outlined, size: 18),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text("Auto-match any active campaign"),
                  ),
                  ...campaigns.map(
                    (c) => DropdownMenuItem<String?>(
                      value: c.id,
                      child: Text("${c.name} (${c.qrCodeToken})", overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: (val) => setState(() => _selectedCampaignId = val),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _codeController,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                onSubmitted: (_) => _verify(),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, letterSpacing: 1.0),
                decoration: const InputDecoration(
                  labelText: "Scanned / Customer QR Code *",
                  hintText: "e.g. INF-STOR-A1B2C3",
                  prefixIcon: Icon(Icons.qr_code_scanner, size: 18),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _guestController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: "Guest Name / Note (Optional)",
                  hintText: "e.g. Ananya (Instagram Reel Guest)",
                  prefixIcon: Icon(Icons.person_outline, size: 18),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: _verify,
                  icon: const Icon(Icons.verified_outlined, size: 18),
                  label: const Text("Verify & Match QR Code", style: TextStyle(fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.appleBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              if (_lastResult != null) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: (_lastResult!.isValid ? AppTheme.appleGreen : AppTheme.appleRed)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _lastResult!.isValid ? AppTheme.appleGreen : AppTheme.appleRed,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _lastResult!.isValid ? Icons.check_circle : Icons.error_outline,
                        color: _lastResult!.isValid ? AppTheme.appleGreen : AppTheme.appleRed,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _lastResult!.message,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CampaignCompletionReportDialog extends StatelessWidget {
  final BrandCampaign campaign;
  final AppState appState;

  const _CampaignCompletionReportDialog({required this.campaign, required this.appState});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppTheme.appleGold.withValues(alpha: 0.5)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.analytics_outlined, color: AppTheme.appleGold, size: 22),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    "End-of-Campaign Summary Report",
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppTheme.textSecondary),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const Divider(color: AppTheme.borderFaint),
            const SizedBox(height: 10),
            Text(
              campaign.name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
            ),
            Text(
              "${campaign.eventType} • Creator: ${campaign.influencerName}",
              style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            _reportRow("Campaigns Hosted (Total)", "${appState.campaignsHostedCount}"),
            _reportRow("Successful Campaigns", "${appState.successfulCampaignsCount}"),
            _reportRow("Actual Customers Attended", "${campaign.actualCheckIns} / ${campaign.expectedGuests}"),
            _reportRow("Creator Turnaround Ratio", campaign.turnaroundRatioFormatted, highlight: true),
            _reportRow(
              "Brand Summary Email",
              campaign.summaryMailSent ? "Delivered to ${campaign.brandEmail}" : "Saved in Campaign Dashboard",
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.appleGold,
                  foregroundColor: Colors.black,
                ),
                child: const Text("Close Summary", style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _reportRow(String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: highlight ? AppTheme.appleGreen : Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
