import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../models/application_model.dart';
import '../models/appointment_model.dart';
import '../models/chatbot_model.dart';
import '../models/document_model.dart';
import '../models/message_model.dart';
import '../models/notification_model.dart';
import '../models/user_model.dart';
import 'ai_verification_engine.dart';
import 'api_client.dart';
import 'api_config.dart';
import 'chatbot_engine.dart';

/// Central reactive state coordinating Consultant & Client workflows,
/// real-time chat, AI verification, chatbot handoffs, and the 15-min Apostille AI monitor.
class AppState extends ChangeNotifier {
  final ApiConfig apiConfig = ApiConfig();
  late final ApiClient apiClient = ApiClient(config: apiConfig);

  bool isUrdu = false;
  AppUser? currentUser;
  String? selectedApplicationId;

  // Real-time mobile top notification overlay queue
  AppNotification? activeBannerNotification;
  Timer? _bannerDismissTimer;

  // Apostille 15-Minute AI Appointment Monitor
  bool apostilleAutoMonitorEnabled = true;
  int secondsUntilNextApostilleCheck = 15 * 60;
  DateTime? lastApostilleCheckAt;
  Timer? _apostilleCountdownTimer;

  final List<AppUser> _users = [];
  final List<VisaApplication> _applications = [];
  final List<VisaDocument> _documents = [];
  final List<AiVerificationReport> _aiReports = [];
  final List<ChatMessage> _messages = [];
  final List<AppointmentRecord> _appointments = [];
  final List<ApostilleCheckLog> _apostilleLogs = [];
  final List<AppNotification> _notifications = [];
  final List<ChatbotMessage> _chatbotHistory = [];
  final List<ChatbotHandoffRecord> _chatbotHandoffs = [];

  // Simulated outgoing email log for consultant-created client invitations
  final List<Map<String, String>> sentInvitationEmails = [];

  AppState() {
    _seedInitialData();
    _startApostilleMonitorTimer();
    apiClient.initToken().then((_) {
      if (apiConfig.useLiveBackend) {
        ensureAuthenticated();
      }
    });
  }

  // Getters
  List<AppUser> get consultants =>
      _users.where((u) => u.role == UserRole.consultant).toList();

  List<AppUser> get clients {
    if (currentUser == null) return [];
    if (currentUser!.role == UserRole.consultant) {
      final assignedClientIds =
          visibleApplications.map((a) => a.clientId).toSet();
      return _users
          .where((u) =>
              u.role == UserRole.client && assignedClientIds.contains(u.id))
          .toList();
    }
    return _users.where((u) => u.role == UserRole.client && u.id == currentUser!.id).toList();
  }

  List<VisaApplication> get applications => List.unmodifiable(_applications);
  List<ChatbotMessage> get chatbotHistory => List.unmodifiable(_chatbotHistory);
  List<ChatbotHandoffRecord> get chatbotHandoffs =>
      List.unmodifiable(_chatbotHandoffs);
  List<ApostilleCheckLog> get apostilleLogs =>
      List.unmodifiable(_apostilleLogs);

  List<VisaApplication> get visibleApplications {
    if (currentUser == null) return [];
    if (currentUser!.role == UserRole.consultant) {
      return _applications
          .where((a) => a.assignedConsultantIds.contains(currentUser!.id))
          .toList();
    }
    return _applications.where((a) => a.clientId == currentUser!.id).toList();
  }

  VisaApplication? get selectedApplication {
    if (selectedApplicationId != null) {
      for (final a in _applications) {
        if (a.id == selectedApplicationId) return a;
      }
    }
    final list = visibleApplications;
    return list.isNotEmpty ? list.first : null;
  }

  List<AppNotification> get notificationsForCurrentUser {
    if (currentUser == null) return [];
    final roleTag = currentUser!.role == UserRole.consultant
        ? 'CONSULTANT'
        : 'CLIENT';
    return _notifications
        .where(
          (n) =>
              n.recipientRole == 'ALL' ||
              n.recipientUserId == currentUser!.id ||
              (n.recipientRole == roleTag && n.recipientUserId == null),
        )
        .toList();
  }

  int get unreadNotificationCount =>
      notificationsForCurrentUser.where((n) => !n.isRead).length;

  int get pendingAiReviewCount => _aiReports
      .where((r) => r.decision == AiReviewDecision.pendingConsultantReview)
      .length;

  int get openHandoffCount =>
      _chatbotHandoffs.where((h) => !h.isResolved).length;

  List<VisaDocument> documentsForApplication(String appId) =>
      _documents.where((d) => d.applicationId == appId).toList();

  AiVerificationReport? aiReportForApplication(String appId) {
    for (final r in _aiReports) {
      if (r.applicationId == appId) return r;
    }
    return null;
  }

  List<ChatMessage> messagesForApplication(String appId) =>
      _messages.where((m) => m.applicationId == appId).toList();

  List<AppointmentRecord> appointmentsForApplication(String appId) =>
      _appointments.where((a) => a.applicationId == appId).toList();

  List<ApostilleCheckLog> apostilleLogsForApplication(String appId) =>
      _apostilleLogs.where((l) => l.applicationId == appId).toList();

  AppUser? userById(String id) {
    for (final u in _users) {
      if (u.id == id) return u;
    }
    return null;
  }

  void toggleLanguage() {
    isUrdu = !isUrdu;
    notifyListeners();
  }

  void selectApplication(String appId) {
    selectedApplicationId = appId;
    notifyListeners();
  }

  // --- Authentication & Client Activation (FR-05, FR-06, FR-07) ---

  /// Ensures a valid JWT authentication token exists for backend calls.
  /// 1. If token already in memory → return true immediately.
  /// 2. Try restoring from SharedPreferences → validate with /api/auth/me.
  /// 3. If currentUser has stored password → try re-login.
  /// 4. Otherwise return false → caller should redirect to login screen.
  Future<bool> ensureAuthenticated() async {
    if (!apiConfig.useLiveBackend) return true;

    // Step 1: Token already in memory
    if (apiClient.jwtToken != null && apiClient.jwtToken!.isNotEmpty) {
      return true;
    }

    // Step 2: Restore from SharedPreferences and verify with /me
    await apiClient.initToken();
    if (apiClient.jwtToken != null && apiClient.jwtToken!.isNotEmpty) {
      try {
        final meRes = await apiClient.getJson('/api/auth/me');
        if (meRes['success'] == true) return true;
      } catch (_) {}
      // Token was invalid/expired — clear it
      apiClient.setAuthToken(null);
    }

    // Step 3: Re-login if we have stored credentials
    final email = currentUser?.email;
    final password = currentUser?.password;
    if (email != null && email.isNotEmpty && password != null && password.isNotEmpty) {
      try {
        final res = await apiClient.postJson('/api/auth/login', {
          'email': email.trim().toLowerCase(),
          'password': password,
        });
        if (res['success'] == true && res['token'] != null) {
          apiClient.setAuthToken(res['token'] as String);
          return true;
        }
      } catch (_) {}
    }

    // Step 4: No way to authenticate — user must log in again
    return false;
  }

  Future<String?> loginWithCredentials(String email, String password) async {
    final normalized = email.trim().toLowerCase();

    // 1. Live Backend API integration
    if (apiConfig.useLiveBackend) {
      final res = await apiClient.postJson('/api/auth/login', {
        'email': normalized,
        'password': password,
      });

      if (res['success'] == true) {
        final token = res['token'] as String?;
        apiClient.setAuthToken(token);

        final uJson = res['user'] as Map<String, dynamic>;
        final roleStr = uJson['role']?.toString().toUpperCase();
        final role =
            roleStr == 'CONSULTANT' ? UserRole.consultant : UserRole.client;

        final liveUser = AppUser(
          id: uJson['id']?.toString() ??
              uJson['_id']?.toString() ??
              'u-live',
          fullName: uJson['fullName']?.toString() ?? 'User',
          email: uJson['email']?.toString() ?? normalized,
          role: role,
          phone: uJson['phone']?.toString() ?? '',
          specialization: uJson['specialization']?.toString(),
          cnicNumber: uJson['cnicNumber']?.toString(),
          passportNumber: uJson['passportNumber']?.toString(),
          isActive: uJson['isActive'] == true,
          password: password,
        );

        final idx =
            _users.indexWhere((u) => u.email.toLowerCase() == normalized);
        if (idx != -1) {
          _users[idx] = liveUser;
        } else {
          _users.add(liveUser);
        }

        currentUser = liveUser;

        if (res['application'] != null) {
          _syncApplicationFromJson(res['application'] as Map<String, dynamic>);
        }

        if (role == UserRole.consultant) {
          await syncClientsFromBackend();
        }

        final apps = visibleApplications;
        if (apps.isNotEmpty) {
          selectedApplicationId = apps.first.id;
        }

        notifyListeners();
        return null;
      } else if (res['networkError'] != true && res['message'] != null) {
        return res['message'].toString();
      }
    }

    // 2. Offline / local fallback
    for (final u in _users) {
      if (u.email.toLowerCase() == normalized) {
        if (!u.isActive) {
          return 'Account not activated yet. Please use your invitation link & OTP to set a password.';
        }
        if (u.password != null && u.password != password) {
          return 'Incorrect password. Please try again.';
        }
        currentUser = u;
        final apps = visibleApplications;
        if (apps.isNotEmpty) {
          selectedApplicationId = apps.first.id;
        }
        notifyListeners();
        return null;
      }
    }
    return 'No account found with this email.';
  }

