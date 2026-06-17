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

const List<String> indianStates = [
  'Andhra Pradesh','Arunachal Pradesh','Assam','Bihar','Chhattisgarh',
  'Goa','Gujarat','Haryana','Himachal Pradesh','Jharkhand','Karnataka',
  'Kerala','Madhya Pradesh','Maharashtra','Manipur','Meghalaya','Mizoram',
  'Nagaland','Odisha','Punjab','Rajasthan','Sikkim','Tamil Nadu','Telangana',
  'Tripura','Uttar Pradesh','Uttarakhand','West Bengal','Delhi',
];

/// Step 1: Collect phone, send OTP → navigate to OTP screen.
/// Step 2 (this screen re-used after OTP): collect full details, register.
///
/// Navigation:
///   Role selection → ClientRegisterScreen (phone entry)
///   → OtpScreen  → ClientRegisterScreen (details) [with phone pre-filled, otpVerified=true]
///   → clientHome
class ClientRegisterScreen extends ConsumerStatefulWidget {
  /// Phone passed back after OTP is verified so we can pre-fill & lock it.
  final String? verifiedPhone;

  const ClientRegisterScreen({super.key, this.verifiedPhone});

  @override
  ConsumerState<ClientRegisterScreen> createState() => _ClientRegisterScreenState();
}

class _ClientRegisterScreenState extends ConsumerState<ClientRegisterScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _phoneCtrl = TextEditingController();
  final _nameCtrl  = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _cityCtrl  = TextEditingController();
  final _pinCtrl   = TextEditingController();
  String? _selectedState;
  bool _loading = false;

  /// True once OTP has been verified and we are showing full detail form.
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
    _phoneCtrl.dispose(); _nameCtrl.dispose(); _emailCtrl.dispose();
    _cityCtrl.dispose(); _pinCtrl.dispose();
    super.dispose();
  }

  // ── Step 1: send OTP ─────────────────────────────────────────────────────

  Future<void> _sendOtp() async {
    if (!_formKey.currentState!.validate()) return;

    await ref.read(authProvider.notifier).sendOtp(
      phone: _phoneCtrl.text.trim(),
      role: UserRole.client,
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

    context.push(
      RouteNames.otpVerify,
      extra: {
        'phone': _phoneCtrl.text.trim(),
        'role': UserRole.client.name,
      },
    );
  }

  // ── Step 2: register after OTP verified ──────────────────────────────────

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedState == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select your state')));
      return;
    }
    setState(() => _loading = true);

    final ok = await ref.read(authProvider.notifier).registerClient(
      name: _nameCtrl.text.trim(),
      phone: widget.verifiedPhone!,
      city: _cityCtrl.text.trim(),
      state_: _selectedState!,
      pincode: _pinCtrl.text.trim(),
      email: _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (ok) {
      context.go(RouteNames.clientHome);
    } else {
      final err = ref.read(authProvider).error ?? 'Registration failed';
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err), backgroundColor: AppColors.danger));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final isBusy = auth.isLoading || _loading;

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
                    _otpVerified ? 'Complete Profile' : 'Create Account',
                    style: AppTextStyles.heading2.copyWith(color: AppColors.white),
                  ),
                  Text(
                    _otpVerified ? 'Fill in your details' : 'Register as a Client',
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

  // ── Phone entry form (Step 1) ─────────────────────────────────────────────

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
                color: AppColors.navyButton,
                fontWeight: FontWeight.w700,
              )),
        ),
      ]),
      const SizedBox(height: 16),
    ],
  );

  // ── Details form (Step 2 — after OTP verified) ────────────────────────────

  Widget _detailsForm(bool isBusy) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // Phone locked row
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        margin: const EdgeInsets.only(bottom: 18),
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
        validator: (v) => Validators.required(v, 'Full name'),
      ),
      const SizedBox(height: 14),
      AppTextField(
        label: 'Email Address (Optional)',
        controller: _emailCtrl,
        keyboardType: TextInputType.emailAddress,
        validator: Validators.email,
      ),
      const SizedBox(height: 14),
      // State dropdown
      DropdownButtonFormField<String>(
        value: _selectedState,
        items: indianStates
            .map((s) => DropdownMenuItem(value: s, child: Text(s)))
            .toList(),
        onChanged: (v) => setState(() => _selectedState = v),
        validator: (v) => v == null ? 'Please select your state' : null,
        decoration: const InputDecoration(labelText: 'State'),
        style: const TextStyle(
            fontSize: 15,
            color: AppColors.slate900,
            fontFamily: 'Poppins'),
      ),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(
          child: AppTextField(
            label: 'City',
            controller: _cityCtrl,
            textCapitalization: TextCapitalization.words,
            validator: (v) => Validators.required(v, 'City'),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 130,
          child: AppTextField(
            label: 'Pincode',
            controller: _pinCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            validator: Validators.pincode,
          ),
        ),
      ]),
      const SizedBox(height: 28),
      PrimaryButton(
        label: isBusy ? 'Creating Account...' : 'Create Account',
        onPressed: isBusy ? null : _register,
        isLoading: isBusy,
      ),
      const SizedBox(height: 16),
    ],
  );
}