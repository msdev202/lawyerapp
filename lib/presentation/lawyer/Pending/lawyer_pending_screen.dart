import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/constants/route_names.dart';
import '../../../core/Services/api_client.dart';
import '../../../providers/auth_provider.dart';
import '../../shared/widgets/primary_button.dart';

/// Shown after a lawyer submits professional details (Step 2).
/// Also shown on login if verificationStatus is PENDING or REJECTED.
/// Polls the backend every 30 seconds and auto-navigates to lawyerHome
/// once the status becomes APPROVED.
class LawyerPendingScreen extends ConsumerStatefulWidget {
  const LawyerPendingScreen({super.key});

  @override
  ConsumerState<LawyerPendingScreen> createState() => _LawyerPendingScreenState();
}

class _LawyerPendingScreenState extends ConsumerState<LawyerPendingScreen> {
  _Status _status = _Status.pending;
  String? _rejectionReason;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _checkStatus();
  }

  Future<void> _checkStatus() async {
    if (_checking) return;
    setState(() => _checking = true);

    try {
      final uid = ref.read(authProvider).user?.id;
      if (uid == null) return;

      final res = await ApiClient.getLawyerProfileStatus(uid);
      final vs = (res['verificationStatus'] as String? ?? '').toUpperCase();

      if (!mounted) return;
      if (vs == 'APPROVED') {
        // Navigate into the lawyer home
        context.go(RouteNames.lawyerHome);
        return;
      }
      setState(() {
        _status = vs == 'REJECTED' ? _Status.rejected : _Status.pending;
        _rejectionReason = vs == 'REJECTED'
            ? (res['rejectionReason'] as String? ?? 'Your profile did not meet our requirements.')
            : null;
        _checking = false;
      });
    } catch (_) {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _logout() async {
    await ref.read(authProvider.notifier).logout();
    if (mounted) context.go(RouteNames.roleSelection);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              const Spacer(),
              _buildIcon(),
              const SizedBox(height: 28),
              Text(
                _status == _Status.rejected
                    ? 'Profile Rejected'
                    : 'Under Review',
                style: AppTextStyles.heading1,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                _status == _Status.rejected
                    ? 'Your profile was not approved. Please review the reason below and resubmit.'
                    : 'Your profile is being reviewed by our admin team.\nThis usually takes 1–2 business days.',
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate500),
                textAlign: TextAlign.center,
              ),
              if (_rejectionReason != null) ...[
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.dangerLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.danger.withOpacity(0.3)),
                  ),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.info_outline_rounded,
                        color: AppColors.danger, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _rejectionReason!,
                        style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.danger),
                      ),
                    ),
                  ]),
                ),
              ],
              const SizedBox(height: 40),

              // Steps indicator
              if (_status == _Status.pending) _buildSteps(),

              const Spacer(),

              // CTA buttons
              if (_status == _Status.rejected) ...[
                GoldButton(
                  label: 'Resubmit Profile',
                  onPressed: () => context.go(RouteNames.profileComplete),
                ),
                const SizedBox(height: 12),
              ],

              PrimaryButton(
                label: _checking ? 'Checking...' : 'Check Status',
                onPressed: _checking ? null : _checkStatus,
                bgColor: AppColors.slate100,
                textColor: AppColors.slate700,
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _logout,
                child: Text(
                  'Sign Out',
                  style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.slate500),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIcon() {
    final isRejected = _status == _Status.rejected;
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        color: isRejected ? AppColors.dangerLight : AppColors.goldSurface,
        shape: BoxShape.circle,
      ),
      child: Icon(
        isRejected
            ? Icons.cancel_outlined
            : Icons.hourglass_top_rounded,
        size: 48,
        color: isRejected ? AppColors.danger : AppColors.gold,
      ),
    );
  }

  Widget _buildSteps() {
    const steps = [
      (Icons.phone_android_rounded,     'Phone verified',      true),
      (Icons.person_rounded,            'Profile submitted',   true),
      (Icons.admin_panel_settings_rounded, 'Admin review',    false),
      (Icons.check_circle_rounded,      'Approved & active',   false),
    ];

    return Column(
      children: steps.asMap().entries.map((e) {
        final i = e.key;
        final (icon, label, done) = e.value;
        final isLast = i == steps.length - 1;
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Column(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: done ? AppColors.navyButton : AppColors.slate100,
                shape: BoxShape.circle,
              ),
              child: Icon(icon,
                  size: 18,
                  color: done ? AppColors.white : AppColors.slate400),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 32,
                color: done ? AppColors.navyChip : AppColors.slate200,
              ),
          ]),
          const SizedBox(width: 14),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              label,
              style: AppTextStyles.bodyMedium.copyWith(
                color: done ? AppColors.slate900 : AppColors.slate400,
                fontWeight: done ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ]);
      }).toList(),
    );
  }
}

enum _Status { pending, rejected }
