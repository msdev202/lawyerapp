import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/constants/route_names.dart';
import '../../core/utils/enums.dart';
import '../../providers/auth_provider.dart';
import '../shared/widgets/primary_button.dart';

class OtpScreen extends ConsumerStatefulWidget {
  final String phone;
  final UserRole role;

  /// When true, the user came from LoginScreen (returning user).
  /// When false (default), they came from a register screen (new user).
  final bool isLogin;

  const OtpScreen({
    super.key,
    required this.phone,
    required this.role,
    this.isLogin = false,
  });

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final List<TextEditingController> _ctrls =
  List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _nodes = List.generate(6, (_) => FocusNode());

  String get _otp => _ctrls.map((c) => c.text).join();

  Future<void> _verify() async {
    if (_otp.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter the 6-digit OTP')));
      return;
    }

    final ok = await ref.read(authProvider.notifier).verifyOtp(_otp);
    if (!mounted) return;

    if (!ok) {
      final err = ref.read(authProvider).error ?? 'Invalid OTP';
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err), backgroundColor: AppColors.danger));
      return;
    }

    // ── Returning user (Login flow) ──────────────────────────────────────
    if (widget.isLogin) {
      final loggedIn = await ref
          .read(authProvider.notifier)
          .loginAfterOtp(role: widget.role);
      if (!mounted) return;

      if (!loggedIn) {
        final err = ref.read(authProvider).error ?? 'Account not found';
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(err), backgroundColor: AppColors.danger));
        // Go back to login so user can register instead
        context.go(RouteNames.login);
      }
      // Router redirect will handle navigation based on role + status
      return;
    }

    // ── New user (Register flow) ─────────────────────────────────────────
    if (widget.role == UserRole.lawyer) {
      context.pushReplacement(
        RouteNames.lawyerRegister,
        extra: {'verifiedPhone': widget.phone},
      );
    } else {
      context.pushReplacement(
        RouteNames.clientRegister,
        extra: {'verifiedPhone': widget.phone},
      );
    }
  }

  @override
  void dispose() {
    for (final c in _ctrls) c.dispose();
    for (final n in _nodes) n.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.slate900,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 16),
          Text('Verify OTP', style: AppTextStyles.heading1),
          const SizedBox(height: 8),
          Text(
            'Enter the 6-digit code sent to +91 ${widget.phone}',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate500),
          ),
          const SizedBox(height: 40),

          // 6-box OTP input
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(6, (i) => _OtpBox(
              controller: _ctrls[i],
              focusNode: _nodes[i],
              onChanged: (v) {
                if (v.isNotEmpty && i < 5) {
                  _nodes[i + 1].requestFocus();
                } else if (v.isEmpty && i > 0) {
                  _nodes[i - 1].requestFocus();
                }
                setState(() {});
              },
            )),
          ),
          const SizedBox(height: 40),

          GoldButton(
            label: auth.isLoading ? 'Verifying...' : 'Verify & Continue',
            onPressed: auth.isLoading ? null : _verify,
          ),
          const SizedBox(height: 20),

          Center(
            child: TextButton(
              onPressed: auth.isLoading
                  ? null
                  : () {
                ref.read(authProvider.notifier).sendOtp(
                  phone: widget.phone,
                  role: widget.role,
                );
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('OTP resent!')));
              },
              child: Text('Resend OTP',
                  style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.navyButton,
                      fontWeight: FontWeight.w700)),
            ),
          ),
        ]),
      ),
    );
  }
}

class _OtpBox extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final void Function(String) onChanged;
  const _OtpBox(
      {required this.controller,
        required this.focusNode,
        required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 46, height: 56,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        maxLength: 1,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: onChanged,
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: controller.text.isNotEmpty
              ? AppColors.navyChip
              : AppColors.slate100,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.navyButton, width: 2),
          ),
        ),
        style: AppTextStyles.heading3.copyWith(
            color: controller.text.isNotEmpty
                ? AppColors.navyButton
                : AppColors.slate900),
      ),
    );
  }
}
