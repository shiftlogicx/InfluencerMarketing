import 'package:flutter/material.dart';
import '../models/influencer.dart';
import '../services/app_state.dart';
import '../services/inquiry_bridge_service.dart';
import '../theme/app_theme.dart';

class InquiryComposerDialog extends StatefulWidget {
  final AppState appState;
  final Influencer creator;
  final String? reelTitle;
  final VoidCallback? onCompleted;

  const InquiryComposerDialog({
    super.key,
    required this.appState,
    required this.creator,
    this.reelTitle,
    this.onCompleted,
  });

  static Future<void> show(
    BuildContext context, {
    required AppState appState,
    required Influencer creator,
    String? reelTitle,
    VoidCallback? onCompleted,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => InquiryComposerDialog(
        appState: appState,
        creator: creator,
        reelTitle: reelTitle,
        onCompleted: onCompleted,
      ),
    );
  }

  @override
  State<InquiryComposerDialog> createState() => _InquiryComposerDialogState();
}

class _InquiryComposerDialogState extends State<InquiryComposerDialog> {
  final TextEditingController _noteController = TextEditingController();
  String _selectedOfferType = 'Paid Reel';
  late final String _dealRef;
  bool _isSending = false;

  static const List<String> _offerOptions = [
    'Paid Reel',
    'Walk-In / Barter',
    'Campaign Invite',
  ];

  @override
  void initState() {
    super.initState();
    _dealRef = widget.appState.getDealRefFor(widget.creator.id);
    _noteController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  String _submitInquiry() {
    return widget.appState.unlockDirectContact(
      widget.creator.id,
      offerType: _selectedOfferType,
      reelTitle: widget.reelTitle,
      customNote: _noteController.text.trim(),
    );
  }

  Future<void> _sendAutomatedInquiry() async {
    if (_isSending) return;
    setState(() => _isSending = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final navigator = Navigator.of(context);

    final res = await widget.appState.sendAutomatedDirectInquiry(
      widget.creator.id,
      offerType: _selectedOfferType,
      reelTitle: widget.reelTitle,
      customNote: _noteController.text.trim(),
    );

    if (!mounted) return;
    navigator.pop();
    widget.onCompleted?.call();

    final sentOk = res['ok'] == true;
    final ref = res['deal_ref']?.toString() ?? _dealRef;
    messenger?.showSnackBar(
      SnackBar(
        backgroundColor: sentOk ? AppTheme.appleGreen : AppTheme.appleGold,
        content: Text(
          sentOk
              ? 'Automated WhatsApp inquiry sent to ${widget.creator.name} (Ref #$ref)!'
              : 'Inquiry unlocked (Ref #$ref). WhatsApp auto-dispatch: ${res['message'] ?? 'unavailable'}',
          style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final creator = widget.creator;
    final briefPreview = InquiryBridgeService.buildAutomatedInquiryPreview(
      creator: creator,
      brand: widget.appState.brandUser,
      dealRef: _dealRef,
      offerType: _selectedOfferType,
      reelTitle: widget.reelTitle,
      customNote: _noteController.text,
    );

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: const Color(0xFF111118),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppTheme.appleBlue.withValues(alpha: 0.4)),
          boxShadow: const [
            BoxShadow(color: Colors.black87, blurRadius: 36, spreadRadius: 6),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppTheme.surfaceElevated,
                    backgroundImage: NetworkImage(
                      creator.portfolioImages.isNotEmpty
                          ? creator.portfolioImages[0]
                          : 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80',
                    ),
                    onBackgroundImageError: (_, __) {},
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Send Collaboration Inquiry',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                        Text(
                          '${creator.name} • ₹${creator.pricePerReel.toInt()}/reel',
                          style: const TextStyle(fontSize: 12, color: AppTheme.appleBlue, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.appleGold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Ref #$_dealRef',
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppTheme.appleGold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              const Text(
                '1. Collaboration Type',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _offerOptions.map((option) {
                  final selected = _selectedOfferType == option;
                  return ChoiceChip(
                    label: Text(option),
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedOfferType = option),
                    selectedColor: AppTheme.appleBlue,
                    backgroundColor: AppTheme.surfaceElevated,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? Colors.white : Colors.white70,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              TextField(
                controller: _noteController,
                maxLines: 2,
                style: const TextStyle(fontSize: 12.5, color: Colors.white),
                decoration: const InputDecoration(
                  labelText: '2. Message / Collaboration Brief (Sent via Backend)',
                  hintText: 'e.g. Store launch tasting this Saturday at FC Road...',
                ),
              ),
              const SizedBox(height: 14),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF181823),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.verified_outlined, size: 13, color: AppTheme.appleGreen),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Automated WhatsApp Preview (via influencer.io)',
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppTheme.appleGreen),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      briefPreview,
                      style: const TextStyle(fontSize: 11.5, color: Colors.white70, height: 1.4),
                    ),
                  ],
                ),
              ),
              if (creator.isPhonePrivate) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.appleBlue.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.appleBlue.withValues(alpha: 0.35)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.shield_outlined, size: 14, color: AppTheme.appleBlue),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Private Number Mode: our automated WhatsApp alert pings the creator cleanly without exposing their phone.',
                          style: TextStyle(fontSize: 11, color: Colors.white70, height: 1.3),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _isSending ? null : _sendAutomatedInquiry,
                  icon: _isSending
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                        )
                      : const Icon(Icons.send_rounded, size: 16),
                  label: Text(
                    _isSending ? 'Sending Automated Inquiry...' : 'Send Automated Inquiry',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.appleGreen,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        final ref = _submitInquiry();
                        Navigator.of(context).pop();
                        InquiryBridgeService.copyIgBriefAndOpenInstagram(
                          context: context,
                          creator: creator,
                          brand: widget.appState.brandUser,
                          dealRef: ref,
                          offerType: _selectedOfferType,
                          reelTitle: widget.reelTitle,
                          customNote: _noteController.text,
                        );
                        widget.onCompleted?.call();
                      },
                      icon: const Icon(Icons.camera_alt_outlined, size: 14),
                      label: const Text('Copy Brief & IG DM', style: TextStyle(fontSize: 11.5)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: AppTheme.borderSubtle),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        _submitInquiry();
                        Navigator.of(context).pop();
                        widget.onCompleted?.call();
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.appleBlue,
                        side: BorderSide(color: AppTheme.appleBlue.withValues(alpha: 0.5)),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      child: const Text('Reveal Contact Only', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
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
