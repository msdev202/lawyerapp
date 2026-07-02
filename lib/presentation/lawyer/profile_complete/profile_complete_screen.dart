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

// ── Availability model ────────────────────────────────────────────────────
class _DayAvailability {
  bool available;
  String startTime;
  String endTime;
  _DayAvailability({
    this.available = false,
    this.startTime = '10:00 AM',
    this.endTime = '06:00 PM',
  });

  Map<String, dynamic> toJson() => {
    'available': available,
    'startTime': startTime,
    'endTime': endTime,
  };
}

// ── Picked file holder — stores path only, no bytes in memory ────────────
class _PickedFile {
  final String name;
  final String path;
  final String contentType;
  _PickedFile({required this.name, required this.path, required this.contentType});
}

class ProfileCompleteScreen extends ConsumerStatefulWidget {
  const ProfileCompleteScreen({super.key});
  @override
  ConsumerState<ProfileCompleteScreen> createState() =>
      _ProfileCompleteScreenState();
}

class _ProfileCompleteScreenState extends ConsumerState<ProfileCompleteScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _barNoCtrl = TextEditingController();
  final _expCtrl   = TextEditingController();
  final _repo      = LawyerRepository();

  final List<String> _selectedLanguages = [];
  final List<String> _selectedPractice  = [];

  // ── Documents: store locally, upload only on Submit ───────────────────
  _PickedFile? _certFile, _aadhaarFile;

  // ── Availability: structured per-day ──────────────────────────────────
  static const _days = [
    'monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'
  ];
  static const _dayLabels = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
  ];
  static const _timeSlots = [
    '06:00 AM', '07:00 AM', '08:00 AM', '09:00 AM', '10:00 AM', '11:00 AM',
    '12:00 PM', '01:00 PM', '02:00 PM', '03:00 PM', '04:00 PM', '05:00 PM',
    '06:00 PM', '07:00 PM', '08:00 PM', '09:00 PM',
  ];

  final Map<String, _DayAvailability> _availability = {
    for (final d in ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'])
      d: _DayAvailability(),
  };

  bool _submitting = false;

  static const _allLanguages = [
    'English', 'Hindi', 'Kannada', 'Tamil',
    'Telugu', 'Malayalam', 'Marathi', 'Bengali',
  ];
  static const _allPractice = [
    'Criminal Law',
    'Family Law',
    'Divorce Cases',
    'Property Disputes',
    'Civil Litigation',
    'Corporate Law',
    'Cyber Crime',
    'Consumer Complaints',
    'Employment Law',
    'Tax Law',
    'Immigration Law',
    'Intellectual Property',
    'Banking & Finance',
    'Real Estate Law',
    'Motor Accident',
    'Constitutional Law',
    'Labour Law',
  ];

  @override
  void dispose() {
    _barNoCtrl.dispose();
    _expCtrl.dispose();
    super.dispose();
  }

  // ── Pick file locally — NO upload yet ────────────────────────────────
  Future<void> _pickFile({
    required void Function(_PickedFile file) onPicked,
  }) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (result == null || result.files.isEmpty) return;
    final f = result.files.first;
    if (f.path == null) return;

    final ext = f.extension?.toLowerCase() ?? '';
    final contentType = ext == 'pdf'
        ? 'application/pdf'
        : ext == 'png'
        ? 'image/png'
        : 'image/jpeg'; // jpg / jpeg
    onPicked(_PickedFile(name: f.name, path: f.path!, contentType: contentType));
    setState(() {}); // refresh UI to show file name
  }

  // ── Submit: upload both docs then POST professional-details ──────────
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_certFile == null || _aadhaarFile == null) {
      _showSnack('Please select both Bar Council Certificate and Aadhaar', isError: true);
      return;
    }

    if (_selectedLanguages.isEmpty || _selectedPractice.isEmpty) {
      _showSnack('Select at least one language & practice area', isError: true);
      return;
    }

    final hasAvailability = _availability.values.any((d) => d.available);
    if (!hasAvailability) {
      _showSnack('Please mark availability for at least one day', isError: true);
      return;
    }

    final uid = ref.read(authProvider).user?.id ??
        (throw Exception('Not logged in'));

    setState(() => _submitting = true);
    try {
      // 1️⃣ Upload certificate
      _showSnack('Uploading certificate…');
      final certUrl = await _repo.uploadDocument(
        fileName: _certFile!.name,
        filePath: _certFile!.path,
        contentType: _certFile!.contentType,
        folder: 'lawyer-documents',
      );

      // 2️⃣ Upload Aadhaar
      _showSnack('Uploading Aadhaar…');
      final aadhaarUrl = await _repo.uploadDocument(
        fileName: _aadhaarFile!.name,
        filePath: _aadhaarFile!.path,
        contentType: _aadhaarFile!.contentType,
        folder: 'lawyer-documents',
      );

      // 3️⃣ Build availability map for backend
      final availabilityMap = {
        for (final d in _days)
          d: _availability[d]!.toJson(),
      };

      // 4️⃣ Submit professional details
      await _repo.submitProfessionalDetails(
        firebaseUid: uid,
        barCouncilNumber: _barNoCtrl.text.trim(),
        certificateUrl: certUrl,
        aadhaarUrl: aadhaarUrl,
        experience: _expCtrl.text.trim(),
        languages: _selectedLanguages,
        practiceAreas: _selectedPractice,
        availability: availabilityMap,
      );

      if (mounted) context.go(RouteNames.lawyerPending);
    } catch (e) {
      if (mounted) _showSnack('Error: $e', isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppColors.danger : AppColors.success,
    ));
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
                hint: '5',
                keyboardType: TextInputType.number,
                validator: (v) => v!.trim().isEmpty ? 'Required' : null),
            const SizedBox(height: 20),

            // ── Documents ────────────────────────────────────────────
            _SectionTitle('Documents'),
            _DocPickerTile(
              label: 'Bar Council Certificate *',
              fileName: _certFile?.name,
              onTap: () => _pickFile(
                onPicked: (f) => setState(() => _certFile = f),
              ),
            ),
            _DocPickerTile(
              label: 'Aadhaar / Government ID *',
              fileName: _aadhaarFile?.name,
              onTap: () => _pickFile(
                onPicked: (f) => setState(() => _aadhaarFile = f),
              ),
            ),
            const SizedBox(height: 20),

            // ── Languages ────────────────────────────────────────────
            _SectionTitle('Languages'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _allLanguages
                  .map((l) => FilterChip(
                label: Text(l),
                selected: _selectedLanguages.contains(l),
                onSelected: (v) => setState(() {
                  v ? _selectedLanguages.add(l) : _selectedLanguages.remove(l);
                }),
                selectedColor: AppColors.navyChip,
                checkmarkColor: AppColors.navyButton,
              ))
                  .toList(),
            ),
            const SizedBox(height: 20),

            // ── Practice Areas ───────────────────────────────────────
            _SectionTitle('Practice Areas'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _allPractice
                  .map((p) => FilterChip(
                label: Text(p),
                selected: _selectedPractice.contains(p),
                onSelected: (v) => setState(() {
                  v ? _selectedPractice.add(p) : _selectedPractice.remove(p);
                }),
                selectedColor: AppColors.goldSurface,
                checkmarkColor: AppColors.gold,
              ))
                  .toList(),
            ),
            const SizedBox(height: 20),

            // ── Availability ─────────────────────────────────────────
            _SectionTitle('Availability'),
            ..._buildAvailabilityRows(),
            const SizedBox(height: 28),

            GoldButton(
              label: _submitting ? 'Submitting…' : 'Submit for Verification',
              onPressed: _submitting ? null : _submit,
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                'Your profile will be reviewed by admin.\nStatus will be set to PENDING.',
                textAlign: TextAlign.center,
                style: AppTextStyles.caption.copyWith(color: AppColors.slate500),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // ── Availability rows ─────────────────────────────────────────────────
  List<Widget> _buildAvailabilityRows() {
    return List.generate(_days.length, (i) {
      final day = _days[i];
      final label = _dayLabels[i];
      final avail = _availability[day]!;

      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: avail.available ? AppColors.navyChip.withOpacity(0.08) : AppColors.slate50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: avail.available ? AppColors.navyButton : AppColors.divider,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Checkbox(
                  value: avail.available,
                  activeColor: AppColors.navyButton,
                  onChanged: (v) => setState(() => avail.available = v ?? false),
                ),
                Text(label, style: AppTextStyles.bodyMedium),
              ],
            ),
            if (avail.available) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: _TimeDropdown(
                      label: 'Start',
                      value: avail.startTime,
                      slots: _timeSlots,
                      onChanged: (v) => setState(() => avail.startTime = v!),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _TimeDropdown(
                      label: 'End',
                      value: avail.endTime,
                      slots: _timeSlots,
                      onChanged: (v) => setState(() => avail.endTime = v!),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    });
  }

  Widget _buildField(
      String label,
      TextEditingController ctrl, {
        String? hint,
        TextInputType? keyboardType,
        String? Function(String?)? validator,
      }) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: AppTextStyles.heading4),
        const SizedBox(height: 6),
        TextFormField(
          controller: ctrl,
          validator: validator,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: AppColors.slate50,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.divider),
            ),
          ),
        ),
        const SizedBox(height: 14),
      ]);
}

