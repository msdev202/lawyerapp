import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/constants/route_names.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../data/repositories/lawyer_repository.dart';
import '../shared/widgets/primary_button.dart';
import '../shared/widgets/app_text_field.dart';
import '../shared/widgets/otp_input.dart';
import '../../core/utils/enums.dart';

/// Single-screen lawyer registration flow — no navigation hops.
///
/// Stage 1 (phone)   : enter phone number → Send OTP
/// Stage 2 (otp)     : enter the 6-digit OTP → verified right here
/// Stage 3 (details) : fill basic details + optional profile photo →
///                     POST /lawyer/signup → profileComplete
enum _Stage { phone, otp, details }

class LawyerRegisterScreen extends ConsumerStatefulWidget {
  const LawyerRegisterScreen({super.key});

  @override
  ConsumerState<LawyerRegisterScreen> createState() =>
      _LawyerRegisterScreenState();
}

class _LawyerRegisterScreenState extends ConsumerState<LawyerRegisterScreen> {
  final _lawyerRepo = LawyerRepository();

  final _phoneFormKey   = GlobalKey<FormState>();
  final _detailsFormKey = GlobalKey<FormState>();

  final _phoneCtrl   = TextEditingController();
  final _nameCtrl    = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl    = TextEditingController();
  final _stateCtrl   = TextEditingController();
  final _pincodeCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String _gender = 'Male';
  DateTime? _dob;

  // ── Profile photo state ───────────────────────────────────────────────────
  File? _profilePhotoFile;
  bool _isUploadingPhoto = false;
  String? _uploadedPhotoUrl; // S3 URL after upload

  _Stage _stage = _Stage.phone;
  String _otpCode = '';
  bool _verifying      = false;
  String? _verifiedPhone;

  @override
  void dispose() {
    _nameCtrl.dispose(); _phoneCtrl.dispose(); _addressCtrl.dispose();
    _cityCtrl.dispose(); _stateCtrl.dispose(); _pincodeCtrl.dispose();
    _passwordCtrl.dispose(); _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  // ── Profile photo picker & upload ─────────────────────────────────────────

  Future<void> _pickAndUploadPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 800,
    );
    if (picked == null) return;

    setState(() {
      _profilePhotoFile = File(picked.path);
      _uploadedPhotoUrl = null;
      _isUploadingPhoto = true;
    });

    try {
      final fileName = picked.name.isNotEmpty
          ? picked.name
          : picked.path.split('/').last;
      final ext = fileName.contains('.')
          ? fileName.split('.').last.toLowerCase()
          : 'jpg';
      final contentType = (ext == 'png') ? 'image/png' : 'image/jpeg';

      final url = await _lawyerRepo.uploadDocument(
        fileName: fileName,
        filePath: picked.path,
        contentType: contentType,
        folder: 'lawyer-profile-photos',
      );

      if (!mounted) return;
      setState(() {
        _uploadedPhotoUrl = url;
        _isUploadingPhoto = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isUploadingPhoto = false;
        _profilePhotoFile = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Photo upload failed: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  // ── Stage 1: send OTP ─────────────────────────────────────────────────────

  Future<void> _sendOtp() async {
    if (!_phoneFormKey.currentState!.validate()) return;

    await ref.read(authProvider.notifier).sendOtp(
      phone: _phoneCtrl.text.trim(),
      role: UserRole.lawyer,
    );

    if (!mounted) return;
    final auth = ref.read(authProvider);

    if (auth.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error!), backgroundColor: AppColors.danger),
      );
      return;
    }

    setState(() {
      _stage = auth.isLoggedIn ? _Stage.details : _Stage.otp;
      if (auth.isLoggedIn) _verifiedPhone = _phoneCtrl.text.trim();
    });
  }

  // ── Stage 2: verify OTP ───────────────────────────────────────────────────

