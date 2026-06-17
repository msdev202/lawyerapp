import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/helpers.dart';
import '../../providers/lawyer_provider.dart';
import '../../providers/appointment_provider.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lawyers      = ref.watch(lawyerProvider).all;
    final pending      = lawyers.where((l) => l.isPending).toList();
    final appointments = ref.watch(appointmentProvider).appointments;
    final totalRevenue = appointments.fold<double>(0, (s, a) => s + a.fee);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Overview', style: AppTextStyles.heading3),
          const SizedBox(height: 14),

          Row(children: [
            _MetricCard(label: 'Total Lawyers', value: '${lawyers.length}', icon: Icons.gavel_rounded, color: AppColors.navyButton),
            const SizedBox(width: 12),
            _MetricCard(label: 'Total Appointments', value: '${appointments.length}', icon: Icons.calendar_month_rounded, color: AppColors.info),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            _MetricCard(
              label: 'Pending Verifications',
              value: '${pending.length}',
              icon: Icons.pending_actions_rounded,
              color: AppColors.warning,
              highlight: true,
            ),
            const SizedBox(width: 12),
            _MetricCard(
              label: 'Revenue This Month',
              value: Helpers.formatFee(totalRevenue),
              icon: Icons.currency_rupee_rounded,
              color: AppColors.success,
            ),
          ]),
          const SizedBox(height: 24),

          Text("Today's Appointments", style: AppTextStyles.heading3),
          const SizedBox(height: 12),
          if (appointments.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text('No appointments yet.', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate500)),
              ),
            )
          else
            ...appointments.take(4).map((a) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: AppColors.cardBg, borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.divider)),
              child: Row(children: [
                const Icon(Icons.calendar_today_rounded, color: AppColors.navyLight, size: 20),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${a.clientName} → ${a.lawyerName}', style: AppTextStyles.heading4.copyWith(fontSize: 13)),
                  Text('${a.timeSlot} • ${a.consultationType.label}', style: AppTextStyles.bodySmall),
                ])),
                Text(Helpers.formatFee(a.fee),
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.navyButton, fontWeight: FontWeight.w700)),
              ]),
            )),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  final bool highlight;
  const _MetricCard({required this.label, required this.value, required this.icon, required this.color, this.highlight = false});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: highlight ? color.withOpacity(0.08) : AppColors.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: highlight ? color.withOpacity(0.4) : AppColors.divider, width: highlight ? 1.5 : 1)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 38, height: 38,
          decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 12),
        Text(value, style: AppTextStyles.heading2.copyWith(fontSize: 22, color: AppColors.slate900)),
        const SizedBox(height: 4),
        Text(label, style: AppTextStyles.bodySmall),
      ]),
    ),
  );
}
