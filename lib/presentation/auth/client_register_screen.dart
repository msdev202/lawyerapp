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
import '../../data/repositories/auth_repository.dart';
import '../shared/widgets/primary_button.dart';
import '../shared/widgets/app_text_field.dart';
import '../shared/widgets/otp_input.dart';
import '../../core/utils/enums.dart';

const List<String> indianStates = [
  'Andhra Pradesh','Arunachal Pradesh','Assam','Bihar','Chhattisgarh',
  'Goa','Gujarat','Haryana','Himachal Pradesh','Jharkhand','Karnataka',
  'Kerala','Madhya Pradesh','Maharashtra','Manipur','Meghalaya','Mizoram',
  'Nagaland','Odisha','Punjab','Rajasthan','Sikkim','Tamil Nadu','Telangana',
  'Tripura','Uttar Pradesh','Uttarakhand','West Bengal','Delhi',
];

/// Single-screen client registration flow — no navigation hops.
///
/// Stage 1 (phone)   : enter phone number → Send OTP
/// Stage 2 (otp)     : enter the 6-digit OTP → verified right here
/// Stage 3 (details) : fill profile fields + password → POST /users/signup → clientHome
enum _Stage { phone, otp, details }

class ClientRegisterScreen extends ConsumerStatefulWidget {
  const ClientRegisterScreen({super.key});

  @override
  ConsumerState<ClientRegisterScreen> createState() => _ClientRegisterScreenState();
}

class _ClientRegisterScreenState extends ConsumerState<ClientRegisterScreen> {
  final _authRepo = AuthRepository();

  final _phoneFormKey   = GlobalKey<FormState>();
  final _detailsFormKey = GlobalKey<FormState>();

  final _phoneCtrl    = TextEditingController();
  final _nameCtrl     = TextEditingController();
  final _emailCtrl    = TextEditingController();
  final _cityCtrl     = TextEditingController();
  final _pinCtrl      = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl  = TextEditingController();
  String? _selectedState;

  // ── Profile photo state ───────────────────────────────────────────────────
  File? _profilePhotoFile;
  bool _isUploadingPhoto = false;
  String? _uploadedPhotoUrl; // S3 URL after upload

  _Stage _stage = _Stage.phone;
  String _otpCode = '';
  bool _verifying      = false;
  String? _verifiedPhone;
  bool _loading        = false;
  bool _showPassword   = false;
  bool _showConfirm    = false;

  @override
  void dispose() {
    _phoneCtrl.dispose();    _nameCtrl.dispose();
    _emailCtrl.dispose();    _cityCtrl.dispose();
    _pinCtrl.dispose();      _passwordCtrl.dispose();
    _confirmCtrl.dispose();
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

      final url = await _authRepo.uploadProfilePhoto(
        fileName: fileName,
        filePath: picked.path,
        contentType: contentType,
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
      role: UserRole.client,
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
      role: UserRole.client,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('OTP resent!')));
  }

  // ── Stage 3: register ─────────────────────────────────────────────────────

  Future<void> _register() async {
    if (!_detailsFormKey.currentState!.validate()) return;
    if (_selectedState == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select your state')));
      return;
    }
    if (_isUploadingPhoto) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please wait, photo is uploading...')));
      return;
    }
    setState(() => _loading = true);

    final ok = await ref.read(authProvider.notifier).registerClient(
      name: _nameCtrl.text.trim(),
      phone: _verifiedPhone!,
      city: _cityCtrl.text.trim(),
      state_: _selectedState!,
      pincode: _pinCtrl.text.trim(),
      email: _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
      password: _passwordCtrl.text,
      profilePhoto: _uploadedPhotoUrl, // null if not uploaded — skipped in API
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (ok) {
      context.go(RouteNames.clientHome);
      return;
    }

    final err = ref.read(authProvider).error ?? 'Registration failed';

    // ── Duplicate phone → redirect to login ──────────────────────────────
    if (err.toLowerCase().contains('already exists') ||
        err.toLowerCase().contains('user already')) {
      _showAlreadyRegisteredDialog();
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.danger));
  }

  void _showAlreadyRegisteredDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Already Registered'),
        content: Text(
          '+91 $_verifiedPhone is already registered.\nPlease login to continue.',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.navyButton,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              Navigator.pop(context);
              context.go(RouteNames.login);
            },
            child: const Text('Go to Login',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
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
      case _Stage.phone:   return 'Create Account';
      case _Stage.otp:     return 'Verify Phone';
      case _Stage.details: return 'Complete Profile';
    }
  }

  String get _headerSubtitle {
    switch (_stage) {
      case _Stage.phone:   return 'Register as a Client';
      case _Stage.otp:     return 'Enter the OTP sent to your number';
      case _Stage.details: return 'Fill in your details';
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth  = ref.watch(authProvider);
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
                color: AppColors.navyButton,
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
      // Verified phone banner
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
          Text('+91 $_verifiedPhone verified',
              style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.success, fontWeight: FontWeight.w600)),
        ]),
      ),

      // ── Profile Photo Upload ──────────────────────────────────────────────
      Text('Profile Photo', style: AppTextStyles.heading4),
      const SizedBox(height: 4),
      Text('Optional — helps us recognise you',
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
        validator: (v) => Validators.required(v, 'Full name'),
      ),
      const SizedBox(height: 14),

      // Email (optional)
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
            fontSize: 15, color: AppColors.slate900, fontFamily: 'Poppins'),
      ),
      const SizedBox(height: 14),

      // City + Pincode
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
      const SizedBox(height: 14),

      // Password
      TextFormField(
        controller: _passwordCtrl,
        obscureText: !_showPassword,
        decoration: InputDecoration(
          labelText: 'Password',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.divider),
          ),
          suffixIcon: IconButton(
            icon: Icon(
              _showPassword ? Icons.visibility_off : Icons.visibility,
              color: AppColors.slate500,
            ),
            onPressed: () => setState(() => _showPassword = !_showPassword),
          ),
        ),
        validator: Validators.password,
      ),
      const SizedBox(height: 14),

      // Confirm Password
      TextFormField(
        controller: _confirmCtrl,
        obscureText: !_showConfirm,
        decoration: InputDecoration(
          labelText: 'Confirm Password',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.divider),
          ),
          suffixIcon: IconButton(
            icon: Icon(
              _showConfirm ? Icons.visibility_off : Icons.visibility,
              color: AppColors.slate500,
            ),
            onPressed: () => setState(() => _showConfirm = !_showConfirm),
          ),
        ),
        validator: Validators.confirmPassword(_passwordCtrl.text),
      ),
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