import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:beej2bazaar_mobile/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/auth_controller.dart';
import '../../../data/services/api_client.dart';
import '../../core/theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.initialSignUp = false});

  final bool initialSignUp;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();

  late bool _isSignUp;
  bool _otpSent = false;
  bool _submitting = false;
  String? _error;
  String? _info;

  @override
  void initState() {
    super.initState();
    _isSignUp = widget.initialSignUp;
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  String? _validateEmail() {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) {
      return 'Please enter your email address.';
    }
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(email)) {
      return 'Please enter a valid email address.';
    }
    return null;
  }

  Future<void> _sendOtp() async {
    final emailError = _validateEmail();
    if (emailError != null) {
      setState(() {
        _error = emailError;
        _info = null;
      });
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
      _info = null;
    });

    final auth = context.read<AuthController>();
    final email = _emailCtrl.text.trim();

    try {
      await auth.requestEmailOtp(email: email);
      if (mounted) {
        setState(() {
          _otpSent = true;
          _info = 'An OTP code has been sent to $email.';
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.statusCode == 404
              ? 'Email OTP is not enabled on the server yet. Please deploy the /auth/email-otp endpoints.'
              : e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Failed to send OTP. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _verifyOtp() async {
    final otp = _otpCtrl.text.trim();
    if (otp.length < 6 || otp.length > 8) {
      setState(() {
        _error = 'Please enter the OTP code sent to your email.';
        _info = null;
      });
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
      _info = null;
    });

    final auth = context.read<AuthController>();
    final email = _emailCtrl.text.trim();

    try {
      await auth.verifyEmailOtp(email: email, otp: otp);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.statusCode == 404
              ? 'Email OTP verification is not enabled on the server yet.'
              : e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Invalid or expired OTP. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _toggleMode() {
    setState(() {
      _isSignUp = !_isSignUp;
      _otpSent = false;
      _otpCtrl.clear();
      _error = null;
      _info = null;
    });
  }

  void _changeEmail() {
    setState(() {
      _otpSent = false;
      _otpCtrl.clear();
      _error = null;
      _info = null;
    });
  }

  InputDecoration _fieldDecoration({
    required String hintText,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hintText,
      filled: true,
      fillColor: AppTheme.pureWhite,
      prefixIcon: Icon(icon, color: AppTheme.walnutBrown),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide:
            BorderSide(color: AppTheme.walnutBrown.withValues(alpha: 0.15)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide:
            BorderSide(color: AppTheme.walnutBrown.withValues(alpha: 0.15)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppTheme.emerald, width: 1.8),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final auth = context.watch<AuthController>();

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.bottleGreen,
              AppTheme.emerald,
              AppTheme.bottleGreen
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: AppTheme.pureWhite.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButton<String>(
                      value: auth.localeCode,
                      dropdownColor: AppTheme.bottleGreen,
                      iconEnabledColor: AppTheme.pureWhite,
                      style: const TextStyle(
                        color: AppTheme.pureWhite,
                        fontWeight: FontWeight.w700,
                      ),
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(value: 'en', child: Text('English')),
                        DropdownMenuItem(value: 'hi', child: Text('हिन्दी')),
                        DropdownMenuItem(value: 'mr', child: Text('मराठी')),
                      ],
                      onChanged: (val) {
                        if (val != null) auth.setLocale(val);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Column(
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.pureWhite,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/images/app_logo.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.appTitle,
                      style: const TextStyle(
                        color: AppTheme.pureWhite,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'FARMER SUITABILITY & DECISIONS',
                      style: TextStyle(
                        color: AppTheme.bone,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.3,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppTheme.bone,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _isSignUp ? 'Create Account' : 'Sign In',
                        style: const TextStyle(
                          color: AppTheme.bottleGreen,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _isSignUp
                            ? 'Enter your email address to receive an OTP code — no password needed.'
                            : 'Sign in quickly with an OTP sent to your email — no password to remember.',
                        style: const TextStyle(
                          color: AppTheme.walnutBrown,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'EMAIL ADDRESS',
                        style: TextStyle(
                          color: AppTheme.walnutBrown,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _emailCtrl,
                        enabled: !_submitting && !_otpSent,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        textInputAction: _otpSent
                            ? TextInputAction.next
                            : TextInputAction.done,
                        onSubmitted: (_) {
                          if (!_otpSent) _sendOtp();
                        },
                        decoration: _fieldDecoration(
                          hintText: 'name@example.com',
                          icon: Icons.mail_outline,
                        ),
                      ),
                      if (_otpSent) ...[
                        const SizedBox(height: 16),
                        const Text(
                          'EMAIL OTP CODE',
                          style: TextStyle(
                            color: AppTheme.walnutBrown,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _otpCtrl,
                          enabled: !_submitting,
                          keyboardType: TextInputType.number,
                          maxLength: 8,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _verifyOtp(),
                          decoration: _fieldDecoration(
                            hintText: 'Enter code from email',
                            icon: Icons.mark_email_read_outlined,
                          ).copyWith(counterText: ''),
                        ),
                      ],
                      if (_info != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.emerald.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color:
                                    AppTheme.emerald.withValues(alpha: 0.28)),
                          ),
                          child: Text(
                            _info!,
                            style: const TextStyle(
                              color: AppTheme.emerald,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.vermilion.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color:
                                    AppTheme.vermilion.withValues(alpha: 0.28)),
                          ),
                          child: Text(
                            _error!,
                            style: const TextStyle(
                              color: AppTheme.vermilion,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.tangerine,
                          disabledBackgroundColor:
                              AppTheme.tangerine.withValues(alpha: 0.7),
                          foregroundColor: AppTheme.pureWhite,
                          disabledForegroundColor: AppTheme.pureWhite,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: _submitting
                            ? null
                            : (_otpSent ? _verifyOtp : _sendOtp),
                        child: _submitting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: AppTheme.pureWhite,
                                ),
                              )
                            : Text(
                                _otpSent
                                    ? 'VERIFY & CONTINUE'
                                    : (_isSignUp
                                        ? 'SEND REGISTRATION OTP'
                                        : 'SEND OTP'),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.9,
                                ),
                              ),
                      ),
                      if (_otpSent) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            TextButton(
                              onPressed: _submitting ? null : _changeEmail,
                              child: const Text('Change Email'),
                            ),
                            TextButton(
                              onPressed: _submitting ? null : _sendOtp,
                              child: const Text('Resend OTP'),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                      TextButton(
                        style: TextButton.styleFrom(
                            foregroundColor: AppTheme.emerald),
                        onPressed: _submitting ? null : _toggleMode,
                        child: Text(
                          _isSignUp
                              ? 'Already have an account? Sign In'
                              : 'New to Agrinex? Create Account',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 13),
                        ),
                      ),
                    ],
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
