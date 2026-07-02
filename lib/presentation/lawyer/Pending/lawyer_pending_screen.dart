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
/// Also shown on login while verificationStatus is PENDING or REJECTED.
/// On first load and on "Check Status", fetches the real status from the
/// backend and auto-navigates to lawyerHome once APPROVED.
class LawyerPendingScreen extends ConsumerStatefulWidget {
  const LawyerPendingScreen({super.key});

  @override
  ConsumerState<LawyerPendingScreen> createState() => _LawyerPendingScreenState();
}

class _LawyerPendingScreenState extends ConsumerState<LawyerPendingScreen> {
  _Status _status = _Status.pending;
  String? _rejectionReason;
  bool _checking = false;
  String? _error; // shown when the status fetch itself fails

  @override
  void initState() {
    super.initState();
    // Small delay so the widget tree is fully mounted before we navigate.
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkStatus());
  }

  Future<void> _checkStatus() async {
    if (_checking) return;
    setState(() {
      _checking = true;
      _error = null;
    });

    try {
      // Prefer the UID on the logged-in UserModel (set by the login flow).
      // Fall back to the stored session UID for password-login sessions where
      // the Firebase session may not have been established yet.
      final uid = ref.read(authProvider).user?.id
          ?? await ref.read(authProvider.notifier).storedSessionUid;

      if (uid == null || uid.isEmpty) {
        setState(() {
          _error = 'Could not determine your account ID. Please sign out and log in again.';
          _checking = false;
        });
        return;
      }

      print('🔍 Checking lawyer status for uid: $uid');
      final res = await ApiClient.getLawyerProfileStatus(uid);
      print('🔍 Status response: $res');

      final vs = (res['verificationStatus'] as String? ?? '').toUpperCase();

      if (!mounted) return;

      if (vs == 'APPROVED') {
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
    } on ApiException catch (e) {
      print('❌ Status check ApiException: ${e.statusCode} — ${e.message}');
      if (!mounted) return;
      setState(() {
        _checking = false;
        // 401 / 403 means no valid auth session — surface a clear message
        // rather than silently staying on the pending screen forever.
        if (e.statusCode == 401 || e.statusCode == 403) {
          _error = 'Session expired. Please sign out and log in again.';
        } else {
          _error = 'Could not reach the server (${e.statusCode}). Please try again.';
        }
      });
    } catch (e) {
      print('❌ Status check error: $e');
      if (!mounted) return;
      setState(() {
        _checking = false;
        _error = 'Something went wrong. Please try again.';
      });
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
                _status == _Status.rejected ? 'Profile Rejected' : 'Under Review',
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

              // Rejection reason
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
                    const Icon(Icons.info_outline_rounded, color: AppColors.danger, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _rejectionReason!,
                        style: AppTextStyles.bodySmall.copyWith(color: AppColors.danger),
                      ),
                    ),
                  ]),
                ),
              ],

              // Session / network error message
              if (_error != null) ...[
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.dangerLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.danger.withOpacity(0.3)),
                  ),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _error!,
                        style: AppTextStyles.bodySmall.copyWith(color: AppColors.danger),
                      ),
                    ),
                  ]),
                ),
              ],

              const SizedBox(height: 40),
              if (_status == _Status.pending) _buildSteps(),
              const Spacer(),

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
                  style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate500),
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
        isRejected ? Icons.cancel_outlined : Icons.hourglass_top_rounded,
        size: 48,
        color: isRejected ? AppColors.danger : AppColors.gold,
      ),
    );
  }

  Widget _buildSteps() {
    const steps = [
      (Icons.phone_android_rounded,        'Phone verified',    true),
      (Icons.person_rounded,               'Profile submitted', true),
      (Icons.admin_panel_settings_rounded, 'Admin review',      false),
      (Icons.check_circle_rounded,         'Approved & active', false),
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
              child: Icon(icon, size: 18,
                  color: done ? AppColors.white : AppColors.slate400),
            ),
            if (!isLast)
              Container(width: 2, height: 32,
                  color: done ? AppColors.navyChip : AppColors.slate200),
          ]),
          const SizedBox(width: 14),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(label,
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