  Future<void> _verifyOtp() async {
    if (_otpCode.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter the 6-digit OTP')));
      return;
    }

    setState(() => _verifying = true);

    final ok = await ref.read(authProvider.notifier).verifyOtp(_otpCode);
    if (!mounted) return;

    if (!ok) {
      setState(() => _verifying = false);
      final err = ref.read(authProvider).error ?? 'Invalid OTP';
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err), backgroundColor: AppColors.danger));
      return;
    }

    setState(() {
      _verifying = false;
      _verifiedPhone = _phoneCtrl.text.trim();
      _stage = _Stage.details;
    });
  }

  Future<void> _resendOtp() async {
    await ref.read(authProvider.notifier).sendOtp(
      phone: _phoneCtrl.text.trim(),
      role: UserRole.lawyer,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('OTP resent!')));
  }

  // ── Stage 3: submit details ───────────────────────────────────────────────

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
    if (!_detailsFormKey.currentState!.validate()) return;
    if (_dob == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select date of birth')));
      return;
    }
    if (_isUploadingPhoto) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please wait, photo is uploading...')));
      return;
    }
    if (_uploadedPhotoUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile photo is required. Please upload a photo.'),
            backgroundColor: AppColors.danger,
          ));
      return;
    }

    final ok = await ref.read(authProvider.notifier).registerLawyer(
      fullName: _nameCtrl.text.trim(),
      phone: _verifiedPhone!,
      gender: _gender,
      dob: _dob!.toIso8601String().substring(0, 10),
      address: _addressCtrl.text.trim(),
      city: _cityCtrl.text.trim(),
      state_: _stateCtrl.text.trim(),
      pincode: _pincodeCtrl.text.trim(),
      password: _passwordCtrl.text,
      profilePhoto: _uploadedPhotoUrl, // ✅ null if not uploaded — skipped in API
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

  // ── Back navigation ───────────────────────────────────────────────────────

  void _handleBack() {
    switch (_stage) {
      case _Stage.phone:
        context.pop();
        break;
      case _Stage.otp:
        setState(() => _stage = _Stage.phone);
        break;
      case _Stage.details:
        setState(() => _stage = _Stage.otp);
        break;
    }
  }

  String get _headerTitle {
    switch (_stage) {
      case _Stage.phone:   return 'Lawyer Registration';
      case _Stage.otp:     return 'Verify Phone';
      case _Stage.details: return 'Complete Profile';
    }
  }

  String get _headerSubtitle {
    switch (_stage) {
      case _Stage.phone:   return 'Step 1 of 3 — Verify phone';
      case _Stage.otp:     return 'Enter the OTP sent to your number';
      case _Stage.details: return 'Basic personal details';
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
                  onTap: _handleBack,
                  child: const Icon(Icons.arrow_back_ios_rounded,
                      color: AppColors.white, size: 20),
                ),
                const SizedBox(width: 16),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_headerTitle,
                      style: AppTextStyles.heading2.copyWith(color: AppColors.white)),
                  Text(_headerSubtitle,
                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.navyChip)),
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
                child: _buildStageContent(isBusy),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStageContent(bool isBusy) {
    if (_stage == _Stage.phone) {
      return Form(key: _phoneFormKey, child: _phoneForm(isBusy));
    } else if (_stage == _Stage.otp) {
      return _otpStage(isBusy);
    } else {
      return Form(key: _detailsFormKey, child: _detailsForm(isBusy));
    }
  }

  // ── Stage 1 UI ────────────────────────────────────────────────────────────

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

  // ── Stage 2 UI ────────────────────────────────────────────────────────────

  Widget _otpStage(bool isBusy) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 8),
      Text('Verify your number', style: AppTextStyles.heading3),
      const SizedBox(height: 4),
      Row(children: [
        Expanded(
          child: Text(
            'Enter the 6-digit code sent to +91 ${_phoneCtrl.text.trim()}',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.slate500),
          ),
        ),
        GestureDetector(
          onTap: () => setState(() => _stage = _Stage.phone),
          child: Text('Change',
              style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.navyButton, fontWeight: FontWeight.w700)),
        ),
      ]),
      const SizedBox(height: 28),
      OtpInput(
        onChanged: (otp) => setState(() => _otpCode = otp),
        onCompleted: (otp) => setState(() => _otpCode = otp),
      ),
      const SizedBox(height: 28),
      GoldButton(
        label: _verifying ? 'Verifying...' : 'Verify & Continue',
        onPressed: (_verifying || _otpCode.length < 6) ? null : _verifyOtp,
      ),
      const SizedBox(height: 16),
      Center(
        child: TextButton(
          onPressed: isBusy ? null : _resendOtp,
          child: Text('Resend OTP',
              style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.navyButton, fontWeight: FontWeight.w700)),
        ),
      ),
    ],
  );

  // ── Stage 3 UI ────────────────────────────────────────────────────────────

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
          Text('+91 $_verifiedPhone verified',
              style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.success, fontWeight: FontWeight.w600)),
        ]),
      ),

      // ── Profile Photo Upload ──────────────────────────────────────────────
      Text('Profile Photo', style: AppTextStyles.heading4),
      const SizedBox(height: 4),
      Text('Required — clients will see this on your profile',
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.slate500)),
      const SizedBox(height: 12),
      Center(
        child: GestureDetector(
          onTap: _isUploadingPhoto ? null : _pickAndUploadPhoto,
          child: Stack(
            children: [
              CircleAvatar(
                radius: 52,
                backgroundColor: AppColors.slate100,
                backgroundImage: _profilePhotoFile != null
                    ? FileImage(_profilePhotoFile!)
                    : null,
                child: _profilePhotoFile == null
                    ? const Icon(Icons.person_rounded,
                    size: 48, color: AppColors.slate500)
                    : null,
              ),
              // Upload / loading indicator badge
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: _uploadedPhotoUrl != null
                        ? AppColors.success
                        : AppColors.navyButton,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.white, width: 2),
                  ),
                  child: _isUploadingPhoto
                      ? const Padding(
                    padding: EdgeInsets.all(6),
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.white),
                  )
                      : Icon(
                    _uploadedPhotoUrl != null
                        ? Icons.check_rounded
                        : Icons.camera_alt_rounded,
                    size: 16,
                    color: AppColors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 6),
      Center(
        child: Text(
          _isUploadingPhoto
              ? 'Uploading...'
              : _uploadedPhotoUrl != null
              ? 'Photo uploaded ✓'
              : 'Tap to upload photo',
          style: AppTextStyles.bodySmall.copyWith(
            color: _uploadedPhotoUrl != null
                ? AppColors.success
                : AppColors.slate500,
          ),
        ),
      ),
      const SizedBox(height: 20),

      // Full Name
      AppTextField(
        label: 'Full Name',
        controller: _nameCtrl,
        textCapitalization: TextCapitalization.words,
        hint: 'Adv. Priya Sharma',
        validator: (v) => Validators.required(v, 'Full name'),
      ),
      const SizedBox(height: 14),

      // Gender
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
            const Icon(Icons.calendar_today_rounded,
                size: 18, color: AppColors.slate500),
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
      const SizedBox(height: 14),

      AppTextField(
        label: 'Password',
        controller: _passwordCtrl,
        hint: 'At least 8 characters',
        obscureText: _obscurePassword,
        validator: Validators.password,
        suffixIcon: IconButton(
          icon: Icon(
            _obscurePassword
                ? Icons.visibility_off_rounded
                : Icons.visibility_rounded,
            color: AppColors.slate500,
            size: 20,
          ),
          onPressed: () =>
              setState(() => _obscurePassword = !_obscurePassword),
        ),
      ),
      const SizedBox(height: 14),

      AppTextField(
        label: 'Confirm Password',
        controller: _confirmPasswordCtrl,
        hint: 'Re-enter your password',
        obscureText: _obscureConfirmPassword,
        validator: Validators.confirmPassword(_passwordCtrl.text),
        suffixIcon: IconButton(
          icon: Icon(
            _obscureConfirmPassword
                ? Icons.visibility_off_rounded
                : Icons.visibility_rounded,
            color: AppColors.slate500,
            size: 20,
          ),
          onPressed: () => setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword),
        ),
      ),
      const SizedBox(height: 28),

      GoldButton(
        label: isBusy
            ? 'Registering...'
            : _isUploadingPhoto
            ? 'Uploading photo...'
            : 'Continue to Step 2',
        onPressed: (isBusy || _isUploadingPhoto) ? null : _submit,
      ),
      const SizedBox(height: 20),
    ],
  );
}