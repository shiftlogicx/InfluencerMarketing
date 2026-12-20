import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influncermarketing/services/app_state.dart';
import 'package:influncermarketing/theme/app_theme.dart';
import 'package:influncermarketing/views/auth_sso_dialog.dart';
import 'package:influncermarketing/views/brand_campaigns_view.dart';
import 'package:influncermarketing/views/brand_onboarding_modal.dart';
import 'package:influncermarketing/views/notification_engine_view.dart';
import 'package:influncermarketing/views/support_faq_view.dart';
import 'package:influncermarketing/widgets/inquiry_composer_dialog.dart';

void main() {
  testWidgets('Dedicated Brand and Creator sign-in dialogs are strictly separate without shared role toggle', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = AppState();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: Column(
            children: [
              Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => AuthSsoDialog.showBrandSignIn(context, state),
                  child: const Text('Open Brand Login'),
                ),
              ),
              Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => AuthSsoDialog.showCreatorSignIn(context, state),
                  child: const Text('Open Creator Login'),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    // 1. Brand Sign In dialog has ONLY Brand sign-in (no Creator toggle inside)
    await tester.tap(find.text('Open Brand Login'));
    await tester.pumpAndSettle();
    expect(find.text('Brand Sign In'), findsOneWidget);
    expect(find.text('Dedicated Brand Account'), findsOneWidget);
    expect(find.text('Continue with Google as Brand'), findsOneWidget);
    expect(find.text("I'm a Brand"), findsNothing);
    expect(find.text("I'm a Creator"), findsNothing);
    expect(find.textContaining('OTP'), findsNothing);

    // Dismiss and open Creator Sign In dialog
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Creator Login'));
    await tester.pumpAndSettle();
    expect(find.text('Creator Sign In'), findsOneWidget);
    expect(find.text('Dedicated Creator Account'), findsOneWidget);
    expect(find.text('Continue with Google as Creator'), findsOneWidget);
    expect(find.text("I'm a Brand"), findsNothing);
    expect(find.text("I'm a Creator"), findsNothing);
  });

  testWidgets('First-time brand SSO login requires mandatory onboarding fields with optional email', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = AppState();
    state.signInWithGoogle(
      email: 'newbrand@example.com',
      name: 'Vikram Sharma',
      role: 'brand',
      isOnboarded: false,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: BrandOnboardingForm(appState: state),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(state.isOnboarded, isFalse);
    expect(find.text('Complete Your Brand Profile'), findsOneWidget);
    expect(find.text('Name of the Business *'), findsOneWidget);
    expect(find.text('Business Address *'), findsOneWidget);
    expect(find.text('Your Full Name *'), findsOneWidget);
    expect(find.text('Mobile Number *'), findsOneWidget);
    expect(find.text('Email ID (Optional)'), findsOneWidget);

    // Attempt submit with missing business name, address, mobile number
    final saveButton = find.text('Save & Continue to Creator Feed');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Business name is mandatory'), findsOneWidget);
    expect(find.text('Business address is mandatory'), findsOneWidget);
    expect(find.text('Mobile number is mandatory'), findsOneWidget);
    expect(state.isOnboarded, isFalse);

    // Fill mandatory fields and clear optional email
    await tester.enterText(find.widgetWithText(TextFormField, 'Name of the Business *'), 'Blue Tokai Coffee');
    await tester.enterText(find.widgetWithText(TextFormField, 'Business Address *'), 'Lane 7, Koregaon Park');
    await tester.enterText(find.widgetWithText(TextFormField, 'Your Full Name *'), 'Vikram Sharma');
    await tester.enterText(find.widgetWithText(TextFormField, 'Mobile Number *'), '9822081132');
    await tester.enterText(find.widgetWithText(TextFormField, 'Email ID (Optional)'), '');

    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(state.isOnboarded, isTrue);
    expect(state.brandUser.companyName, 'Blue Tokai Coffee');
    expect(state.brandUser.address, 'Lane 7, Koregaon Park');
    expect(state.brandUser.name, 'Vikram Sharma');
    expect(state.brandUser.phone, '9822081132');
    expect(state.brandUser.contactEmail, '');
  });

  test('Returning brand SSO login marks onboarded true and restores mandatory details', () {
    final state = AppState();
    state.signInWithGoogle(
      email: 'returning@brand.com',
      name: 'Vikram Sharma',
      role: 'brand',
      isOnboarded: true,
      companyName: 'Blue Tokai Coffee',
      contactPerson: 'Vikram Sharma',
      phone: '9822081132',
      address: 'Lane 7, Koregaon Park',
      city: 'Pune',
    );

    expect(state.isAuthenticated, isTrue);
    expect(state.isBrand, isTrue);
    expect(state.isOnboarded, isTrue);
    expect(state.brandUser.companyName, 'Blue Tokai Coffee');
    expect(state.brandUser.address, 'Lane 7, Koregaon Park');
    expect(state.brandUser.phone, '9822081132');
  });

  test('Creator SSO login routes to influencer persona independently of brand onboarding state', () {
    final state = AppState();
    state.signInWithGoogle(
      email: 'creator@example.com',
      name: 'Aanya Deshmukh',
      role: 'influencer',
      isOnboarded: false,
    );

    expect(state.isBrand, isFalse);
    expect(state.isCreator, isTrue);
    expect(state.isOnboarded, isFalse);

    state.switchRole('brand');
    expect(state.isBrand, isTrue);
  });

  testWidgets('Creator lead visibility hides identity for free tier and reveals for gold/burgundy tier', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = AppState();
    final freeCreator = state.activeInfluencer.copyWith(membershipTier: 'free');
    state.completeCreatorOnboarding(freeCreator);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: NotificationEngineView(appState: state),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('LOCKED'), findsWidgets);
    expect(find.text('A Local Brand Viewed Your Profile'), findsWidgets);
    expect(find.text('Upgrade Tier'), findsWidgets);
    expect(find.text('Gold / Burgundy'), findsWidgets);

    final goldCreator = freeCreator.copyWith(membershipTier: 'gold');
    state.completeCreatorOnboarding(goldCreator);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: NotificationEngineView(appState: state),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('DETAILS VISIBLE'), findsWidgets);
    expect(find.text('Upgrade Tier'), findsNothing);
  });

  testWidgets('SupportFaqView uses clean contact labels without coordinates, overflow, or Brand Pass', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = AppState();
    state.signInWithGoogle(
      email: 'brand@test.com',
      name: 'Rohan',
      role: 'brand',
      isOnboarded: true,
      companyName: 'Peak Brew Coffee',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: SupportFaqView(appState: state),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('coordinates'), findsNothing);
    expect(find.textContaining('Brand Access Pass'), findsNothing);
    expect(find.textContaining('Brand Pass'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Brand Campaigns end-to-end: create campaign, generate QR, verify guest check-ins, turnaround ratio, and complete summary', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = AppState();
    state.signInWithGoogle(
      email: 'brand@bluetokai.in',
      name: 'Vikram Sharma',
      role: 'brand',
      isOnboarded: true,
      companyName: 'Blue Tokai Coffee',
      phone: '9822081132',
      address: 'Lane 7, Koregaon Park',
      city: 'Pune',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: AnimatedBuilder(
            animation: state,
            builder: (context, _) => BrandCampaignsView(appState: state),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Brand Campaigns & QR Check-Ins'), findsOneWidget);
    expect(find.text('No Campaigns Hosted Yet'), findsOneWidget);

    // 1. Open Create Campaign modal and fill inauguration details
    await tester.tap(find.text('Create Campaign'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Campaign Name *'),
      'KP Flagship Inauguration',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Campaign Description *'),
      'Grand ribbon cutting ceremony with creators and VIP coffee tasting.',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Target Guests *'),
      '20',
    );

    final launchBtn = find.text('Generate Common QR & Launch Campaign');
    await tester.ensureVisible(launchBtn);
    await tester.tap(launchBtn);
    await tester.pumpAndSettle();

    // 2. Verify generated Event QR Code & Handoff Note dialog opens automatically
    expect(find.text('Common Campaign QR Code'), findsOneWidget);
    expect(find.text('Handoff Note for Creator'), findsOneWidget);
    expect(state.campaignsHostedCount, 1);

    final created = state.campaigns.first;
    expect(created.qrCodeToken, startsWith('INF-'));
    expect(created.eventType, 'Inauguration');
    expect(state.profileViews.first.brandCategory, contains(created.qrCodeToken));

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // 3. Verify Guest QR: mismatch rejects, valid match increments turnaround ratio
    await tester.tap(find.text('Verify Guest QR').first);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Scanned / Customer QR Code *'),
      'WRONG-CODE-999',
    );
    await tester.tap(find.text('Verify & Match QR Code'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Invalid QR Code'), findsOneWidget);
    expect(state.totalCampaignCheckIns, 0);

    // Now scan matching campaign QR twice
    await tester.enterText(
      find.widgetWithText(TextField, 'Scanned / Customer QR Code *'),
      created.qrCodeToken,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Guest Name / Note (Optional)'),
      'Riya Verma',
    );
    await tester.tap(find.text('Verify & Match QR Code'));
    await tester.pumpAndSettle();
    expect(find.textContaining('QR Code Matched! Customer #1 checked in'), findsOneWidget);

    await tester.tap(find.text('Verify & Match QR Code'));
    await tester.pumpAndSettle();
    expect(state.totalCampaignCheckIns, 2);
    expect(state.campaigns.first.turnaroundRatioFormatted, '10.0%');

    await tester.tap(find.byIcon(Icons.close).first);
    await tester.pumpAndSettle();

    // 4. End campaign & verify completion summary metrics
    final endBtn = find.text('End Campaign & Send Summary');
    await tester.ensureVisible(endBtn);
    await tester.tap(endBtn);
    await tester.pumpAndSettle();

    expect(find.text('End-of-Campaign Summary Report'), findsOneWidget);
    expect(find.text('COMPLETED'), findsOneWidget);
    expect(find.text('2 / 20'), findsOneWidget);
    expect(find.text('10.0%'), findsWidgets);
    expect(state.successfulCampaignsCount, 1);

    await tester.tap(find.text('Close Summary'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('New creator Google sign-in does not overwrite an existing creator profile', () {
    final state = AppState();
    final originalFirst = state.influencers.first;

    state.signInWithGoogle(
      email: 'brandnewcreator@example.com',
      name: 'New Creator',
      role: 'influencer',
      isOnboarded: false,
    );

    expect(state.activeInfluencer.id, isNot(equals(originalFirst.id)));
    expect(state.activeInfluencer.emailWork, 'brandnewcreator@example.com');
    expect(state.influencers.first.id, equals(originalFirst.id));
    expect(state.influencers.first.name, equals(originalFirst.name));
  });

  test('unlockDirectContact only unlocks the requested creator, not full subscription', () {
    final state = AppState();
    final first = state.influencers[0];
    final second = state.influencers[1];

    expect(state.isCreatorUnlocked(first.id), isFalse);
    expect(state.isCreatorUnlocked(second.id), isFalse);

    state.unlockDirectContact(first.id);

    expect(state.isCreatorUnlocked(first.id), isTrue);
    expect(state.isCreatorUnlocked(second.id), isFalse);
    expect(state.brandUser.isSubscribed, isFalse);
  });

  test('signOut clears unlocked creators, shortlisted creators, and campaigns', () {
    final state = AppState();
    state.signInWithGoogle(
      email: 'brand@test.in',
      name: 'Brand User',
      role: 'brand',
      isOnboarded: true,
    );
    final first = state.influencers.first;
    state.unlockDirectContact(first.id);
    state.toggleCreatorShortlist(first.id);

    state.signOut();

    expect(state.isAuthenticated, isFalse);
    expect(state.unlockedCreatorIds, isEmpty);
    expect(state.shortlistedCreatorIds, isEmpty);
    expect(state.campaigns, isEmpty);
  });

  testWidgets('InquiryComposerDialog sends automated WhatsApp inquiry without opening brand WhatsApp', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = AppState();
    final creator = state.influencers.first;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: InquiryComposerDialog(
            appState: state,
            creator: creator,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Automated WhatsApp Preview (via influencer.io)'), findsOneWidget);
    expect(find.text('Send Automated Inquiry'), findsOneWidget);
    expect(find.text('Send Alert & Open WhatsApp'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
