import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:visa_assist/core/theme/app_theme.dart';
import 'package:visa_assist/models/application_model.dart';
import 'package:visa_assist/models/document_model.dart';
import 'package:visa_assist/models/message_model.dart';
import 'package:visa_assist/models/user_model.dart';
import 'package:visa_assist/screens/auth/login_screen.dart';
import 'package:visa_assist/screens/client/client_shell.dart';
import 'package:visa_assist/screens/consultant/consultant_shell.dart';
import 'package:visa_assist/services/app_state.dart';

void main() {
  testWidgets('Consultant login, Apostille 15-min check, and UI smoke test', (
    WidgetTester tester,
  ) async {
    final state = AppState();
    addTearDown(state.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.lightTheme(),
          home: const LoginScreen(),
        ),
      ),
    );

    expect(find.text('Visa Assist'), findsOneWidget);
    await tester.ensureVisible(find.text('Consultant'));
    await tester.tap(find.text('Consultant'));
    await tester.pumpAndSettle();

    expect(find.byType(ConsultantShell), findsOneWidget);
    expect(find.textContaining('Welcome, Syeda Muskan Haider'), findsOneWidget);
    expect(find.text('Apostille 15-Min AI Monitor'), findsOneWidget);

    await tester.ensureVisible(find.text('Simulate Slot Open'));
    await tester.tap(find.text('Simulate Slot Open'));
    await tester.pump();
    expect(state.apostilleLogs.first.slotAvailable, isTrue);
  });

  testWidgets(
    'Client workflow: 7 stages, documents, Urdu chat & AI chatbot handoff',
    (WidgetTester tester) async {
      final state = AppState();
      addTearDown(state.dispose);
      await state.quickDemoLogin(UserRole.client);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: MaterialApp(
            theme: AppTheme.lightTheme(),
            home: const ClientShell(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Study Visa • Germany'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('File Checking'), 250);
      expect(find.text('File Checking'), findsOneWidget);
      expect(find.text('Notary Public Stamp'), findsOneWidget);

      // Navigate to Documents tab
      await tester.tap(find.text('Documents'));
      await tester.pumpAndSettle();
      expect(find.text('Birth Certificate'), findsOneWidget);
      expect(find.text('Nikkah Nama'), findsOneWidget);
      expect(find.text('FRC (Family Registration)'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Passport'), 250);
      expect(find.text('Passport'), findsOneWidget);

      // Navigate to AI Help tab
      await tester.tap(find.text('AI Help'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text('Urgent: spelling mistake in my Birth Certificate!'),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Consultant notified with your query & case context.'),
        findsOneWidget,
      );
    },
  );

  test('AppState business flows: invite/activate, AI verification, consultant edit, chat & stages', () async {
    final state = AppState();
    addTearDown(state.dispose);
    await state.quickDemoLogin(UserRole.consultant);

    // 1. Consultant creates client & sends invite
    final invite = await state.createClientAndApplication(
      fullName: 'Zainab Fatima',
      email: 'zainab@example.com',
      phone: '+92 301 1234567',
      cnicNumber: '34201-9988776-2',
      passportNumber: 'PK5544332',
      visaCategory: 'Work Visa',
      destinationCountry: 'Spain',
      assignedConsultantIds: ['con-1', 'con-2'],
    );
    expect(invite['email'], 'zainab@example.com');
    expect(invite['otp']!.length, 6);

    // 2. Client activates via email link & OTP and sets password
    final err = await state.activateClientAccount(
      emailOrToken: invite['email']!,
      otp: invite['otp']!,
      newPassword: 'strongPassword1',
    );
    expect(err, isNull);
    expect(state.currentUser?.fullName, 'Zainab Fatima');
    final appId = state.selectedApplication!.id;

    // 3. Client uploads Passport & Birth Certificate with spelling mismatch
    state.uploadClientDocument(
      appId: appId,
      docType: 'PASSPORT',
      docTitle: 'Passport',
      fileName: 'zainab_passport.pdf',
      fileSizeLabel: '1.2 MB',
      simulatedNameOnDoc: 'Zainab Fatima',
      simulatedDobOnDoc: '1998-03-10',
    );
    state.uploadClientDocument(
      appId: appId,
      docType: 'BIRTH_CERTIFICATE',
      docTitle: 'Birth Certificate',
      fileName: 'zainab_birth.jpg',
      fileSizeLabel: '900 KB',
      simulatedNameOnDoc: 'Zainub Fatima',
      simulatedDobOnDoc: '1998-03-11',
    );

    final report = state.aiReportForApplication(appId)!;
    expect(report.discrepancies.length, greaterThanOrEqualTo(2));
    expect(report.visibleToClient, isFalse);

    // 4. Consultant reviews, edits, approves & publishes to client
    state.quickDemoLogin(UserRole.consultant);
    state.submitConsultantAiReview(
      appId: appId,
      editedConsultantNotes:
          'Edited by consultant: Please fix Birth Certificate spelling.',
      decision: AiReviewDecision.correctionRequested,
      publishToClient: true,
    );
    expect(state.aiReportForApplication(appId)!.visibleToClient, isTrue);

    // 5. Urdu & Voice chat message
    state.sendChatMessage(
      appId: appId,
      type: MessageType.text,
      text: 'براہ کرم پیدائش سرٹیفکیٹ درست کروائیں۔',
      language: 'UR',
    );
    state.sendChatMessage(
      appId: appId,
      type: MessageType.voice,
      text: 'Voice guidance',
      language: 'UR',
      voiceDurationSec: 10,
    );
    expect(state.messagesForApplication(appId).length, greaterThanOrEqualTo(3));

    // 6. Stage update
    state.updateApplicationStage(
      appId: appId,
      stageKey: 'NOTARY_PUBLIC_STAMP',
      newStatus: StageStatus.inProgress,
      note: 'Sent to Notary Public',
    );
    expect(
      state.applications.firstWhere((a) => a.id == appId).currentStageKey,
      'NOTARY_PUBLIC_STAMP',
    );
  });
}