  Future<void> quickDemoLogin(UserRole role) async {
    final email = role == UserRole.consultant
        ? 'muskan@visaassist.pk'
        : 'hamza.tariq@gmail.com';

    if (apiConfig.useLiveBackend) {
      final err = await loginWithCredentials(email, 'password123');
      if (err == null) return;
    }

    currentUser = _users.firstWhere((u) => u.role == role && u.isActive);
    final apps = visibleApplications;
    if (apps.isNotEmpty) {
      selectedApplicationId = apps.first.id;
    }
    notifyListeners();
  }

  void logout() {
    currentUser = null;
    selectedApplicationId = null;
    apiClient.setAuthToken(null);
    apiClient.disposeSocket();
    notifyListeners();
  }

  /// Client opens email invitation link / token + OTP and sets password.
  Future<String?> activateClientAccount({
    required String emailOrToken,
    required String otp,
    required String newPassword,
  }) async {
    final input = emailOrToken.trim();

    if (apiConfig.useLiveBackend) {
      final res = await apiClient.postJson('/api/auth/activate', {
        'email': input.contains('@') ? input.toLowerCase() : '',
        'inviteToken': !input.contains('@') ? input : '',
        'inviteOtp': otp.trim(),
        'password': newPassword.trim(),
      });

      if (res['success'] == true) {
        final token = res['token'] as String?;
        apiClient.setAuthToken(token);

        final uJson = res['user'] as Map<String, dynamic>;
        final activatedUser = AppUser(
          id: uJson['id']?.toString() ??
              uJson['_id']?.toString() ??
              'cli-live',
          fullName: uJson['fullName']?.toString() ?? 'Client',
          email: uJson['email']?.toString() ?? input,
          role: UserRole.client,
          phone: uJson['phone']?.toString() ?? '',
          isActive: true,
        );

        final idx = _users.indexWhere((u) =>
            u.email.toLowerCase() == activatedUser.email.toLowerCase());
        if (idx != -1) {
          _users[idx] = activatedUser;
        } else {
          _users.add(activatedUser);
        }

        currentUser = activatedUser;

        if (res['application'] != null) {
          _syncApplicationFromJson(res['application'] as Map<String, dynamic>);
        }

        notifyListeners();
        return null;
      }

      // Always return error when backend is enabled — no silent local fallback
      return res['networkError'] == true
          ? 'Cannot connect to server. Make sure the backend is running on port 5000.'
          : res['message']?.toString() ?? 'Activation failed. Check email and OTP.';
    }

    final lower = input.toLowerCase();
    final idx = _users.indexWhere(
      (u) =>
          u.role == UserRole.client &&
          (u.email.toLowerCase() == lower ||
              (u.inviteToken?.toLowerCase() == lower)),
    );
    if (idx == -1) {
      return 'Invalid invitation link or client email.';
    }
    final user = _users[idx];
    if (user.inviteOtp != otp.trim()) {
      return 'Invalid verification OTP code.';
    }
    if (newPassword.trim().length < 6) {
      return 'Password must be at least 6 characters.';
    }

    final activated = user.copyWith(
      isActive: true,
      password: newPassword.trim(),
    );
    _users[idx] = activated;
    currentUser = activated;
    final apps = visibleApplications;
    if (apps.isNotEmpty) {
      selectedApplicationId = apps.first.id;
    }

    _pushNotification(
      recipientRole: 'CONSULTANT',
      applicationId: apps.isNotEmpty ? apps.first.id : null,
      type: NotificationType.clientInvite,
      title: 'Client Account Activated',
      body:
          '${activated.fullName} activated their account via email link and signed in.',
    );

    notifyListeners();
    return null;
  }

  /// Register a new consultant account
  Future<String?> registerConsultantAccount({
    required String fullName,
    required String email,
    required String password,
    String? phone,
    String? specialization,
  }) async {
    final normalized = email.trim().toLowerCase();

    if (apiConfig.useLiveBackend) {
      final res = await apiClient.postJson('/api/auth/register-consultant', {
        'fullName': fullName.trim(),
        'email': normalized,
        'password': password,
        'phone': phone ?? '',
        'specialization': specialization ?? 'General EU Visa Consultant',
      });

      if (res['success'] == true) {
        final token = res['token'] as String?;
        apiClient.setAuthToken(token);

        final uJson = res['user'] as Map<String, dynamic>;
        final newConsultant = AppUser(
          id: uJson['id']?.toString() ??
              uJson['_id']?.toString() ??
              'con-${DateTime.now().millisecondsSinceEpoch}',
          fullName: uJson['fullName']?.toString() ?? fullName.trim(),
          email: uJson['email']?.toString() ?? normalized,
          role: UserRole.consultant,
          phone: uJson['phone']?.toString() ?? phone ?? '',
          specialization:
              uJson['specialization']?.toString() ?? specialization,
          isActive: true,
        );

        _users.add(newConsultant);
        currentUser = newConsultant;
        await syncClientsFromBackend();
        notifyListeners();
        return null;
      } else if (res['networkError'] != true && res['message'] != null) {
        return res['message'].toString();
      }
    }

    if (_users.any((u) => u.email.toLowerCase() == normalized)) {
      return 'An account with this email already exists.';
    }
    if (password.trim().length < 6) {
      return 'Password must be at least 6 characters.';
    }

    final newConsultant = AppUser(
      id: 'con-${DateTime.now().millisecondsSinceEpoch}',
      fullName: fullName.trim(),
      email: normalized,
      role: UserRole.consultant,
      phone: phone?.trim() ?? '',
      specialization: specialization?.trim().isNotEmpty == true
          ? specialization!.trim()
          : 'General EU Visa Consultant',
      password: password.trim(),
      isActive: true,
    );

    _users.add(newConsultant);
    currentUser = newConsultant;
    final apps = visibleApplications;
    if (apps.isNotEmpty) {
      selectedApplicationId = apps.first.id;
    }
    notifyListeners();
    return null;
  }

  // --- Consultant: Create Client, Invite via Email & Create Application (FR-01 to FR-08) ---

