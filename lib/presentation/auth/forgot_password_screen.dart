import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/validators.dart';
import '../shared/widgets/primary_button.dart';
import '../shared/widgets/app_text_field.dart';
import '../shared/widgets/otp_input.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  int _step = 0; // 0=phone, 1=otp, 2=new password
  final _phoneCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  final _confCtrl  = TextEditingController();
  bool _obscure1 = true, _obscure2 = true, _loading = false;

  void _next() async {
    setState(() => _loading = true);
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    setState(() { _loading = false; _step++; });
  }

  void _reset() async {
    if (_passCtrl.text != _confCtrl.text) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Passwords do not match')));
      return;
    }
    setState(() => _loading = true);
    await Future.delayed(const Duration(seconds: 1));
    if (!mounted) return;
    setState(() => _loading = false);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password reset successfully! Please login.')));
  }

  @override
  Widget build(BuildContext context) {
    final steps = ['Enter Phone', 'Verify OTP', 'New Password'];
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Forgot Password')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Step indicator
          Row(children: List.generate(steps.length, (i) {
            final active = i <= _step;
            return Expanded(child: Row(children: [
              Expanded(child: Column(children: [
                Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(
                    color: active ? AppColors.navyButton : AppColors.slate200,
                    shape: BoxShape.circle,
                  ),
                  child: Center(child: Text('${i+1}',
                      style: TextStyle(color: active ? AppColors.white : AppColors.slate500,
                          fontSize: 13, fontWeight: FontWeight.w700, fontFamily: 'Poppins'))),
                ),
                const SizedBox(height: 4),
                Text(steps[i], style: AppTextStyles.caption.copyWith(
                    color: active ? AppColors.navyButton : AppColors.slate500)),
              ])),
              if (i < steps.length - 1)
                Expanded(child: Container(height: 2,
                    color: i < _step ? AppColors.navyButton : AppColors.slate200)),
            ]));
          })),
          const SizedBox(height: 40),
          if (_step == 0) ...[
            Text('Enter your phone number', style: AppTextStyles.heading3),
            const SizedBox(height: 8),
            Text('We will send an OTP to verify your identity.', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate500)),
            const SizedBox(height: 24),
            AppTextField(label: 'Phone Number', controller: _phoneCtrl, keyboardType: TextInputType.phone, prefixText: '+91 ', validator: Validators.phone),
            const SizedBox(height: 24),
            PrimaryButton(label: 'Send OTP', onPressed: _next, isLoading: _loading),
          ] else if (_step == 1) ...[
            Text('Enter OTP', style: AppTextStyles.heading3),
            const SizedBox(height: 8),
            Text('Sent to +91 ${_phoneCtrl.text}', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate500)),
            const SizedBox(height: 40),
            OtpInput(onCompleted: (_) {}),
            const SizedBox(height: 32),
            PrimaryButton(label: 'Verify OTP', onPressed: _next, isLoading: _loading),
          ] else ...[
            Text('Set New Password', style: AppTextStyles.heading3),
            const SizedBox(height: 24),
            AppTextField(label: 'New Password', controller: _passCtrl, obscureText: _obscure1,
                validator: Validators.password,
                suffixIcon: IconButton(
                    icon: Icon(_obscure1 ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: AppColors.slate500),
                    onPressed: () => setState(() => _obscure1 = !_obscure1))),
            const SizedBox(height: 16),
            AppTextField(label: 'Confirm Password', controller: _confCtrl, obscureText: _obscure2,
                suffixIcon: IconButton(
                    icon: Icon(_obscure2 ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: AppColors.slate500),
                    onPressed: () => setState(() => _obscure2 = !_obscure2))),
            const SizedBox(height: 24),
            PrimaryButton(label: 'Reset Password', onPressed: _reset, isLoading: _loading),
          ],
        ]),
      ),
    );
  }
}
