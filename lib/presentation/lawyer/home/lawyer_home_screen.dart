import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/utils/enums.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/appointment_provider.dart';

class LawyerHomeScreen extends ConsumerStatefulWidget {
  const LawyerHomeScreen({super.key});
  @override
  ConsumerState<LawyerHomeScreen> createState() => _LawyerHomeScreenState();
}

class _LawyerHomeScreenState extends ConsumerState<LawyerHomeScreen> {
  bool _isAvailable = true;

  @override
  void initState() {
    super.initState();
    // Load appointments as soon as the lawyer lands on home.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(appointmentProvider.notifier).loadAppointments();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user            = ref.watch(authProvider).user;
    final apptState       = ref.watch(appointmentProvider);
    final appointments    = apptState.appointments;
    final isLoading       = apptState.isLoading;

    // Show all non-cancelled, non-completed bookings as "upcoming"
    final upcoming  = appointments
        .where((a) =>
    a.status == AppointmentStatus.confirmed ||
        a.status == AppointmentStatus.pending)
        .toList()
      ..sort((a, b) => a.appointmentDate.compareTo(b.appointmentDate));

    final completed     = appointments.where((a) => a.status == AppointmentStatus.completed).toList();
    final totalEarnings = completed.fold<double>(0, (s, a) => s + a.fee);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(slivers: [
        SliverAppBar(
          expandedHeight: 160,
          floating: false,
          pinned: true,
          backgroundColor: AppColors.navyPrimary,
          automaticallyImplyLeading: false,
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              color: AppColors.navyPrimary,
              padding: const EdgeInsets.fromLTRB(20, 60, 20, 0),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${Helpers.greeting()},',
                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.navyChip)),
                  Text('Adv. ${user?.name ?? 'Lawyer'}',
                      style: AppTextStyles.heading2.copyWith(color: AppColors.white)),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                        color: _isAvailable ? AppColors.successLight : AppColors.slate200,
                        borderRadius: BorderRadius.circular(20)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                          width: 7, height: 7,
                          decoration: BoxDecoration(
                              color: _isAvailable ? AppColors.success : AppColors.slate500,
                              shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                      Text(_isAvailable ? 'Available Today' : 'Unavailable',
                          style: AppTextStyles.caption.copyWith(
                              color: _isAvailable ? AppColors.success : AppColors.slate500,
                              fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ])),
                Switch(
                  value: _isAvailable,
                  onChanged: (v) => setState(() => _isAvailable = v),
                  activeColor: AppColors.gold,
                  trackColor: WidgetStateProperty.all(AppColors.navyButton),
                ),
              ]),
            ),
          ),
        ),

        // Loading indicator
        if (isLoading)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

                Row(children: [
                  _StatCard(
                    label: "Upcoming",
                    value: '${upcoming.length}',
                    icon: Icons.calendar_today_rounded,
                    color: AppColors.navyButton,
                  ),
                  const SizedBox(width: 10),
                  _StatCard(
                    label: 'Earnings',
                    value: Helpers.formatFee(totalEarnings),
                    icon: Icons.currency_rupee_rounded,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 10),
                  _StatCard(
                    label: 'Total Bookings',
                    value: '${appointments.length}',
                    icon: Icons.people_rounded,
                    color: AppColors.info,
                  ),
                ]),
                const SizedBox(height: 24),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Upcoming Appointments", style: AppTextStyles.heading3),
                    // Pull-to-refresh button
                    IconButton(
                      icon: const Icon(Icons.refresh_rounded, size: 20),
                      onPressed: () =>
                          ref.read(appointmentProvider.notifier).loadAppointments(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                if (upcoming.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.divider)),
                    child: Center(
                      child: Text('No upcoming appointments',
                          style: AppTextStyles.bodyMedium
                              .copyWith(color: AppColors.slate500)),
                    ),
                  )
                else
                  ...upcoming.take(5).map((apt) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.divider)),
                    child: Row(children: [
                      Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(
                            color: AppColors.navyChip,
                            borderRadius: BorderRadius.circular(10)),
                        child: Center(
                          child: Text(
                            Helpers.initials(apt.clientName),
                            style: const TextStyle(
                                color: AppColors.navyButton,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Poppins'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(apt.clientName, style: AppTextStyles.heading4),
                                const SizedBox(height: 2),
                                Text(
                                    '${apt.timeSlot} • ${apt.consultationType.label}',
                                    style: AppTextStyles.bodySmall),
                                const SizedBox(height: 2),
                                Text(
                                    apt.appointmentDate.toLocal().toString().split(' ')[0],
                                    style: AppTextStyles.caption
                                        .copyWith(color: AppColors.slate500)),
                              ])),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                              color: AppColors.goldSurface,
                              borderRadius: BorderRadius.circular(20)),
                          child: Text(Helpers.formatFee(apt.fee),
                              style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.gold,
                                  fontWeight: FontWeight.w700)),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                              color: apt.status == AppointmentStatus.confirmed
                                  ? AppColors.successLight
                                  : AppColors.slate100,
                              borderRadius: BorderRadius.circular(20)),
                          child: Text(
                            apt.status.name.toUpperCase(),
                            style: AppTextStyles.caption.copyWith(
                                fontSize: 9,
                                color: apt.status == AppointmentStatus.confirmed
                                    ? AppColors.success
                                    : AppColors.slate500,
                                fontWeight: FontWeight.w700),
                          ),
                        ),
                      ]),
                    ]),
                  )),

                const SizedBox(height: 24),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      gradient: const LinearGradient(
                          colors: [AppColors.navyPrimary, Color(0xFF1A2F6E)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(16)),
                  child: Row(children: [
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Total Earnings',
                                  style: AppTextStyles.bodySmall
                                      .copyWith(color: AppColors.navyChip)),
                              const SizedBox(height: 4),
                              Text(Helpers.formatFee(totalEarnings),
                                  style: AppTextStyles.heading2
                                      .copyWith(color: AppColors.white)),
                              const SizedBox(height: 4),
                              Text('${completed.length} consultations completed',
                                  style: AppTextStyles.caption
                                      .copyWith(color: AppColors.navyChip)),
                            ])),
                    const Icon(Icons.trending_up_rounded,
                        color: AppColors.gold, size: 40),
                  ]),
                ),
                const SizedBox(height: 20),
              ]),
            ),
          ),
      ]),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _StatCard(
      {required this.label,
        required this.value,
        required this.icon,
        required this.color});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.divider)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 8),
        Text(value,
            style: AppTextStyles.heading4
                .copyWith(fontSize: 13, color: AppColors.slate900),
            maxLines: 1,
            overflow: TextOverflow.ellipsis),
        const SizedBox(height: 2),
        Text(label, style: AppTextStyles.caption, maxLines: 2),
      ]),
    ),
  );
}