  Future<Map<String, String>> createClientAndApplication({
    required String fullName,
    required String email,
    required String phone,
    required String cnicNumber,
    required String passportNumber,
    required String visaCategory,
    required String destinationCountry,
    required List<String> assignedConsultantIds,
  }) async {
    // 1. Live Backend API integration — NO silent fallback
    if (apiConfig.useLiveBackend) {
      final authed = await ensureAuthenticated();
      if (!authed) {
        return {'error': 'Session expired. Please log in again.', 'sessionExpired': 'true'};
      }

      var res = await apiClient.postJson('/api/clients', {
        'fullName': fullName.trim(),
        'email': email.trim().toLowerCase(),
        'phone': phone.trim(),
        'cnicNumber': cnicNumber.trim(),
        'passportNumber': passportNumber.trim(),
        'visaCategory': visaCategory,
        'destinationCountry': destinationCountry,
        'assignedConsultantIds': assignedConsultantIds,
      });

      // If unauthorized (token missing or expired), re-authenticate and retry once
      if (res['statusCode'] == 401 ||
          (res['message']?.toString().contains('Not authorized') ?? false)) {
        apiClient.setAuthToken(null);
        final reAuthed = await ensureAuthenticated();
        if (reAuthed) {
          res = await apiClient.postJson('/api/clients', {
            'fullName': fullName.trim(),
            'email': email.trim().toLowerCase(),
            'phone': phone.trim(),
            'cnicNumber': cnicNumber.trim(),
            'passportNumber': passportNumber.trim(),
            'visaCategory': visaCategory,
            'destinationCountry': destinationCountry,
            'assignedConsultantIds': assignedConsultantIds,
          });
        }
      }

      if (res['success'] == true) {
        final appJson = res['application'] as Map<String, dynamic>;
        final invJson = res['invitation'] as Map<String, dynamic>;

        final caseCode =
            appJson['caseCode']?.toString() ?? 'VA-EU-2026-LIVE';
        final token = invJson['inviteToken']?.toString() ?? 'VA-LIVE';
        final otp = invJson['inviteOtp']?.toString() ?? '000000';
        final link = invJson['activationLink']?.toString() ?? '';

        await syncClientsFromBackend();

        final inviteMap = {
          'to': email.trim(),
          'clientName': fullName.trim(),
          'token': token,
          'otp': otp,
          'link': link,
          'caseCode': caseCode,
          'email': email.trim(),
        };
        sentInvitationEmails.insert(0, inviteMap);
        notifyListeners();
        return inviteMap;
      }

      // API failed — return error, do NOT silently save to RAM
      final errMsg = res['networkError'] == true
          ? 'Backend server not reachable. Make sure Node.js server is running on port 5000.'
          : res['message']?.toString() ??
              'Failed to save client to database. Check server logs.';
      return {'error': errMsg};
    }

    // 2. Local fallback
    final now = DateTime.now();
    final clientId = 'cli-${now.millisecondsSinceEpoch}';
    final token = 'VA-${1000 + (_users.length * 73) % 8999}';
    final otp = '${410000 + (_users.length * 197) % 580000}';

    final newClient = AppUser(
      id: clientId,
      fullName: fullName.trim(),
      email: email.trim(),
      role: UserRole.client,
      phone: phone.trim(),
      cnicNumber: cnicNumber.trim(),
      passportNumber: passportNumber.trim(),
      isActive: false,
      inviteToken: token,
      inviteOtp: otp,
    );
    _users.add(newClient);

    final appId = 'app-${now.millisecondsSinceEpoch}';
    final caseCode = 'VA-EU-${2026}-${100 + _applications.length + 1}';

    final stages = AppConstants.workflowStages
        .map(
          (s) => ApplicationStageState(
            stageKey: s.key,
            title: s.title,
            urduTitle: s.urduTitle,
            status: s.key == 'FILE_CHECKING'
                ? StageStatus.inProgress
                : StageStatus.pending,
            notes: s.key == 'FILE_CHECKING'
                ? 'Awaiting client document uploads (Birth Certificate, Nikkah Nama, FRC, ID Card, Passport).'
                : '',
            updatedAt: now,
            updatedBy: currentUser?.fullName ?? 'Consultant',
          ),
        )
        .toList();

    final newApp = VisaApplication(
      id: appId,
      caseCode: caseCode,
      clientId: clientId,
      clientName: newClient.fullName,
      clientEmail: newClient.email,
      visaCategory: visaCategory,
      destinationCountry: destinationCountry,
      assignedConsultantIds: assignedConsultantIds.isNotEmpty
          ? assignedConsultantIds
          : [currentUser?.id ?? 'con-1'],
      currentStageKey: 'FILE_CHECKING',
      stages: stages,
      stageHistory: [
        StageHistoryEntry(
          id: 'sh-${now.millisecondsSinceEpoch}',
          stageTitle: 'File Checking',
          statusLabel: 'In Progress',
          note: 'Application created and client invitation email dispatched.',
          changedBy: currentUser?.fullName ?? 'Consultant',
          timestamp: now,
        ),
      ],
      auditLogs: [
        AuditLogEntry(
          id: 'aud-${now.millisecondsSinceEpoch}',
          action: 'APPLICATION_CREATED',
          details:
              'Created $visaCategory ($destinationCountry) case and sent activation email to ${newClient.email}.',
          actorName: currentUser?.fullName ?? 'Consultant',
          timestamp: now,
        ),
      ],
      createdAt: now,
    );
    _applications.insert(0, newApp);
    selectedApplicationId = appId;

    // Seed an automated welcome message in the application room
    _messages.add(
      ChatMessage(
        id: 'msg-${now.millisecondsSinceEpoch}',
        applicationId: appId,
        senderId: currentUser?.id ?? 'con-1',
        senderName: currentUser?.fullName ?? 'Lead Consultant',
        senderRole: 'Consultant',
        type: MessageType.text,
        text:
            'Assalam-o-Alaikum ${newClient.fullName}! Your $visaCategory file for $destinationCountry ($caseCode) is ready. Please upload your Birth Certificate, Nikkah Nama, FRC, ID Card, and Passport.',
        language: 'EN',
        isRead: false,
        sentAt: now,
      ),
    );

    final inviteLink =
        'https://visaassist.app/activate?token=$token&email=${newClient.email}';
    sentInvitationEmails.insert(0, {
      'to': newClient.email,
      'clientName': newClient.fullName,
      'token': token,
      'otp': otp,
      'link': inviteLink,
      'caseCode': caseCode,
    });

    _pushNotification(
      recipientRole: 'CONSULTANT',
      applicationId: appId,
      type: NotificationType.clientInvite,
      title: 'Invitation Email Dispatched',
      body: 'Login link & OTP ($otp) sent to ${newClient.email} for $caseCode.',
    );

    notifyListeners();
    return {
      'token': token,
      'otp': otp,
      'email': newClient.email,
      'link': inviteLink,
      'caseCode': caseCode,
    };
  }

  /// Sync clients and their applications from MongoDB
  Future<void> syncClientsFromBackend() async {
    if (!apiConfig.useLiveBackend) return;
    try {
      await ensureAuthenticated();
      var res = await apiClient.getJson('/api/clients');
      if (res['statusCode'] == 401 ||
          (res['message']?.toString().contains('Not authorized') ?? false)) {
        apiClient.setAuthToken(null);
        final reAuthed = await ensureAuthenticated();
        if (reAuthed) {
          res = await apiClient.getJson('/api/clients');
        }
      }
      if (res['success'] == true && res['clients'] is List) {
        final rawList = res['clients'] as List;
        for (final item in rawList) {
          final c = item as Map<String, dynamic>;
          final cId = c['_id']?.toString() ?? c['id']?.toString() ?? '';
          final cEmail = c['email']?.toString() ?? '';
          final cName = c['fullName']?.toString() ?? '';

          final existingIdx = _users.indexWhere(
              (u) => u.email.toLowerCase() == cEmail.toLowerCase());
          final userObj = AppUser(
            id: cId,
            fullName: cName,
            email: cEmail,
            role: UserRole.client,
            phone: c['phone']?.toString() ?? '',
            cnicNumber: c['cnicNumber']?.toString(),
            passportNumber: c['passportNumber']?.toString(),
            isActive: c['isActive'] == true,
            inviteToken: c['inviteToken']?.toString(),
            inviteOtp: c['inviteOtp']?.toString(),
          );

          if (existingIdx != -1) {
            _users[existingIdx] = userObj;
          } else {
            _users.add(userObj);
          }

          if (c['application'] != null) {
            _syncApplicationFromJson(c['application'] as Map<String, dynamic>);
          }
        }
        notifyListeners();
      }
    } catch (_) {}
  }

