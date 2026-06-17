import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/constants/route_names.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../shared/widgets/primary_button.dart';
import '../shared/widgets/app_text_field.dart';
import '../../core/utils/enums.dart';

/// Step 1: Collect phone → send OTP → OtpScreen.
/// Step 2: After OTP verified, collect full details → register → profileComplete.
class LawyerRegisterScreen extends ConsumerStatefulWidget {
  /// Passed back from OtpScreen when OTP is verified.
  final String? verifiedPhone;

  const LawyerRegisterScreen({super.key, this.verifiedPhone});

  @override
  ConsumerState<LawyerRegisterScreen> createState() =>
      _LawyerRegisterScreenState();
}

class _LawyerRegisterScreenState extends ConsumerState<LawyerRegisterScreen> {
  final _formKey    = GlobalKey<FormState>();
  final _phoneCtrl  = TextEditingController();
  final _nameCtrl   = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl   = TextEditingController();
  final _stateCtrl  = TextEditingController();
  final _pincodeCtrl = TextEditingController();
  String _gender = 'Male';
  DateTime? _dob;

  bool get _otpVerified => widget.verifiedPhone != null;

  @override
  void initState() {
    super.initState();
    if (widget.verifiedPhone != null) {
      _phoneCtrl.text = widget.verifiedPhone!;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _phoneCtrl.dispose(); _addressCtrl.dispose();
    _cityCtrl.dispose(); _stateCtrl.dispose(); _pincodeCtrl.dispose();
    super.dispose();
  }

  // ── Step 1: send OTP ─────────────────────────────────────────────────────

  Future<void> _sendOtp() async {
    if (!_formKey.currentState!.validate()) return;

    await ref.read(authProvider.notifier).sendOtp(
      phone: _phoneCtrl.text.trim(),
      role: UserRole.lawyer,
    );

    if (!mounted) return;

    final auth = ref.read(authProvider);

    if (auth.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.error!),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    print("CODE SENT SUCCESS");
    print("NAVIGATING TO OTP");

    context.push(
      RouteNames.otpVerify,
      extra: {
        'phone': _phoneCtrl.text.trim(),
        'role': UserRole.lawyer.name,
      },
    );
  }

  // ── Step 2: register after OTP verified ──────────────────────────────────

  Future<void> _pickDob() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(1990),
      firstDate: DateTime(1950),
      lastDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
    );
    if (picked != null) setState(() => _dob = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_dob == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select date of birth')));
      return;
    }

    final ok = await ref.read(authProvider.notifier).registerLawyer(
      fullName: _nameCtrl.text.trim(),
      phone: widget.verifiedPhone!,
      gender: _gender,
      dob: _dob!.toIso8601String().substring(0, 10),
      address: _addressCtrl.text.trim(),
      city: _cityCtrl.text.trim(),
      state_: _stateCtrl.text.trim(),
      pincode: _pincodeCtrl.text.trim(),
    );

