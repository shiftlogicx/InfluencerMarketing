import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influncermarketing/services/app_state.dart';
import 'package:influncermarketing/theme/app_theme.dart';
import 'package:influncermarketing/views/auth_sso_dialog.dart';
import 'package:influncermarketing/views/brand_onboarding_modal.dart';
import 'package:influncermarketing/views/notification_engine_view.dart';
import 'package:influncermarketing/views/support_faq_view.dart';

void main() {
  testWidgets('AuthSsoDialog shows Google SSO for both Brand and Creator without OTP', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = AppState();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => AuthSsoDialog.show(context, state),
              child: const Text('Open SSO'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open SSO'));
    await tester.pumpAndSettle();

    expect(find.text("I'm a Brand"), findsOneWidget);
    expect(find.text("I'm a Creator"), findsOneWidget);
    expect(find.text('Continue with Google as Brand'), findsOneWidget);
    expect(find.textContaining('OTP'), findsNothing);

    await tester.tap(find.text("I'm a Creator"));
    await tester.pumpAndSettle();
    expect(find.text('Continue with Google as Creator'), findsOneWidget);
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

    expect(find.text('IDENTITY BLURRED'), findsWidgets);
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

    expect(find.text('IDENTITY UNBLURRED'), findsWidgets);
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
}