  void _syncApplicationFromJson(Map<String, dynamic> appJson) {
    final appId = appJson['_id']?.toString() ??
        appJson['id']?.toString() ??
        'app-${DateTime.now().millisecondsSinceEpoch}';
    final caseCode =
        appJson['caseCode']?.toString() ?? 'VA-EU-2026-LIVE';
    final clientId = appJson['clientId']?.toString() ?? '';
    final clientName = appJson['clientName']?.toString() ?? 'Client';
    final clientEmail = appJson['clientEmail']?.toString() ?? '';
    final visaCategory = appJson['category']?.toString() ?? 'Study Visa';
    final destinationCountry =
        appJson['destinationCountry']?.toString() ?? 'Germany';
    final currentStageKey =
        appJson['currentStageKey']?.toString() ?? 'FILE_CHECKING';

    List<String> assigned = [];
    if (appJson['assignedConsultantIds'] is List) {
      assigned = (appJson['assignedConsultantIds'] as List)
          .map((id) => id.toString())
          .toList();
    }

    final now = DateTime.now();
    final stages = AppConstants.workflowStages.map((s) {
      return ApplicationStageState(
        stageKey: s.key,
        title: s.title,
        urduTitle: s.urduTitle,
        status: s.key == currentStageKey
            ? StageStatus.inProgress
            : StageStatus.pending,
        notes: '',
        updatedAt: now,
        updatedBy: 'Consultant',
      );
    }).toList();

    final app = VisaApplication(
      id: appId,
      caseCode: caseCode,
      clientId: clientId,
      clientName: clientName,
      clientEmail: clientEmail,
      visaCategory: visaCategory,
      destinationCountry: destinationCountry,
      assignedConsultantIds: assigned,
      currentStageKey: currentStageKey,
      stages: stages,
      stageHistory: [],
      auditLogs: [],
      createdAt: now,
    );

    final idx = _applications
        .indexWhere((a) => a.id == appId || a.caseCode == caseCode);
    if (idx != -1) {
      _applications[idx] = app;
    } else {
      _applications.insert(0, app);
    }
  }

  void updateAssignedConsultants(String appId, List<String> consultantIds) {
    final idx = _applications.indexWhere((a) => a.id == appId);
    if (idx == -1 || consultantIds.isEmpty) return;
    final app = _applications[idx];
    final now = DateTime.now();
    _applications[idx] = app.copyWith(
      assignedConsultantIds: consultantIds,
      auditLogs: [
        AuditLogEntry(
          id: 'aud-${now.millisecondsSinceEpoch}',
          action: 'CONSULTANTS_UPDATED',
          details:
              'Assigned ${consultantIds.length} consultant(s) to ${app.caseCode}.',
          actorName: currentUser?.fullName ?? 'Consultant',
          timestamp: now,
        ),
        ...app.auditLogs,
      ],
    );
    notifyListeners();
  }

  // --- Workflow Stages & Appointments (FR-24 to FR-27, FR-40, FR-41) ---

  void updateApplicationStage({
    required String appId,
    required String stageKey,
    required StageStatus newStatus,
    required String note,
  }) {
    final idx = _applications.indexWhere((a) => a.id == appId);
    if (idx == -1) return;
    final app = _applications[idx];
    final now = DateTime.now();
    final actor = currentUser?.fullName ?? 'Consultant';

    String updatedStageTitle = stageKey;
    final updatedStages = app.stages.map((s) {
      if (s.stageKey == stageKey) {
        updatedStageTitle = s.title;
        return s.copyWith(
          status: newStatus,
          notes: note.trim().isNotEmpty ? note.trim() : s.notes,
          updatedAt: now,
          updatedBy: actor,
        );
      }
      return s;
    }).toList();

    final statusLabel = switch (newStatus) {
      StageStatus.pending => 'Pending',
      StageStatus.inProgress => 'In Progress',
      StageStatus.completed => 'Completed',
    };

    String nextCurrentKey = app.currentStageKey;
    if (newStatus == StageStatus.inProgress) {
      nextCurrentKey = stageKey;
    } else if (newStatus == StageStatus.completed) {
      final firstOpen = updatedStages.where(
        (s) => s.status != StageStatus.completed,
      );
      nextCurrentKey = firstOpen.isNotEmpty
          ? firstOpen.first.stageKey
          : 'COMPLETION';
    }

    _applications[idx] = app.copyWith(
      currentStageKey: nextCurrentKey,
      stages: updatedStages,
      stageHistory: [
        StageHistoryEntry(
          id: 'sh-${now.millisecondsSinceEpoch}',
          stageTitle: updatedStageTitle,
          statusLabel: statusLabel,
          note: note.trim().isEmpty ? 'Stage marked $statusLabel' : note.trim(),
          changedBy: actor,
          timestamp: now,
        ),
        ...app.stageHistory,
      ],
      auditLogs: [
        AuditLogEntry(
          id: 'aud-${now.millisecondsSinceEpoch}',
          action: 'STAGE_UPDATED',
          details: '$updatedStageTitle set to $statusLabel by $actor.',
          actorName: actor,
          timestamp: now,
        ),
        ...app.auditLogs,
      ],
    );

    _pushNotification(
      recipientRole: 'CLIENT',
      recipientUserId: app.clientId,
      applicationId: appId,
      type: NotificationType.stageUpdate,
      title: 'Application Stage Updated',
      body: '$updatedStageTitle is now $statusLabel (${app.caseCode}).',
    );
    notifyListeners();
  }

  void saveAppointment({
    required String appId,
    required String title,
    required AppointmentStatus status,
    DateTime? scheduledAt,
    required String notes,
  }) {
    final now = DateTime.now();
    final idx = _appointments.indexWhere((a) => a.applicationId == appId);
    if (idx != -1) {
      _appointments[idx] = _appointments[idx].copyWith(
        status: status,
        scheduledAt: scheduledAt,
        notes: notes,
        updatedAt: now,
      );
    } else {
      _appointments.add(
        AppointmentRecord(
          id: 'apt-${now.millisecondsSinceEpoch}',
          applicationId: appId,
          title: title,
          status: status,
          scheduledAt: scheduledAt,
          requirements: const [
            'Original Passport & CNIC',
            'Apostilled & Translated Documents',
            'Visa Application Form & Biometrics Fee',
          ],
          notes: notes,
          updatedAt: now,
        ),
      );
    }

    final app = _applications.firstWhere((a) => a.id == appId);
    _pushNotification(
      recipientRole: 'CLIENT',
      recipientUserId: app.clientId,
      applicationId: appId,
      type: NotificationType.appointment,
      title: 'Appointment Updated',
      body: '$title: ${status.name.toUpperCase()}',
    );
    notifyListeners();
  }

  // --- Document Upload, Versioning & AI Verification + Consultant Review/Edit (FR-10 to FR-23, FR-47) ---

  void uploadClientDocument({
    required String appId,
    required String docType,
    required String docTitle,
    required String fileName,
    required String fileSizeLabel,
    String? simulatedNameOnDoc,
    String? simulatedDobOnDoc,
  }) {
    final now = DateTime.now();
    final uploader = currentUser?.fullName ?? 'Client';
    final app = _applications.firstWhere((a) => a.id == appId);
    final client = userById(app.clientId);

    final existingIdx = _documents.indexWhere(
      (d) => d.applicationId == appId && d.docType == docType,
    );

    final extracted = ExtractedDocFields(
      docType: docType,
      docLabel: docTitle,
      fullName: simulatedNameOnDoc?.trim().isNotEmpty == true
          ? simulatedNameOnDoc!.trim()
          : app.clientName,
      fatherOrSpouseName: 'Tariq Mahmood',
      dateOfBirth: simulatedDobOnDoc?.trim().isNotEmpty == true
          ? simulatedDobOnDoc!.trim()
          : '1999-05-14',
      identityNumber: docType == 'PASSPORT'
          ? (client?.passportNumber ?? 'PK7721940')
          : (client?.cnicNumber ?? '34201-5519823-1'),
      issueOrExpiryDate: docType == 'PASSPORT' ? '2030-08-20' : '2024-02-11',
    );

    if (existingIdx != -1) {
      final oldDoc = _documents[existingIdx];
      final nextVer = oldDoc.versions.length + 1;
      _documents[existingIdx] = oldDoc.copyWith(
        status: DocumentStatus.aiPreScreened,
        versions: [
          ...oldDoc.versions,
          DocumentVersion(
            versionNumber: nextVer,
            fileName: fileName,
            fileSizeLabel: fileSizeLabel,
            uploadedAt: now,
            uploadedBy: uploader,
          ),
        ],
        extractedFields: extracted,
      );
    } else {
      _documents.add(
        VisaDocument(
          id: 'doc-${now.millisecondsSinceEpoch}',
          applicationId: appId,
          docType: docType,
          title: docTitle,
          status: DocumentStatus.aiPreScreened,
          versions: [
            DocumentVersion(
              versionNumber: 1,
              fileName: fileName,
              fileSizeLabel: fileSizeLabel,
              uploadedAt: now,
              uploadedBy: uploader,
            ),
          ],
          extractedFields: extracted,
        ),
      );
    }

    // Re-run advisory AI cross-document verification across all files in this application
    final appDocs = documentsForApplication(appId);
    final prevReport = aiReportForApplication(appId);
    final newReport = AiVerificationEngine.analyzeDocuments(
      applicationId: appId,
      documents: appDocs,
      previousReport: prevReport?.copyWith(
        decision: AiReviewDecision.pendingConsultantReview,
        visibleToClient: false,
      ),
    );
    final repIdx = _aiReports.indexWhere((r) => r.applicationId == appId);
    if (repIdx != -1) {
      _aiReports[repIdx] = newReport;
    } else {
      _aiReports.add(newReport);
    }

    _pushNotification(
      recipientRole: 'CONSULTANT',
      applicationId: appId,
      type: NotificationType.documentReview,
      title: 'Document Uploaded & AI Checked',
      body:
          '$uploader uploaded $docTitle ($fileName). ${newReport.discrepancies.length} potential issue(s) flagged for your review.',
    );

    notifyListeners();
  }

