import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/visa_logo.dart';
import '../../models/user_model.dart';
import '../../services/app_state.dart';
import '../client/client_shell.dart';
import '../consultant/consultant_shell.dart';
import 'client_activation_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Toggle between Consultant and Client
  UserRole _selectedRole = UserRole.consultant;

  // Consultant Sub-state: Login vs Sign Up
  bool _isConsultantSignUp = false;

  // Controllers for Login
  final _emailController = TextEditingController(text: 'muskan@visaassist.pk');
  final _passwordController = TextEditingController(text: 'password123');
  bool _obscurePassword = true;

  // Controllers for Consultant Sign Up
  final _signUpNameController = TextEditingController();
  final _signUpEmailController = TextEditingController();
  final _signUpPhoneController = TextEditingController();
  final _signUpSpecController = TextEditingController(text: 'EU Study & Apostille Lead');
  final _signUpPasswordController = TextEditingController();
  final _signUpConfirmController = TextEditingController();
  bool _obscureSignUpPassword = true;

  String? _errorText;
  String? _successText;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _signUpNameController.dispose();
    _signUpEmailController.dispose();
    _signUpPhoneController.dispose();
    _signUpSpecController.dispose();
    _signUpPasswordController.dispose();
    _signUpConfirmController.dispose();
    super.dispose();
  }

  void _switchRole(UserRole role) {
    if (_selectedRole == role) return;
    setState(() {
      _selectedRole = role;
      _isConsultantSignUp = false;
      _errorText = null;
      _successText = null;

      // Set default demo email depending on role
      if (role == UserRole.consultant) {
        _emailController.text = 'muskan@visaassist.pk';
        _passwordController.text = 'password123';
      } else {
        _emailController.text = 'hamza.tariq@gmail.com';
        _passwordController.text = 'password123';
      }
    });
  }

  Future<void> _handleSignIn() async {
    setState(() {
      _errorText = null;
      _successText = null;
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() => _errorText = 'Please enter both email and password.');
      return;
    }

    final state = context.read<AppState>();
    final err = await state.loginWithCredentials(email, password);

    if (err != null) {
      setState(() => _errorText = err);
      return;
    }

    // Role safety check
    if (state.currentUser != null && state.currentUser!.role != _selectedRole) {
      final actualRoleName = state.currentUser!.role == UserRole.consultant
          ? 'Consultant'
          : 'Client';
      setState(() {
        _errorText =
            'This account belongs to a $actualRoleName. Please switch to the $actualRoleName tab.';
      });
      state.logout();
      return;
    }

    _navigateToHome(state.currentUser!.role);
  }

  Future<void> _handleConsultantSignUp() async {
    setState(() {
      _errorText = null;
      _successText = null;
    });

    final name = _signUpNameController.text.trim();
    final email = _signUpEmailController.text.trim();
    final phone = _signUpPhoneController.text.trim();
    final spec = _signUpSpecController.text.trim();
    final password = _signUpPasswordController.text;
    final confirm = _signUpConfirmController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      setState(() => _errorText = 'Full Name, Email, and Password are required.');
      return;
    }

    if (!email.contains('@')) {
      setState(() => _errorText = 'Please enter a valid email address.');
      return;
    }

    if (password.length < 6) {
      setState(() => _errorText = 'Password must be at least 6 characters long.');
      return;
    }

    if (password != confirm) {
      setState(() => _errorText = 'Passwords do not match.');
      return;
    }

    final state = context.read<AppState>();
    final err = await state.registerConsultantAccount(
      fullName: name,
      email: email,
      password: password,
      phone: phone,
      specialization: spec,
    );

    if (err != null) {
      setState(() => _errorText = err);
      return;
    }

    _navigateToHome(UserRole.consultant);
  }

  Future<void> _quickDemo(UserRole role) async {
    final state = context.read<AppState>();
    await state.quickDemoLogin(role);
    if (!mounted) return;
    _navigateToHome(role);
  }

  void _navigateToHome(UserRole role) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => role == UserRole.consultant
            ? const ConsultantShell()
            : const ClientShell(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = AppStrings(state.isUrdu);

    return Scaffold(
      backgroundColor: AppTheme.surfaceBg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // App Header & Urdu Language Switcher
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: VisaLogo(size: 46, showWordmark: true),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => state.toggleLanguage(),
                        icon: const Icon(Icons.translate_rounded, size: 17),
                        label: Text(state.isUrdu ? 'English' : 'اردو'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Main Auth Container
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: AppTheme.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppTheme.maroonBorder),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.maroon.withValues(alpha: 0.06),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // --- Role Toggle Bar (Consultant vs Client) ---
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppTheme.maroonBorder),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _RoleToggleButton(
                                  icon: Icons.badge_outlined,
                                  title: s.text('Consultant', 'کنسلٹنٹ'),
                                  isSelected:
                                      _selectedRole == UserRole.consultant,
                                  onTap: () => _switchRole(UserRole.consultant),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: _RoleToggleButton(
                                  icon: Icons.person_outline_rounded,
                                  title: s.text('Client', 'کلائنٹ'),
                                  isSelected: _selectedRole == UserRole.client,
                                  onTap: () => _switchRole(UserRole.client),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Form Section depends on Role & Consultant Sub-mode
                        if (_selectedRole == UserRole.consultant) ...[
                          if (!_isConsultantSignUp)
                            _buildConsultantLoginForm(s)
                          else
                            _buildConsultantSignUpForm(s),
                        ] else ...[
                          _buildClientLoginForm(s),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Quick Demo Access Section
                  Text(
                    s.text('Quick Demo Access', 'فوری ڈیمو رسائی'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _QuickRoleCard(
                          icon: Icons.badge_rounded,
                          title: s.text('Consultant Demo', 'کنسلٹنٹ ڈیمو'),
                          subtitle: 'Syeda Muskan Haider',
                          onTap: () => _quickDemo(UserRole.consultant),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _QuickRoleCard(
                          icon: Icons.person_rounded,
                          title: s.text('Client Demo', 'کلائنٹ ڈیمو'),
                          subtitle: 'Hamza Tariq (Active)',
                          onTap: () => _quickDemo(UserRole.client),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- Consultant Login View ---
  Widget _buildConsultantLoginForm(AppStrings s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          s.text('Consultant Portal', 'کنسلٹنٹ پورٹل'),
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: AppTheme.maroonDark,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          s.text(
            'Sign in to manage client files, AI reports & Apostille slots',
            'کلائنٹ فائلز، اے آئی رپورٹس اور اپوسٹائل سلاٹس کے انتظام کے لیے لاگ ان کریں',
          ),
          style: const TextStyle(
            fontSize: 13,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: s.text('Official Email (@visaassist.pk)', 'سرکاری ای میل ایڈریس'),
            hintText: 'name@visaassist.pk',
            prefixIcon: const Icon(Icons.email_outlined),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _passwordController,
          obscureText: _obscurePassword,
          decoration: InputDecoration(
            labelText: s.text('Password', 'پاس ورڈ'),
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            suffixIcon: IconButton(
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ),
        ),
        _buildAlerts(),
        const SizedBox(height: 18),
        ElevatedButton.icon(
          onPressed: _handleSignIn,
          icon: const Icon(Icons.login_rounded, size: 18),
          label: Text(s.text('Sign In as Consultant', 'کنسلٹنٹ لاگ ان کریں')),
        ),
        const SizedBox(height: 14),
        Center(
          child: TextButton.icon(
            onPressed: () {
              setState(() {
                _isConsultantSignUp = true;
                _errorText = null;
                _successText = null;
              });
            },
            icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
            label: Text(
              s.text(
                'New Consultant? Register Here',
                'نیا کنسلٹنٹ؟ یہاں رجسٹر کریں',
              ),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  // --- Consultant Sign Up View ---
  Widget _buildConsultantSignUpForm(AppStrings s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          s.text('New Consultant Registration', 'نئے کنسلٹنٹ کی رجسٹریشن'),
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: AppTheme.maroonDark,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          s.text(
            'Create your official consultant profile to manage EU applications',
            'یورپی ویزا درخواستوں کے لیے اپنا سرکاری پروفائل بنائیں',
          ),
          style: const TextStyle(
            fontSize: 13,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _signUpNameController,
          decoration: InputDecoration(
            labelText: s.text('Full Name', 'پورا نام'),
            prefixIcon: const Icon(Icons.badge_outlined),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _signUpEmailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: s.text('Official Email (@visaassist.pk / gmail)', 'سرکاری ای میل ایڈریس'),
            hintText: 'name@visaassist.pk',
            prefixIcon: const Icon(Icons.email_outlined),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _signUpPhoneController,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: s.text('Phone Number', 'فون نمبر'),
            hintText: '+92 300 1234567',
            prefixIcon: const Icon(Icons.phone_outlined),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _signUpSpecController,
          decoration: InputDecoration(
            labelText: s.text('Specialization', 'مہارت / شعبہ'),
            hintText: 'EU Study & Apostille Lead',
            prefixIcon: const Icon(Icons.work_outline_rounded),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _signUpPasswordController,
          obscureText: _obscureSignUpPassword,
          decoration: InputDecoration(
            labelText: s.text('Password (min 6 chars)', 'پاس ورڈ (کم از کم 6 حروف)'),
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            suffixIcon: IconButton(
              onPressed: () => setState(
                  () => _obscureSignUpPassword = !_obscureSignUpPassword),
              icon: Icon(
                _obscureSignUpPassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _signUpConfirmController,
          obscureText: _obscureSignUpPassword,
          decoration: InputDecoration(
            labelText: s.text('Confirm Password', 'پاس ورڈ کی تصدیق کریں'),
            prefixIcon: const Icon(Icons.lock_reset_rounded),
          ),
        ),
        _buildAlerts(),
        const SizedBox(height: 18),
        ElevatedButton.icon(
          onPressed: _handleConsultantSignUp,
          icon: const Icon(Icons.how_to_reg_rounded, size: 18),
          label: Text(s.text('Create Consultant Account', 'اکاؤنٹ بنائیں')),
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton.icon(
            onPressed: () {
              setState(() {
                _isConsultantSignUp = false;
                _errorText = null;
                _successText = null;
              });
            },
            icon: const Icon(Icons.arrow_back_rounded, size: 16),
            label: Text(
              s.text('Already registered? Sign In', 'پہلے سے رجسٹرڈ ہیں؟ لاگ ان کریں'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  // --- Client Login View ---
  Widget _buildClientLoginForm(AppStrings s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          s.text('Client Portal', 'کلائنٹ پورٹل'),
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: AppTheme.maroonDark,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          s.text(
            'Sign in to track your 7 visa stages, upload documents & chat',
            'اپنے ویزا کے 7 مراحل دیکھنے اور دستاویزات اپ لوڈ کرنے کے لیے لاگ ان کریں',
          ),
          style: const TextStyle(
            fontSize: 13,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: s.text('Client Email Address', 'کلائنٹ ای میل ایڈریس'),
            hintText: 'hamza.tariq@gmail.com',
            prefixIcon: const Icon(Icons.alternate_email_rounded),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _passwordController,
          obscureText: _obscurePassword,
          decoration: InputDecoration(
            labelText: s.text('Password', 'پاس ورڈ'),
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            suffixIcon: IconButton(
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ),
        ),
        _buildAlerts(),
        const SizedBox(height: 18),
        ElevatedButton.icon(
          onPressed: _handleSignIn,
          icon: const Icon(Icons.login_rounded, size: 18),
          label: Text(s.text('Sign In as Client', 'کلائنٹ لاگ ان کریں')),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const ClientActivationScreen(),
              ),
            );
          },
          icon: const Icon(
            Icons.mark_email_read_outlined,
            size: 18,
          ),
          label: Text(
            s.text(
              'Have an Invite Link / OTP? Activate Account',
              'ای میل دعوت نامہ / کوڈ ملا ہے؟ اکاؤنٹ ایکٹیویٹ کریں',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAlerts() {
    if (_errorText != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.dangerTint,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.danger.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.error_outline_rounded,
                  color: AppTheme.danger, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _errorText!,
                  style: const TextStyle(
                    color: AppTheme.danger,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (_successText != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.successTint,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.success.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.check_circle_outline_rounded,
                  color: AppTheme.success, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _successText!,
                  style: const TextStyle(
                    color: AppTheme.success,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

/// Custom Toggle Pill for switching between Consultant and Client
class _RoleToggleButton extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool isSelected;
  final VoidCallback onTap;

  const _RoleToggleButton({
    required this.icon,
    required this.title,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.maroon : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.maroon.withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? AppTheme.white : AppTheme.textSecondary,
            ),
            const SizedBox(width: 7),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
                color: isSelected ? AppTheme.white : AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickRoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickRoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.maroonBorder),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.maroonTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppTheme.maroon, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
