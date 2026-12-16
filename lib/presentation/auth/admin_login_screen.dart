import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../bloc/auth/admin_auth_cubit.dart';
import '../../bloc/auth/admin_auth_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import 'package:sharingwalaadmin/widgets/view_revision.dart';

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _viewRevision = ViewRevision();

  static const _otpLength = 6;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _otpController = TextEditingController();

  bool _obscurePassword = true;
  String? _tempToken;

  /// Where the code was sent, as the server reports it (masked). Never a
  /// made-up number.
  String _maskedPhone = '';

  // Resend OTP countdown
  Timer? _resendTimer;
  int _resendCountdown = 30;
  bool _canResend = false;

  String get _sentTo => _maskedPhone.isNotEmpty ? _maskedPhone : 'your registered phone number';

  @override
  void dispose() {
    _viewRevision.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _otpController.dispose();
    _resendTimer?.cancel();
    super.dispose();
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    _viewRevision.update(() {
      _resendCountdown = 30;
      _canResend = false;
    });
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCountdown > 1) {
        _viewRevision.update(() => _resendCountdown--);
      } else {
        timer.cancel();
        _viewRevision.update(() {
          _resendCountdown = 0;
          _canResend = true;
        });
      }
    });
  }

  void _onLogin() {
    final email = _emailController.text.trim();
    // Passwords are sent exactly as typed: spaces can be part of a password.
    final password = _passwordController.text;

    if (email.isEmpty) {
      _showSnackbar('Please enter your admin email', isError: true);
      return;
    }
    if (!email.contains('@')) {
      _showSnackbar('That doesn\'t look like an email address', isError: true);
      return;
    }
    if (password.isEmpty) {
      _showSnackbar('Please enter your password', isError: true);
      return;
    }
    FocusScope.of(context).unfocus();
    context.read<AdminAuthCubit>().login(email: email, password: password);
  }

  void _onVerifyOtp() {
    final otp = _otpController.text.trim();
    if (otp.length != _otpLength) {
      _showSnackbar('Please enter the full $_otpLength-digit code', isError: true);
      return;
    }
    if (_tempToken == null || _tempToken!.isEmpty) {
      _showSnackbar('Your session expired. Please sign in again.', isError: true);
      _viewRevision.update(() => _tempToken = null);
      return;
    }
    context.read<AdminAuthCubit>().verifyOtp(tempToken: _tempToken!, otp: otp);
  }

  Future<void> _onResendOtp() async {
    if (!_canResend || _tempToken == null) return;
    _startResendTimer();
    final success = await context.read<AdminAuthCubit>().resendOtp(tempToken: _tempToken!);
    if (mounted) {
      _showSnackbar(
        success ? 'A new code was sent to $_sentTo' : 'Could not resend the code. Please try again.',
        isError: !success,
      );
    }
  }

  void _backToCredentials() {
    _resendTimer?.cancel();
    _viewRevision.update(() {
      _tempToken = null;
      _otpController.clear();
    });
    context.read<AdminAuthCubit>().cancelOtp();
  }

  void _showSnackbar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : AppColors.textDark,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _viewRevision,
    builder: (context, _, _) => _buildContent(context),
  );

  Widget _buildContent(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 960;

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: BlocConsumer<AdminAuthCubit, AdminAuthState>(
        listener: (context, state) {
          if (state is AdminAuthAuthenticated) {
            context.go('/dashboard');
          } else if (state is AdminAuthOtpRequired) {
            _viewRevision.update(() {
              _tempToken = state.tempToken;
              _maskedPhone = state.maskedPhone;
              _otpController.clear();
            });
            _startResendTimer();
            _showSnackbar(state.message.isNotEmpty ? state.message : 'Verification code sent to $_sentTo');
          } else if (state is AdminAuthError) {
            _showSnackbar(state.message, isError: true);
          }
        },
        builder: (context, state) {
          final isLoading = state is AdminAuthLoading;
          final isOtpStep = _tempToken != null && _tempToken!.isNotEmpty;

          final form = Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: isOtpStep ? _otpStep(isLoading) : _credentialsStep(isLoading, showLogo: !wide),
                ),
              ),
            ),
          );

          if (!wide) return SafeArea(child: form);
          return Row(
            children: [
              Expanded(flex: 5, child: _brandPanel()),
              Expanded(flex: 6, child: form),
            ],
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Brand panel (wide screens)
  // ---------------------------------------------------------------------------

  Widget _brandPanel() {
    Widget point(IconData icon, String title, String body) => Padding(
          padding: const EdgeInsets.only(bottom: 22),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: Icon(icon, color: const Color(0xFFA5B4FC), size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
                    const SizedBox(height: 3),
                    Text(body, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13, height: 1.45)),
                  ],
                ),
              ),
            ],
          ),
        );

    return Container(
      color: AppColors.sidebarDark,
      padding: const EdgeInsets.symmetric(horizontal: 56, vertical: 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _logo(40),
              const SizedBox(width: 12),
              const Text('SharingWala', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
            ],
          ),
          const Spacer(),
          const Text(
            'Run the platform\nwith confidence.',
            style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800, height: 1.2, letterSpacing: -0.5),
          ),
          const SizedBox(height: 14),
          const Text(
            'Verify drivers, follow rides, respond to safety reports and keep the community trusted, all from one place.',
            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 15, height: 1.5),
          ),
          const SizedBox(height: 36),
          point(Icons.verified_user_outlined, 'Driver & vehicle verification', 'Review documents and approve in a couple of clicks.'),
          point(Icons.alt_route_rounded, 'Ride oversight', 'See every ride, its passengers and its history.'),
          point(Icons.shield_outlined, 'Trust & safety', 'Act quickly on SOS alerts and user reports.'),
          const Spacer(),
          const Text('Authorised staff only. Every action is recorded in the audit log.',
              style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
        ],
      ),
    );
  }

  Widget _logo(double size) => ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.25),
        child: Image.asset(
          'assets/images/app_logo.png',
          width: size,
          height: size,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: AppColors.brand, borderRadius: BorderRadius.circular(size * 0.25)),
            child: Icon(Icons.bolt_rounded, color: AppColors.textDark, size: size * 0.55),
          ),
        ),
      );

  // ---------------------------------------------------------------------------
  // Step 1: email + password
  // ---------------------------------------------------------------------------

  Widget _credentialsStep(bool isLoading, {required bool showLogo}) {
    return Column(
      key: const ValueKey('credentials_step'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showLogo) ...[
          Align(alignment: Alignment.centerLeft, child: _logo(48)),
          const SizedBox(height: 24),
        ],
        Text('Sign in', style: AppTextStyles.h1),
        const SizedBox(height: 6),
        Text('Use your admin account to continue.', style: AppTextStyles.subtitle),
        const SizedBox(height: 28),
        _label('Email'),
        TextField(
          controller: _emailController,
          enabled: !isLoading,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email, AutofillHints.username],
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            hintText: 'you@sharingwala.com',
            prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
          ),
        ),
        const SizedBox(height: 16),
        _label('Password'),
        TextField(
          controller: _passwordController,
          enabled: !isLoading,
          obscureText: _obscurePassword,
          autofillHints: const [AutofillHints.password],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _onLogin(),
          decoration: InputDecoration(
            hintText: 'Your password',
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
            suffixIcon: IconButton(
              tooltip: _obscurePassword ? 'Show password' : 'Hide password',
              icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20),
              onPressed: () => _viewRevision.update(() => _obscurePassword = !_obscurePassword),
            ),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            onPressed: isLoading ? null : _onLogin,
            child: isLoading
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                : const Text('Continue', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            const Icon(Icons.lock_clock_outlined, size: 15, color: AppColors.textMuted),
            const SizedBox(width: 8),
            Expanded(
              child: Text('A one-time code will be sent to your phone to finish signing in.', style: AppTextStyles.caption),
            ),
          ],
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Step 2: one-time code
  // ---------------------------------------------------------------------------

  Widget _otpStep(bool isLoading) {
    return Column(
      key: const ValueKey('otp_step'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: isLoading ? null : _backToCredentials,
            icon: const Icon(Icons.arrow_back_rounded, size: 16),
            label: const Text('Back'),
            style: TextButton.styleFrom(foregroundColor: AppColors.textMuted, padding: EdgeInsets.zero),
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.sms_outlined, color: AppColors.primary, size: 26),
          ),
        ),
        const SizedBox(height: 20),
        Text('Check your phone', style: AppTextStyles.h1),
        const SizedBox(height: 6),
        Text.rich(
          TextSpan(
            style: AppTextStyles.subtitle,
            children: [
              const TextSpan(text: 'Enter the 6-digit code sent to '),
              TextSpan(text: _sentTo, style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w600)),
              const TextSpan(text: '.'),
            ],
          ),
        ),
        const SizedBox(height: 26),
        TextField(
          controller: _otpController,
          autofocus: true,
          enabled: !isLoading,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(_otpLength),
          ],
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 26, letterSpacing: 14, fontWeight: FontWeight.w700),
          onChanged: (v) {
            _viewRevision.refresh();
            // Submit automatically once all six digits are in.
            if (v.length == _otpLength && !isLoading) _onVerifyOtp();
          },
          onSubmitted: (_) => _onVerifyOtp(),
          decoration: const InputDecoration(
            hintText: '••••••',
            hintStyle: TextStyle(fontSize: 26, letterSpacing: 14, color: AppColors.lightBorder),
            contentPadding: EdgeInsets.symmetric(vertical: 16),
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            onPressed: (isLoading || _otpController.text.length != _otpLength) ? null : _onVerifyOtp,
            child: isLoading
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                : const Text('Verify and sign in', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: _canResend
              ? TextButton.icon(
                  onPressed: isLoading ? null : _onResendOtp,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Send a new code'),
                )
              : Text('You can request a new code in ${_resendCountdown}s', style: AppTextStyles.caption),
        ),
      ],
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600, color: AppColors.textDark)),
      );
}