  /// Consultant edits AI review remarks, approves, or requests correction, then shares with client.
  void submitConsultantAiReview({
    required String appId,
    required String editedConsultantNotes,
    required AiReviewDecision decision,
    required bool publishToClient,
  }) {
    final idx = _aiReports.indexWhere((r) => r.applicationId == appId);
    if (idx == -1) return;
    final now = DateTime.now();
    final reviewer = currentUser?.fullName ?? 'Consultant';

    _aiReports[idx] = _aiReports[idx].copyWith(
      consultantEditedNotes: editedConsultantNotes.trim(),
      decision: decision,
      visibleToClient: publishToClient,
      reviewedBy: reviewer,
      reviewedAt: now,
    );

    final app = _applications.firstWhere((a) => a.id == appId);
    if (publishToClient) {
      _pushNotification(
        recipientRole: 'CLIENT',
        recipientUserId: app.clientId,
        applicationId: appId,
        type: NotificationType.documentReview,
        title: decision == AiReviewDecision.approvedForClient
            ? 'Document Review Approved'
            : 'Document Correction Requested',
        body: editedConsultantNotes.trim(),
      );
    }
    notifyListeners();
  }

  void reviewSingleDocument({
    required String docId,
    required DocumentStatus newStatus,
    required String consultantFeedback,
    required bool visibleToClient,
  }) {
    final idx = _documents.indexWhere((d) => d.id == docId);
    if (idx == -1) return;
    final doc = _documents[idx];
    _documents[idx] = doc.copyWith(
      status: newStatus,
      consultantFeedback: consultantFeedback.trim(),
      feedbackApprovedForClient: visibleToClient,
    );

    final app = _applications.firstWhere((a) => a.id == doc.applicationId);
    if (visibleToClient) {
      _pushNotification(
        recipientRole: 'CLIENT',
        recipientUserId: app.clientId,
        applicationId: doc.applicationId,
        type: NotificationType.documentReview,
        title: newStatus == DocumentStatus.approved
            ? '${doc.title} Approved'
            : '${doc.title}: Correction Needed',
        body: consultantFeedback.trim(),
      );
    }
    notifyListeners();
  }

  /// FR-47: Voice comment on document feedback by either Consultant or Client.
  void addDocumentVoiceComment({
    required String docId,
    required int durationSeconds,
    required String transcript,
  }) {
    final idx = _documents.indexWhere((d) => d.id == docId);
    if (idx == -1 || currentUser == null) return;
    final doc = _documents[idx];
    final roleLabel = currentUser!.role == UserRole.consultant
        ? 'Consultant'
        : 'Client';

    final comment = DocumentVoiceComment(
      id: 'vc-${DateTime.now().millisecondsSinceEpoch}',
      authorName: currentUser!.fullName,
      authorRole: roleLabel,
      durationSeconds: durationSeconds,
      transcript: transcript,
      createdAt: DateTime.now(),
    );

    _documents[idx] = doc.copyWith(
      voiceComments: [...doc.voiceComments, comment],
    );

    final app = _applications.firstWhere((a) => a.id == doc.applicationId);
    _pushNotification(
      recipientRole: currentUser!.role == UserRole.consultant
          ? 'CLIENT'
          : 'CONSULTANT',
      recipientUserId: currentUser!.role == UserRole.consultant
          ? app.clientId
          : null,
      applicationId: doc.applicationId,
      type: NotificationType.documentReview,
      title: 'New Voice Comment on ${doc.title}',
      body: '${currentUser!.fullName} added a ${durationSeconds}s voice note.',
    );
    notifyListeners();
  }

  // --- Direct Messaging (English/Urdu, Voice Notes, Files, Read Status) (FR-28 to FR-33, FR-46) ---

  void sendChatMessage({
    required String appId,
    required MessageType type,
    required String text,
    String language = 'EN',
    int? voiceDurationSec,
    String? attachmentName,
    String? attachmentSize,
  }) {
    if (currentUser == null) return;
    final now = DateTime.now();
    final roleLabel = currentUser!.role == UserRole.consultant
        ? 'Consultant'
        : 'Client';

    final msg = ChatMessage(
      id: 'msg-${now.millisecondsSinceEpoch}',
      applicationId: appId,
      senderId: currentUser!.id,
      senderName: currentUser!.fullName,
      senderRole: roleLabel,
      type: type,
      text: text.trim(),
      language: language,
      voiceDurationSec: voiceDurationSec,
      attachmentName: attachmentName,
      attachmentSize: attachmentSize,
      isRead: false,
      sentAt: now,
    );
    _messages.add(msg);

    apiClient.emitSocketMessage({
      'id': msg.id,
      'applicationId': appId,
      'senderName': msg.senderName,
      'textContent': msg.text,
    });

    final app = _applications.firstWhere((a) => a.id == appId);
    final preview = switch (type) {
      MessageType.voice => 'Sent a voice message (${voiceDurationSec ?? 8}s)',
      MessageType.file => 'Sent file: $attachmentName',
      _ => msg.text,
    };

    _pushNotification(
      recipientRole: currentUser!.role == UserRole.consultant
          ? 'CLIENT'
          : 'CONSULTANT',
      recipientUserId: currentUser!.role == UserRole.consultant
          ? app.clientId
          : null,
      applicationId: appId,
      type: NotificationType.message,
      title: 'New Message from ${currentUser!.fullName}',
      body: preview,
    );

    notifyListeners();
  }

