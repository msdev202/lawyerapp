import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/constants/route_names.dart';
import '../../../data/repositories/lawyer_repository.dart';
import '../../../providers/auth_provider.dart';
import '../../shared/widgets/primary_button.dart';

class ProfileCompleteScreen extends ConsumerStatefulWidget {
  const ProfileCompleteScreen({super.key});
  @override
  ConsumerState<ProfileCompleteScreen> createState() =>
      _ProfileCompleteScreenState();
}

class _ProfileCompleteScreenState
    extends ConsumerState<ProfileCompleteScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _barNoCtrl = TextEditingController();
  final _expCtrl   = TextEditingController();
  final _availCtrl = TextEditingController();
  final _repo      = LawyerRepository();

  final List<String> _selectedLanguages = [];
  final List<String> _selectedPractice  = [];

  String? _certUrl, _aadhaarUrl;
  bool _uploading = false;

  static const _allLanguages = [
    'English', 'Hindi', 'Kannada', 'Tamil',
    'Telugu', 'Malayalam', 'Marathi', 'Bengali',
  ];
  static const _allPractice = [
    'Criminal', 'Civil', 'Family', 'Corporate',
    'Tax', 'Labour', 'Property', 'IP', 'Constitutional',
  ];

  @override
  void dispose() {
    _barNoCtrl.dispose();
    _expCtrl.dispose();
    _availCtrl.dispose();
    super.dispose();
  }

  Future<void> _uploadDoc({
    required String label,
    required String folder,
    required void Function(String url) onUploaded,
  }) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    if (file.path == null) return;

    setState(() => _uploading = true);
    try {
      final bytes = File(file.path!).readAsBytesSync();
      final url = await _repo.uploadDocument(
        fileName: file.name,
        fileBytes: bytes,
        contentType:
        file.extension == 'pdf' ? 'application/pdf' : 'image/jpeg',
        folder: folder,
      );
      onUploaded(url);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('$label uploaded ✓'),
            backgroundColor: AppColors.success));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Upload failed: $e'),
            backgroundColor: AppColors.danger));
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_certUrl == null || _aadhaarUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Upload Bar Council cert & Aadhaar')));
      return;
    }
    if (_selectedLanguages.isEmpty || _selectedPractice.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
          Text('Select at least one language & practice area')));
      return;
    }

    final uid = ref.read(authProvider).user?.id ??
        (throw Exception('Not logged in'));
    setState(() => _uploading = true);
    try {
      await _repo.submitProfessionalDetails(
        firebaseUid: uid,
        barCouncilNumber: _barNoCtrl.text.trim(),
        certificateUrl: _certUrl!,
        aadhaarUrl: _aadhaarUrl!,
        experience: _expCtrl.text.trim(),
        languages: _selectedLanguages,
        practiceAreas: _selectedPractice,
        availability: _availCtrl.text.trim(),
      );
      if (mounted) context.go(RouteNames.lawyerPending);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.danger));
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Professional Details')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _SectionTitle('Bar Council & Experience'),
            _buildField('Bar Council Number', _barNoCtrl,
                hint: 'BAR/KAR/2020/12345',
                validator: (v) => v!.trim().isEmpty ? 'Required' : null),
            _buildField('Years of Experience', _expCtrl,
                hint: '5 Years',
                validator: (v) => v!.trim().isEmpty ? 'Required' : null),
            _buildField('Availability', _availCtrl,
                hint: 'Mon-Fri 10AM-6PM',
                validator: (v) => v!.trim().isEmpty ? 'Required' : null),
            const SizedBox(height: 20),

            _SectionTitle('Documents'),
            _DocUploadTile(
              label: 'Bar Council Certificate *',
              uploaded: _certUrl != null,
              onTap: () => _uploadDoc(
                label: 'Certificate',
                folder: 'lawyer-documents',
                onUploaded: (url) => setState(() => _certUrl = url),
              ),
            ),
            _DocUploadTile(
              label: 'Aadhaar / Government ID *',
              uploaded: _aadhaarUrl != null,
              onTap: () => _uploadDoc(
                label: 'Aadhaar',
                folder: 'lawyer-documents',
                onUploaded: (url) => setState(() => _aadhaarUrl = url),
              ),
            ),
            const SizedBox(height: 20),

            _SectionTitle('Languages'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _allLanguages
                  .map((l) => FilterChip(
                label: Text(l),
                selected: _selectedLanguages.contains(l),
                onSelected: (v) => setState(() {
                  v
                      ? _selectedLanguages.add(l)
                      : _selectedLanguages.remove(l);
                }),
                selectedColor: AppColors.navyChip,
                checkmarkColor: AppColors.navyButton,
              ))
                  .toList(),
            ),
            const SizedBox(height: 20),

            _SectionTitle('Practice Areas'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _allPractice
                  .map((p) => FilterChip(
                label: Text(p),
                selected: _selectedPractice.contains(p),
                onSelected: (v) => setState(() {
                  v
                      ? _selectedPractice.add(p)
                      : _selectedPractice.remove(p);
                }),
                selectedColor: AppColors.goldSurface,
                checkmarkColor: AppColors.gold,
              ))
                  .toList(),
            ),
            const SizedBox(height: 28),

            GoldButton(
              label:
              _uploading ? 'Submitting...' : 'Submit for Verification',
              onPressed: _uploading ? null : _submit,
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                'Your profile will be reviewed by admin.\nStatus will be set to PENDING.',
                textAlign: TextAlign.center,
                style: AppTextStyles.caption
                    .copyWith(color: AppColors.slate500),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildField(
      String label,
      TextEditingController ctrl, {
        String? hint,
        String? Function(String?)? validator,
      }) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: AppTextStyles.heading4),
        const SizedBox(height: 6),
        TextFormField(
          controller: ctrl,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: AppColors.slate50,
            border:
            OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.divider),
            ),
          ),
        ),
        const SizedBox(height: 14),
      ]);
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(text, style: AppTextStyles.heading3),
  );
}

class _DocUploadTile extends StatelessWidget {
  final String label;
  final bool uploaded;
  final VoidCallback onTap;
  const _DocUploadTile(
      {required this.label, required this.uploaded, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding:
      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: uploaded ? AppColors.successLight : AppColors.slate50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: uploaded ? AppColors.success : AppColors.divider,
          width: uploaded ? 1.5 : 1,
        ),
      ),
      child: Row(children: [
        Icon(
          uploaded
              ? Icons.check_circle_rounded
              : Icons.upload_file_rounded,
          color: uploaded ? AppColors.success : AppColors.slate500,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.bodyMedium.copyWith(
                color: uploaded
                    ? AppColors.success
                    : AppColors.slate700),
          ),
        ),
        Text(
          uploaded ? 'Uploaded' : 'Tap to upload',
          style: AppTextStyles.caption.copyWith(
              color: uploaded ? AppColors.success : AppColors.info),
        ),
      ]),
    ),
  );
}