    if (!mounted) return;
    if (ok) {
      context.go(RouteNames.profileComplete);
    } else {
      final err = ref.read(authProvider).error ?? 'Registration failed';
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err), backgroundColor: AppColors.danger));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final isBusy = auth.isLoading;

    return Scaffold(
      backgroundColor: AppColors.navyPrimary,
      body: Column(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              child: Row(children: [
                GestureDetector(
                  onTap: () => context.pop(),
                  child: const Icon(Icons.arrow_back_ios_rounded,
                      color: AppColors.white, size: 20),
                ),
                const SizedBox(width: 16),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    _otpVerified ? 'Complete Profile' : 'Lawyer Registration',
                    style: AppTextStyles.heading2.copyWith(color: AppColors.white),
                  ),
                  Text(
                    _otpVerified ? 'Basic personal details' : 'Step 1 of 3 — Verify phone',
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.navyChip),
                  ),
                ]),
              ]),
            ),
          ),
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: _otpVerified ? _detailsForm(isBusy) : _phoneForm(isBusy),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Phone form (Step 1) ───────────────────────────────────────────────────

  Widget _phoneForm(bool isBusy) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 8),
      Text('Enter your phone number', style: AppTextStyles.heading3),
      const SizedBox(height: 4),
      Text('We\'ll send a one-time OTP to verify your number.',
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.slate500)),
      const SizedBox(height: 24),
      AppTextField(
        label: 'Phone Number',
        controller: _phoneCtrl,
        keyboardType: TextInputType.phone,
        prefixText: '+91 ',
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(10),
        ],
        validator: Validators.phone,
      ),
      const SizedBox(height: 28),
      GoldButton(
        label: isBusy ? 'Sending OTP...' : 'Send OTP',
        onPressed: isBusy ? null : _sendOtp,
      ),
      const SizedBox(height: 16),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text('Already have an account? ', style: AppTextStyles.bodyMedium),
        GestureDetector(
          onTap: () => context.go(RouteNames.login),
          child: Text('Login',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.gold,
                fontWeight: FontWeight.w700,
              )),
        ),
      ]),
      const SizedBox(height: 16),
    ],
  );

  // ── Details form (Step 2) ─────────────────────────────────────────────────

  Widget _detailsForm(bool isBusy) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // Verified phone badge
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: AppColors.successLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.success.withOpacity(0.4)),
        ),
        child: Row(children: [
          const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 18),
          const SizedBox(width: 10),
          Text('+91 ${widget.verifiedPhone} verified',
              style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.success, fontWeight: FontWeight.w600)),
        ]),
      ),

      AppTextField(
        label: 'Full Name',
        controller: _nameCtrl,
        textCapitalization: TextCapitalization.words,
        hint: 'Adv. Priya Sharma',
        validator: (v) => Validators.required(v, 'Full name'),
      ),
      const SizedBox(height: 14),

      // Gender selector
      Text('Gender', style: AppTextStyles.heading4),
      const SizedBox(height: 8),
      Row(children: ['Male', 'Female', 'Other'].map((g) => Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _gender = g),
          child: Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: _gender == g ? AppColors.navyButton : AppColors.slate100,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(child: Text(g,
                style: AppTextStyles.bodySmall.copyWith(
                    color: _gender == g ? AppColors.white : AppColors.slate500,
                    fontWeight: FontWeight.w600))),
          ),
        ),
      )).toList()),
      const SizedBox(height: 16),

      // DOB
      Text('Date of Birth', style: AppTextStyles.heading4),
      const SizedBox(height: 8),
      GestureDetector(
        onTap: _pickDob,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.slate100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(children: [
            const Icon(Icons.calendar_today_rounded, size: 18, color: AppColors.slate500),
            const SizedBox(width: 10),
            Text(
              _dob == null
                  ? 'Select date of birth'
                  : '${_dob!.day}/${_dob!.month}/${_dob!.year}',
              style: AppTextStyles.bodyMedium.copyWith(
                  color: _dob == null ? AppColors.slate500 : AppColors.slate900),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 16),

      AppTextField(
        label: 'Address',
        controller: _addressCtrl,
        hint: 'MG Road, Bengaluru',
        maxLines: 2,
        validator: (v) => Validators.required(v, 'Address'),
      ),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(
          child: AppTextField(
            label: 'City',
            controller: _cityCtrl,
            hint: 'Bangalore',
            textCapitalization: TextCapitalization.words,
            validator: (v) => Validators.required(v, 'City'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: AppTextField(
            label: 'State',
            controller: _stateCtrl,
            hint: 'Karnataka',
            textCapitalization: TextCapitalization.words,
            validator: (v) => Validators.required(v, 'State'),
          ),
        ),
      ]),
      const SizedBox(height: 14),
      AppTextField(
        label: 'Pincode',
        controller: _pincodeCtrl,
        hint: '560001',
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(6),
        ],
        validator: Validators.pincode,
      ),
      const SizedBox(height: 28),

      GoldButton(
        label: isBusy ? 'Registering...' : 'Continue to Step 2',
        onPressed: isBusy ? null : _submit,
      ),
      const SizedBox(height: 20),
    ],
  );
}