  void markConversationRead(String appId) {
    if (currentUser == null) return;
    bool changed = false;
    for (int i = 0; i < _messages.length; i++) {
      if (_messages[i].applicationId == appId &&
          _messages[i].senderId != currentUser!.id &&
          !_messages[i].isRead) {
        _messages[i] = _messages[i].copyWith(isRead: true);
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  // --- In-App AI Chatbot & Consultant Handoff (FR-34 to FR-39) ---

  void sendChatbotQuery(String query) {
    if (query.trim().isEmpty) return;
    final now = DateTime.now();
    _chatbotHistory.add(
      ChatbotMessage(
        id: 'cb-u-${now.millisecondsSinceEpoch}',
        isUser: true,
        text: query.trim(),
        timestamp: now,
      ),
    );

    final reply = ChatbotEngine.generateReply(query, isUrduUi: isUrdu);
    final botMsg = ChatbotMessage(
      id: 'cb-b-${now.millisecondsSinceEpoch + 1}',
      isUser: false,
      text: reply.text,
      isAmbiguousClarification: reply.isAmbiguousClarification,
      requiresConsultantHandoff: reply.requiresConsultantHandoff,
      originalQuery: query.trim(),
      timestamp: now.add(const Duration(milliseconds: 200)),
    );
    _chatbotHistory.add(botMsg);

    // If critical query detected, automatically alert the consultant as requested!
    if (reply.requiresConsultantHandoff) {
      final app = selectedApplication;
      if (app != null) {
        _createChatbotHandoff(
          app: app,
          query: query.trim(),
          botMessageId: botMsg.id,
          autoTriggered: true,
        );
      }
    }
    notifyListeners();
  }

  void handOffChatbotToConsultant(String botMessageId) {
    final idx = _chatbotHistory.indexWhere((m) => m.id == botMessageId);
    if (idx == -1) return;
    final msg = _chatbotHistory[idx];
    if (msg.handedOff) return;
    final app = selectedApplication;
    if (app == null) return;

    _createChatbotHandoff(
      app: app,
      query: msg.originalQuery ?? msg.text,
      botMessageId: botMessageId,
      autoTriggered: false,
    );
    notifyListeners();
  }

  void _createChatbotHandoff({
    required VisaApplication app,
    required String query,
    required String botMessageId,
    required bool autoTriggered,
  }) {
    final now = DateTime.now();
    final idx = _chatbotHistory.indexWhere((m) => m.id == botMessageId);
    if (idx != -1) {
      _chatbotHistory[idx] = _chatbotHistory[idx].copyWith(handedOff: true);
    }

    final record = ChatbotHandoffRecord(
      id: 'ho-${now.millisecondsSinceEpoch}',
      applicationId: app.id,
      clientName: app.clientName,
      query: query,
      contextSummary:
          '${app.visaCategory} (${app.destinationCountry}) • Current Stage: ${app.currentStageKey}',
      createdAt: now,
    );
    _chatbotHandoffs.insert(0, record);

    _messages.add(
      ChatMessage(
        id: 'msg-ho-${now.millisecondsSinceEpoch}',
        applicationId: app.id,
        senderId: app.clientId,
        senderName: app.clientName,
        senderRole: 'Client',
        type: MessageType.chatbotHandoff,
        text: 'Chatbot Critical Escalation: "$query"',
        language: isUrdu ? 'UR' : 'EN',
        isRead: false,
        sentAt: now,
      ),
    );

    _pushNotification(
      recipientRole: 'CONSULTANT',
      applicationId: app.id,
      type: NotificationType.chatbotHandoff,
      title: autoTriggered
          ? 'Critical Chatbot Alert (${app.clientName})'
          : 'Chatbot Handoff Request',
      body: 'Client asked: "$query" — Consultant review required.',
    );
  }

  void resolveHandoff(String handoffId) {
    final idx = _chatbotHandoffs.indexWhere((h) => h.id == handoffId);
    if (idx == -1) return;
    _chatbotHandoffs[idx] = _chatbotHandoffs[idx].copyWith(isResolved: true);
    notifyListeners();
  }

  // --- Apostille 15-Minute AI Appointment Slot Automation ---

  void _startApostilleMonitorTimer() {
    _apostilleCountdownTimer?.cancel();
    _apostilleCountdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!apostilleAutoMonitorEnabled) return;
      if (secondsUntilNextApostilleCheck > 1) {
        secondsUntilNextApostilleCheck--;
      } else {
        secondsUntilNextApostilleCheck = 15 * 60;
        runApostillePortalCheck(simulateSlotOpen: false);
      }
      notifyListeners();
    });
  }

  void toggleApostilleAutoMonitor(bool enabled) {
    apostilleAutoMonitorEnabled = enabled;
    notifyListeners();
  }

  void runApostillePortalCheck({
    bool simulateSlotOpen = false,
    String? targetAppId,
  }) {
    final now = DateTime.now();
    lastApostilleCheckAt = now;
    secondsUntilNextApostilleCheck = 15 * 60;

    final app = targetAppId != null
        ? _applications.firstWhere((a) => a.id == targetAppId)
        : (_applications.isNotEmpty ? _applications.first : null);
    if (app == null) return;

    final log = ApostilleCheckLog(
      id: 'apl-${now.millisecondsSinceEpoch}',
      applicationId: app.id,
      checkedAt: now,
      slotAvailable: simulateSlotOpen,
      message: simulateSlotOpen
          ? 'SLOT OPEN: MOFA Apostille Islamabad/Lahore appointment slots detected!'
          : 'Checked apostille.mofa.gov.pk — No open slots yet. Next check in 15 mins.',
    );
    _apostilleLogs.insert(0, log);

    if (simulateSlotOpen) {
      _pushNotification(
        recipientRole: 'CONSULTANT',
        applicationId: app.id,
        type: NotificationType.apostilleSlotOpen,
        title: 'Apostille Appointment Slot OPEN!',
        body:
            'AI Monitor detected open MOFA Apostille slots for ${app.clientName} (${app.caseCode}). Book immediately!',
      );
    }
    notifyListeners();
  }

  // --- Notifications ---