// ── Reusable widgets ──────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(text, style: AppTextStyles.heading3),
  );
}

/// Shows the picked filename (or "Tap to select") — no upload happens here.
class _DocPickerTile extends StatelessWidget {
  final String label;
  final String? fileName;
  final VoidCallback onTap;
  const _DocPickerTile({required this.label, this.fileName, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: fileName != null ? AppColors.successLight : AppColors.slate50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: fileName != null ? AppColors.success : AppColors.divider,
          width: fileName != null ? 1.5 : 1,
        ),
      ),
      child: Row(children: [
        Icon(
          fileName != null ? Icons.check_circle_rounded : Icons.upload_file_rounded,
          color: fileName != null ? AppColors.success : AppColors.slate500,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: AppTextStyles.bodyMedium.copyWith(
                      color: fileName != null ? AppColors.success : AppColors.slate700)),
              if (fileName != null)
                Text(fileName!,
                    style: AppTextStyles.caption.copyWith(color: AppColors.slate500),
                    overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
        Text(
          fileName != null ? 'Selected ✓' : 'Tap to select',
          style: AppTextStyles.caption.copyWith(
              color: fileName != null ? AppColors.success : AppColors.info),
        ),
      ]),
    ),
  );
}

class _TimeDropdown extends StatelessWidget {
  final String label;
  final String value;
  final List<String> slots;
  final ValueChanged<String?> onChanged;
  const _TimeDropdown({
    required this.label,
    required this.value,
    required this.slots,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppTextStyles.caption),
      const SizedBox(height: 4),
      DropdownButtonFormField<String>(
        value: value,
        isExpanded: true,
        decoration: InputDecoration(
          contentPadding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          filled: true,
          fillColor: AppColors.slate50,
          border:
          OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.divider),
          ),
        ),
        items: slots
            .map((t) => DropdownMenuItem(value: t, child: Text(t)))
            .toList(),
        onChanged: onChanged,
      ),
    ],
  );
}