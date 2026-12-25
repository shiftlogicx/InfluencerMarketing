import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/brand_user.dart';
import '../models/influencer.dart';
import '../theme/app_theme.dart';
import 'web_auth_bridge.dart';

class InquiryBridgeService {
  static const String portalUrl = 'https://creatorpulse-app.web.app';

  static String generateDealRef(String influencerId) {
    final hash = (influencerId.hashCode.abs() + DateTime.now().millisecondsSinceEpoch % 900) % 899 + 100;
    return 'PULSE-$hash';
  }

  static String buildBrandedBrief({
    required Influencer creator,
    required BrandUser brand,
    required String dealRef,
    String offerType = 'Paid Reel',
    String? reelTitle,
    String? customNote,
  }) {
    final brandName = brand.companyName.trim().isNotEmpty ? brand.companyName.trim() : 'our brand';
    final contactPerson = brand.name.trim().isNotEmpty ? '${brand.name.trim()} from ' : '';
    final city = brand.city.trim().isNotEmpty ? brand.city.trim() : creator.city;
    final cleanReel = (reelTitle ?? '').trim();
    final contentRef = cleanReel.isNotEmpty ? 'your "$cleanReel" reel' : 'your creator portfolio';
    final cleanNote = (customNote ?? '').trim();
    final noteLine = cleanNote.isNotEmpty ? ' $cleanNote' : '';

    return 'Hi ${creator.name}, I\'m $contactPerson$brandName ($city). '
        'I found $contentRef on influencer.io (Ref #$dealRef) and would love to discuss a $offerType collaboration '
        '(Rate: ₹${creator.pricePerReel.toInt()}/reel).$noteLine Are you available this week?';
  }

  static String buildAutomatedInquiryPreview({
    required Influencer creator,
    required BrandUser brand,
    required String dealRef,
    String offerType = 'Paid Reel',
    String? reelTitle,
    String? customNote,
  }) {
    final tier = creator.membershipTier.toLowerCase();
    final isHigherTier = tier == 'gold' || tier == 'burgundy';
    final brandName = brand.companyName.trim().isNotEmpty ? brand.companyName.trim() : 'Verified Brand Partner';
    final contactPerson = brand.name.trim().isNotEmpty ? ' (${brand.name.trim()})' : '';
    final city = brand.city.trim().isNotEmpty ? brand.city.trim() : creator.city;
    final cleanReel = (reelTitle ?? '').trim();
    final reelNote = cleanReel.isNotEmpty ? ' after watching "$cleanReel"' : '';
    final cleanNote = (customNote ?? '').trim();
    final extraNote = cleanNote.isNotEmpty ? ' Note: "$cleanNote".' : '';
    final phoneNote = brand.phone.trim().isNotEmpty ? brand.phone.trim() : 'Direct chat incoming';

    if (isHigherTier) {
      return 'Hello ${creator.name}, you have received a new collaboration inquiry on influencer.io (Ref #$dealRef) '
          'from $brandName$contactPerson ($city) for a $offerType campaign$reelNote '
          '• Rate: ₹${creator.pricePerReel.toInt()}.$extraNote '
          'Contact: $phoneNote. Open the influencer.io app or log in at $portalUrl to see who contacted you in your feed.';
    }

    return 'Hello ${creator.name}, a verified ${creator.category} brand in $city '
        'just sent you a $offerType inquiry on influencer.io (Ref #$dealRef)$reelNote! Open the influencer.io app or log in at $portalUrl '
        'to see who contacted you (Gold/Burgundy reveals full contact).';
  }

  static void openBrandedWhatsAppChat({
    required Influencer creator,
    required BrandUser brand,
    required String dealRef,
    String offerType = 'Paid Reel',
    String? reelTitle,
    String? customNote,
  }) {
    if (!creator.canShareDirectPhone) return;
    final digits = creator.contactPrimary.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return;
    final phoneE164 = digits.length == 10 ? '91$digits' : digits;
    final brief = buildBrandedBrief(
      creator: creator,
      brand: brand,
      dealRef: dealRef,
      offerType: offerType,
      reelTitle: reelTitle,
      customNote: customNote,
    );
    WebAuthBridge.openExternalUrl('https://wa.me/$phoneE164?text=${Uri.encodeComponent(brief)}');
  }

  static void copyIgBriefAndOpenInstagram({
    required BuildContext context,
    required Influencer creator,
    required BrandUser brand,
    required String dealRef,
    String offerType = 'Paid Reel',
    String? reelTitle,
    String? customNote,
  }) {
    final brief = buildBrandedBrief(
      creator: creator,
      brand: brand,
      dealRef: dealRef,
      offerType: offerType,
      reelTitle: reelTitle,
      customNote: customNote,
    );
    Clipboard.setData(ClipboardData(text: brief));
    final igUrl = (creator.socialLinks['ig'] ?? '').trim();
    final targetUrl = igUrl.startsWith('http') ? igUrl : 'https://instagram.com/';
    WebAuthBridge.openExternalUrl(targetUrl);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.appleBlue,
        content: Text(
          'Copied influencer.io brief (Ref #$dealRef)! Paste & send in Instagram DM.',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