  void markNotificationRead(String id) {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx != -1) {
      _notifications[idx] = _notifications[idx].copyWith(isRead: true);
      notifyListeners();
    }
  }

  void markAllNotificationsRead() {
    final uid = currentUser?.id;
    final roleTag = currentUser?.role == UserRole.consultant
        ? 'CONSULTANT'
        : 'CLIENT';
    for (int i = 0; i < _notifications.length; i++) {
      final n = _notifications[i];
      if (n.recipientRole == 'ALL' ||
          n.recipientUserId == uid ||
          (n.recipientRole == roleTag && n.recipientUserId == null)) {
        _notifications[i] = n.copyWith(isRead: true);
      }
    }
    notifyListeners();
  }

  void dismissBanner() {
    activeBannerNotification = null;
    _bannerDismissTimer?.cancel();
    notifyListeners();
  }

  void _pushNotification({
    required String recipientRole,
    String? recipientUserId,
    String? applicationId,
    required NotificationType type,
    required String title,
    required String body,
  }) {
    final notif = AppNotification(
      id: 'notif-${DateTime.now().millisecondsSinceEpoch}',
      recipientRole: recipientRole,
      recipientUserId: recipientUserId,
      applicationId: applicationId,
      type: type,
      title: title,
      body: body,
      isRead: false,
      createdAt: DateTime.now(),
    );
    _notifications.insert(0, notif);

    // Show live in-app real-time notification banner
    activeBannerNotification = notif;
    _bannerDismissTimer?.cancel();
    _bannerDismissTimer = Timer(const Duration(seconds: 5), () {
      activeBannerNotification = null;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _apostilleCountdownTimer?.cancel();
    _bannerDismissTimer?.cancel();
    apiClient.disposeSocket();
    super.dispose();
  }

  // --- Realistic Initial Seed Data ---

  void _seedInitialData() {
    final now = DateTime.now();

    // 3 Consultants (matching FYP team!)
    _users.addAll([
      const AppUser(
        id: 'con-1',
        fullName: 'Syeda Muskan Haider',
        email: 'muskan@visaassist.pk',
        role: UserRole.consultant,
        phone: '+92 300 4120091',
        specialization: 'EU Study & Apostille Lead',
        password: 'password123',
      ),
      const AppUser(
        id: 'con-2',
        fullName: 'Ammara Asghar',
        email: 'ammara@visaassist.pk',
        role: UserRole.consultant,
        phone: '+92 321 8840122',
        specialization: 'Work & Family Reunion Specialist',
        password: 'password123',
      ),
      const AppUser(
        id: 'con-3',
        fullName: 'Laiba Azam',
        email: 'laiba@visaassist.pk',
        role: UserRole.consultant,
        phone: '+92 333 9912044',
        specialization: 'MOFA, Notary & Embassy Prep',
        password: 'password123',
      ),
      // 2 Clients
      const AppUser(
        id: 'cli-1',
        fullName: 'Hamza Tariq',
        email: 'hamza.tariq@gmail.com',
        role: UserRole.client,
        phone: '+92 312 7788991',
        cnicNumber: '34201-5519823-1',
        passportNumber: 'PK7721940',
        isActive: true,
        password: 'password123',
      ),
      const AppUser(
        id: 'cli-2',
        fullName: 'Ayesha Siddiqui',
        email: 'ayesha.siddiqui@gmail.com',
        role: UserRole.client,
        phone: '+92 345 1122334',
        cnicNumber: '35202-8831029-4',
        passportNumber: 'PK9081123',
        isActive: false,
        inviteToken: 'VA-2099',
        inviteOtp: '482910',
      ),
    ]);

    // Application 1: Hamza Tariq - Germany Study Visa (at Apostille Attestation stage)
    _applications.add(
      VisaApplication(
        id: 'app-1',
        caseCode: 'VA-EU-2026-101',
        clientId: 'cli-1',
        clientName: 'Hamza Tariq',
        clientEmail: 'hamza.tariq@gmail.com',
        visaCategory: 'Study Visa',
        destinationCountry: 'Germany',
        assignedConsultantIds: const ['con-1', 'con-3'],
        currentStageKey: 'APOSTILLE_ATTESTATION',
        stages: [
          ApplicationStageState(
            stageKey: 'FILE_CHECKING',
            title: 'File Checking',
            urduTitle: 'فائل چیکنگ',
            status: StageStatus.completed,
            notes: 'All 5 core files reviewed; Birth Certificate spelling corrected.',
            updatedAt: now.subtract(const Duration(days: 5)),
            updatedBy: 'Syeda Muskan Haider',
          ),
          ApplicationStageState(
            stageKey: 'NOTARY_PUBLIC_STAMP',
            title: 'Notary Public Stamp',
            urduTitle: 'نوٹری پبلک اسٹیمپ',
            status: StageStatus.completed,
            notes:
                'Notary public stamps completed for Birth Certificate & FRC.',
            updatedAt: now.subtract(const Duration(days: 4)),
            updatedBy: 'Laiba Azam',
          ),
          ApplicationStageState(
            stageKey: 'MOFA_GENERAL_ATTESTATION',
            title: 'MOFA General Attestation',
            urduTitle: 'موفا جنرل تصدیق',
            status: StageStatus.completed,
            notes: 'MOFA general attestation stamp verified.',
            updatedAt: now.subtract(const Duration(days: 2)),
            updatedBy: 'Laiba Azam',
          ),
          ApplicationStageState(
            stageKey: 'APOSTILLE_ATTESTATION',
            title: 'Apostille Attestation',
            urduTitle: 'اپوسٹیل تصدیق',
            status: StageStatus.inProgress,
            notes: 'AI Monitor checking MOFA Apostille slots every 15 minutes.',
            updatedAt: now.subtract(const Duration(hours: 2)),
            updatedBy: 'Syeda Muskan Haider',
          ),
          ApplicationStageState(
            stageKey: 'TRANSLATION',
            title: 'Translation',
            urduTitle: 'ترجمہ (ٹرانسلیشن)',
            status: StageStatus.pending,
            notes: 'German certified translation queued after Apostille.',
            updatedAt: now.subtract(const Duration(days: 5)),
            updatedBy: 'Syeda Muskan Haider',
          ),
          ApplicationStageState(
            stageKey: 'FILE_PREPARATION',
            title: 'File Preparation',
            urduTitle: 'فائل کی تیاری',
            status: StageStatus.pending,
            notes: '',
            updatedAt: now.subtract(const Duration(days: 5)),
            updatedBy: 'Syeda Muskan Haider',
          ),
          ApplicationStageState(
            stageKey: 'COMPLETION',
            title: 'Completion',
            urduTitle: 'تکمیل',
            status: StageStatus.pending,
            notes: '',
            updatedAt: now.subtract(const Duration(days: 5)),
            updatedBy: 'Syeda Muskan Haider',
          ),
        ],
        stageHistory: [
          StageHistoryEntry(
            id: 'sh-1',
            stageTitle: 'MOFA General Attestation',
            statusLabel: 'Completed',
            note: 'MOFA stamps verified on original certificates.',
            changedBy: 'Laiba Azam',
            timestamp: now.subtract(const Duration(days: 2)),
          ),
          StageHistoryEntry(
            id: 'sh-2',
            stageTitle: 'Apostille Attestation',
            statusLabel: 'In Progress',
            note: '15-min AI appointment monitor enabled.',
            changedBy: 'Syeda Muskan Haider',
            timestamp: now.subtract(const Duration(hours: 2)),
          ),
        ],
        auditLogs: [
          AuditLogEntry(
            id: 'aud-1',
            action: 'AI_VERIFICATION_RUN',
            details: 'Cross-document check flagged Birth Certificate spelling mismatch.',
            actorName: 'AI Service',
            timestamp: now.subtract(const Duration(days: 5)),
          ),
          AuditLogEntry(
            id: 'aud-2',
            action: 'MULTI_CONSULTANT_ASSIGNED',
            details:
                'Assigned Syeda Muskan Haider & Laiba Azam to VA-EU-2026-101.',
            actorName: 'Syeda Muskan Haider',
            timestamp: now.subtract(const Duration(days: 6)),
          ),
        ],
        createdAt: now.subtract(const Duration(days: 7)),
      ),
    );

    // Application 2: Ayesha Siddiqui - Italy Family Reunion Visa
    _applications.add(
      VisaApplication(
        id: 'app-2',
        caseCode: 'VA-EU-2026-102',
        clientId: 'cli-2',
        clientName: 'Ayesha Siddiqui',
        clientEmail: 'ayesha.siddiqui@gmail.com',
        visaCategory: 'Family Reunion Visa',
        destinationCountry: 'Italy',
        assignedConsultantIds: const ['con-2', 'con-1'],
        currentStageKey: 'FILE_CHECKING',
        stages: AppConstants.workflowStages
            .map(
              (s) => ApplicationStageState(
                stageKey: s.key,
                title: s.title,
                urduTitle: s.urduTitle,
                status: s.key == 'FILE_CHECKING'
                    ? StageStatus.inProgress
                    : StageStatus.pending,
                notes: s.key == 'FILE_CHECKING'
                    ? 'Pending client activation & Nikkah Nama / FRC upload.'
                    : '',
                updatedAt: now.subtract(const Duration(days: 1)),
                updatedBy: 'Ammara Asghar',
              ),
            )
            .toList(),
        stageHistory: [
          StageHistoryEntry(
            id: 'sh-3',
            stageTitle: 'File Checking',
            statusLabel: 'In Progress',
            note: 'Client invitation email sent (Token: VA-2099, OTP: 482910).',
            changedBy: 'Ammara Asghar',
            timestamp: now.subtract(const Duration(days: 1)),
          ),
        ],
        auditLogs: [
          AuditLogEntry(
            id: 'aud-3',
            action: 'CLIENT_INVITED',
            details:
                'Invitation email dispatched to ayesha.siddiqui@gmail.com.',
            actorName: 'Ammara Asghar',
            timestamp: now.subtract(const Duration(days: 1)),
          ),
        ],
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    );

    // Seed Documents for App 1 (including realistic Birth Certificate, Nikkah Nama, FRC, CNIC, Passport!)
    _documents.addAll([
      VisaDocument(
        id: 'doc-1',
        applicationId: 'app-1',
        docType: 'PASSPORT',
        title: 'Passport',
        status: DocumentStatus.approved,
        consultantFeedback: 'Passport bio page clear and valid until 2030.',
        feedbackApprovedForClient: true,
        versions: [
          DocumentVersion(
            versionNumber: 1,
            fileName: 'hamza_passport_bio.pdf',
            fileSizeLabel: '1.4 MB',
            uploadedAt: now.subtract(const Duration(days: 6)),
            uploadedBy: 'Hamza Tariq',
          ),
        ],
        extractedFields: const ExtractedDocFields(
          docType: 'PASSPORT',
          docLabel: 'Passport',
          fullName: 'Hamza Tariq',
          fatherOrSpouseName: 'Tariq Mahmood',
          dateOfBirth: '1999-05-14',
          identityNumber: 'PK7721940',
          issueOrExpiryDate: '2030-08-20',
        ),
      ),
      VisaDocument(
        id: 'doc-2',
        applicationId: 'app-1',
        docType: 'ID_CARD',
        title: 'ID Card (CNIC)',
        status: DocumentStatus.approved,
        consultantFeedback: 'CNIC matches Passport spelling & DOB.',
        feedbackApprovedForClient: true,
        versions: [
          DocumentVersion(
            versionNumber: 1,
            fileName: 'hamza_cnic_front_back.jpg',
            fileSizeLabel: '920 KB',
            uploadedAt: now.subtract(const Duration(days: 6)),
            uploadedBy: 'Hamza Tariq',
          ),
        ],
        extractedFields: const ExtractedDocFields(
          docType: 'ID_CARD',
          docLabel: 'ID Card (CNIC)',
          fullName: 'Hamza Tariq',
          fatherOrSpouseName: 'Tariq Mahmood',
          dateOfBirth: '1999-05-14',
          identityNumber: '34201-5519823-1',
          issueOrExpiryDate: '2031-01-10',
        ),
      ),
      VisaDocument(
        id: 'doc-3',
        applicationId: 'app-1',
        docType: 'BIRTH_CERTIFICATE',
        title: 'Birth Certificate',
        status: DocumentStatus.needsCorrection,
        consultantFeedback: 'AI flagged spelling difference ("Hmza Tariq") and DOB discrepancy (1999-05-15). Please upload corrected NADRA Birth Certificate.',
        feedbackApprovedForClient: true,
        versions: [
          DocumentVersion(
            versionNumber: 1,
            fileName: 'birth_cert_old_scan.jpg',
            fileSizeLabel: '1.1 MB',
            uploadedAt: now.subtract(const Duration(days: 6)),
            uploadedBy: 'Hamza Tariq',
          ),
        ],
        voiceComments: [
          DocumentVoiceComment(
            id: 'vc-1',
            authorName: 'Syeda Muskan Haider',
            authorRole: 'Consultant',
            durationSeconds: 14,
            transcript: 'Hamza, aap ke Birth Certificate mein spelling "Hmza" aur date 15 May likhi hai, isko NADRA se theek karwa kar upload karein.',
            createdAt: now.subtract(const Duration(days: 5)),
          ),
        ],
        extractedFields: const ExtractedDocFields(
          docType: 'BIRTH_CERTIFICATE',
          docLabel: 'Birth Certificate',
          fullName: 'Hmza Tariq',
          fatherOrSpouseName: 'Tariq Mehmood',
          dateOfBirth: '1999-05-15',
          identityNumber: 'BC-GUJ-88120',
          issueOrExpiryDate: '2018-04-02',
        ),
      ),
      VisaDocument(
        id: 'doc-4',
        applicationId: 'app-1',
        docType: 'FRC',
        title: 'FRC (Family Registration)',
        status: DocumentStatus.aiPreScreened,
        versions: [
          DocumentVersion(
            versionNumber: 1,
            fileName: 'nadra_frc_family.pdf',
            fileSizeLabel: '1.8 MB',
            uploadedAt: now.subtract(const Duration(days: 5)),
            uploadedBy: 'Hamza Tariq',
          ),
        ],
        extractedFields: const ExtractedDocFields(
          docType: 'FRC',
          docLabel: 'FRC (Family Registration)',
          fullName: 'Hamza Tariq',
          fatherOrSpouseName: 'Tariq Mahmood',
          dateOfBirth: '1999-05-14',
          identityNumber: 'FRC-34201-9921',
          issueOrExpiryDate: '2026-09-01',
        ),
      ),
      VisaDocument(
        id: 'doc-5',
        applicationId: 'app-1',
        docType: 'NIKKAH_NAMA',
        title: 'Nikkah Nama',
        status: DocumentStatus.aiPreScreened,
        versions: [
          DocumentVersion(
            versionNumber: 1,
            fileName: 'nikkah_nama_mrc.pdf',
            fileSizeLabel: '2.1 MB',
            uploadedAt: now.subtract(const Duration(days: 5)),
            uploadedBy: 'Hamza Tariq',
          ),
        ],
        extractedFields: const ExtractedDocFields(
          docType: 'NIKKAH_NAMA',
          docLabel: 'Nikkah Nama',
          fullName: 'Hamza Tariq',
          fatherOrSpouseName: 'Tariq Mahmood',
          dateOfBirth: '1999-05-14',
          identityNumber: 'NN-4410-2025',
          issueOrExpiryDate: '2025-11-18',
        ),
      ),
    ]);

    // Generate initial AI verification report for App 1
    _aiReports.add(
      AiVerificationEngine.analyzeDocuments(
        applicationId: 'app-1',
        documents: documentsForApplication('app-1'),
      ),
    );

    // Seed Chat Messages (English + Urdu + Voice Note + File)
    _messages.addAll([
      ChatMessage(
        id: 'm-1',
        applicationId: 'app-1',
        senderId: 'con-1',
        senderName: 'Syeda Muskan Haider',
        senderRole: 'Consultant',
        type: MessageType.text,
        text: 'Welcome Hamza! Please upload your Birth Certificate, Nikkah Nama, FRC, CNIC and Passport so our AI + consultant team can verify consistency.',
        language: 'EN',
        isRead: true,
        sentAt: now.subtract(const Duration(days: 6)),
      ),
      ChatMessage(
        id: 'm-2',
        applicationId: 'app-1',
        senderId: 'cli-1',
        senderName: 'Hamza Tariq',
        senderRole: 'Client',
        type: MessageType.text,
        text: 'جی میڈم، میں نے تمام دستاویزات اپ لوڈ کر دی ہیں۔ براہ کرم چیک کر لیں۔',
        language: 'UR',
        isRead: true,
        sentAt: now.subtract(const Duration(days: 5, hours: 3)),
      ),
      ChatMessage(
        id: 'm-3',
        applicationId: 'app-1',
        senderId: 'con-3',
        senderName: 'Laiba Azam',
        senderRole: 'Consultant',
        type: MessageType.voice,
        text: 'MOFA general attestation complete ho gai hai, ab Apostille slot check ho raha hai.',
        language: 'UR',
        voiceDurationSec: 12,
        isRead: true,
        sentAt: now.subtract(const Duration(hours: 4)),
      ),
      ChatMessage(
        id: 'm-4',
        applicationId: 'app-1',
        senderId: 'con-1',
        senderName: 'Syeda Muskan Haider',
        senderRole: 'Consultant',
        type: MessageType.file,
        text: 'Attached Germany Embassy Student Checklist PDF',
        language: 'EN',
        attachmentName: 'Germany_Study_Checklist_2026.pdf',
        attachmentSize: '420 KB',
        isRead: false,
        sentAt: now.subtract(const Duration(hours: 1)),
      ),
    ]);

    // Seed Appointment & Apostille Logs
    _appointments.add(
      AppointmentRecord(
        id: 'apt-1',
        applicationId: 'app-1',
        title: 'MOFA Apostille & German Embassy Pre-Check',
        status: AppointmentStatus.notScheduled,
        requirements: const [
          'Original Passport & CNIC',
          'MOFA Attested Birth Certificate & FRC',
          'German Certified Translation',
        ],
        notes: 'AI Monitor is checking MOFA Apostille portal every 15 minutes.',
        updatedAt: now.subtract(const Duration(hours: 2)),
      ),
    );

    lastApostilleCheckAt = now.subtract(const Duration(minutes: 4));
    secondsUntilNextApostilleCheck = 11 * 60;
    _apostilleLogs.add(
      ApostilleCheckLog(
        id: 'apl-1',
        applicationId: 'app-1',
        checkedAt: lastApostilleCheckAt!,
        slotAvailable: false,
        message: 'Checked apostille.mofa.gov.pk — No open slots yet. Next check in 15 mins.',
      ),
    );

    // Seed Invitation Email preview for Ayesha
    sentInvitationEmails.add({
      'to': 'ayesha.siddiqui@gmail.com',
      'clientName': 'Ayesha Siddiqui',
      'token': 'VA-2099',
      'otp': '482910',
      'link': 'https://visaassist.app/activate?token=VA-2099&email=ayesha.siddiqui@gmail.com',
      'caseCode': 'VA-EU-2026-102',
    });

    // Seed Chatbot welcome message (identical for all clients)
    _chatbotHistory.add(
      ChatbotMessage(
        id: 'cb-welcome',
        isUser: false,
        text: 'Hello! I am the Visa Assist General Information Chatbot. Ask me anything about EU Study, Visit, Family Reunion, or Work visas, Notary/MOFA/Apostille stages, or required documents (in English or Urdu). If your query is critical or specific to your personal case, I will notify your consultant right away!',
        timestamp: now,
      ),
    );

    // Seed Notifications
    _notifications.addAll([
      AppNotification(
        id: 'n-1',
        recipientRole: 'CONSULTANT',
        applicationId: 'app-1',
        type: NotificationType.documentReview,
        title: 'AI Flagged Spelling & DOB Discrepancy',
        body: 'Birth Certificate in VA-EU-2026-101 needs consultant review.',
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      AppNotification(
        id: 'n-2',
        recipientRole: 'CLIENT',
        recipientUserId: 'cli-1',
        applicationId: 'app-1',
        type: NotificationType.stageUpdate,
        title: 'Stage Updated: Apostille Attestation',
        body: 'MOFA General Attestation completed. Now monitoring Apostille appointment.',
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
    ]);
  }
}
