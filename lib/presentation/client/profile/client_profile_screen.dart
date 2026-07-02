import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/constants/route_names.dart';
import '../../../core/utils/helpers.dart';
import '../../../providers/auth_provider.dart';

class ClientProfileScreen extends ConsumerWidget {
  const ClientProfileScreen({super.key});

  Color _kycStatusColor(String? status) {
    switch (status?.toUpperCase()) {
      case 'APPROVED': return AppColors.success;
      case 'REJECTED': return AppColors.danger;
      default:          return AppColors.warning;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Profile'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(icon: const Icon(Icons.edit_rounded), onPressed: () {}),
        ],
      ),
      body: ListView(
        children: [
          // Profile header
          Container(
            color: AppColors.navyPrimary,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            child: Column(children: [
              Stack(children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: AppColors.navyButton,
                  backgroundImage: (user?.profilePhoto != null &&
                      user!.profilePhoto!.isNotEmpty)
                      ? NetworkImage(user.profilePhoto!)
                      : null,
                  onBackgroundImageError: (user?.profilePhoto != null &&
                      user!.profilePhoto!.isNotEmpty)
                      ? (_, __) {}
                      : null,
                  child: (user?.profilePhoto == null ||
                      user!.profilePhoto!.isEmpty)
                      ? Text(
                      user != null ? Helpers.initials(user.name) : 'U',
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700,
                          color: AppColors.gold, fontFamily: 'Poppins'))
                      : null,
                ),
                Positioned(right: 0, bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(color: AppColors.gold, shape: BoxShape.circle),
                      child: const Icon(Icons.camera_alt_rounded, color: AppColors.navyPrimary, size: 14),
                    )),
              ]),
              const SizedBox(height: 12),
              Text(user?.name ?? 'User', style: AppTextStyles.heading3.copyWith(color: AppColors.white)),
              const SizedBox(height: 4),
              Text(user?.phone ?? '', style: AppTextStyles.bodySmall.copyWith(color: AppColors.navyChip)),
              if (user?.city != null) ...[
                const SizedBox(height: 4),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.location_on_rounded, color: AppColors.navyChip, size: 14),
                  const SizedBox(width: 4),
                  Text('${user!.city}, ${user.state}',
                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.navyChip)),
                ]),
              ],
            ]),
          ),

          const SizedBox(height: 16),

          // Menu sections
          _MenuSection(title: 'My Activity', items: [
            _MenuItem(icon: Icons.calendar_month_rounded, label: 'My Appointments',
                onTap: () => context.push(RouteNames.appointments)),
            _MenuItem(icon: Icons.payment_rounded, label: 'Payment History', onTap: () {}),
            _MenuItem(icon: Icons.star_rounded, label: 'My Reviews', onTap: () {}),
          ]),

          const SizedBox(height: 8),

          _MenuSection(title: 'Account', items: [
            _MenuItem(icon: Icons.perm_identity_rounded, label: 'KYC / Documents',
                trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                        color: _kycStatusColor(user?.verificationStatus).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20)),
                    child: Text(user?.verificationStatus ?? 'Pending',
                        style: AppTextStyles.caption.copyWith(
                            color: _kycStatusColor(user?.verificationStatus)))),
                onTap: () {}),
            _MenuItem(icon: Icons.notifications_rounded, label: 'Notifications', onTap: () {}),
            _MenuItem(icon: Icons.lock_rounded, label: 'Change Password', onTap: () {}),
            _MenuItem(icon: Icons.language_rounded, label: 'Language', trailing:
            Text('English', style: AppTextStyles.bodySmall.copyWith(color: AppColors.slate500)),
                onTap: () {}),
          ]),

          const SizedBox(height: 8),

          _MenuSection(title: 'Support', items: [
            _MenuItem(icon: Icons.help_rounded, label: 'Help & FAQ', onTap: () {}),
            _MenuItem(icon: Icons.privacy_tip_rounded, label: 'Privacy Policy', onTap: () {}),
            _MenuItem(icon: Icons.description_rounded, label: 'Terms & Conditions', onTap: () {}),
          ]),

          const SizedBox(height: 8),

          // Logout
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GestureDetector(
              onTap: () {
                ref.read(authProvider.notifier).logout();
                context.go(RouteNames.roleSelection);
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.dangerLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.danger.withOpacity(0.3)),
                ),
                child: Row(children: [
                  const Icon(Icons.logout_rounded, color: AppColors.danger, size: 20),
                  const SizedBox(width: 14),
                  Text('Logout', style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.danger, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _MenuSection extends StatelessWidget {
  final String title;
  final List<Widget> items;
  const _MenuSection({required this.title, required this.items});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: AppTextStyles.label.copyWith(color: AppColors.slate500)),
      const SizedBox(height: 8),
      Container(
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(children: List.generate(items.length, (i) => Column(children: [
          items[i],
          if (i < items.length - 1) const Divider(height: 0, indent: 52),
        ]))),
      ),
    ]),
  );
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Widget? trailing;

  const _MenuItem({required this.icon, required this.label, required this.onTap, this.trailing});

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    leading: Container(
      width: 36, height: 36,
      decoration: BoxDecoration(color: AppColors.navyChip, borderRadius: BorderRadius.circular(8)),
      child: Icon(icon, color: AppColors.navyLight, size: 18),
    ),
    title: Text(label, style: AppTextStyles.bodyMedium),
    trailing: trailing ?? const Icon(Icons.chevron_right_rounded, color: AppColors.slate500, size: 20),
  );
}