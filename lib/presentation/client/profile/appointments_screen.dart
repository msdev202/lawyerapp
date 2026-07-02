import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/utils/enums.dart';
import '../../../core/constants/route_names.dart';
import '../../../data/models/appointment_model.dart';
import '../../../providers/appointment_provider.dart';
import '../../shared/widgets/status_badge.dart';

class AppointmentsScreen extends ConsumerStatefulWidget {
  const AppointmentsScreen({super.key});
  @override
  ConsumerState<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends ConsumerState<AppointmentsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    // ✅ FIX: load appointments when screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(appointmentProvider.notifier).loadAppointments();
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final apptState = ref.watch(appointmentProvider);
    final all = apptState.appointments;
    final isLoading = apptState.isLoading;

    final upcoming = all
        .where((a) =>
    (a.status == AppointmentStatus.confirmed ||
        a.status == AppointmentStatus.pending) &&
        a.appointmentDate.isAfter(DateTime.now()))
        .toList()
      ..sort((a, b) => a.appointmentDate.compareTo(b.appointmentDate));

    final past = all
        .where((a) => a.status == AppointmentStatus.completed)
        .toList()
      ..sort((a, b) => b.appointmentDate.compareTo(a.appointmentDate));

    final cancelled = all
        .where((a) => a.status == AppointmentStatus.cancelled)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Appointments'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              context.pop();
            } else {
              context.go(RouteNames.clientProfile);
            }
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () =>
                ref.read(appointmentProvider.notifier).loadAppointments(),
          ),
        ],
        bottom: TabBar(
          controller: _tab,
          labelColor: AppColors.gold,
          unselectedLabelColor: AppColors.navyChip,
          indicatorColor: AppColors.gold,
          indicatorWeight: 3,
          labelStyle: const TextStyle(
              fontWeight: FontWeight.w700, fontSize: 13, fontFamily: 'Poppins'),
          unselectedLabelStyle:
          const TextStyle(fontSize: 13, fontFamily: 'Poppins'),
          tabs: [
            Tab(text: 'Upcoming (${upcoming.length})'),
            Tab(text: 'Past (${past.length})'),
            Tab(text: 'Cancelled (${cancelled.length})'),
          ],
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
        controller: _tab,
        children: [
          _AppointmentList(appointments: upcoming),
          _AppointmentList(appointments: past),
          _AppointmentList(appointments: cancelled),
        ],
      ),
    );
  }
}

class _AppointmentList extends StatelessWidget {
  final List<AppointmentModel> appointments;
  const _AppointmentList({required this.appointments});

  @override
  Widget build(BuildContext context) {
    if (appointments.isEmpty) {
      return Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.calendar_today_rounded,
                size: 56, color: AppColors.slate200),
            const SizedBox(height: 14),
            Text('No appointments here',
                style:
                AppTextStyles.heading4.copyWith(color: AppColors.slate500)),
          ]));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: appointments.length,
      itemBuilder: (_, i) => _AppointmentCard(apt: appointments[i]),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  final AppointmentModel apt;
  const _AppointmentCard({required this.apt});

  @override
  Widget build(BuildContext context) {
    final typeIcons = {
      ConsultationType.video: Icons.videocam_rounded,
      ConsultationType.audio: Icons.phone_rounded,
      ConsultationType.chat: Icons.chat_bubble_rounded,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.navyChip,
            backgroundImage: apt.lawyerPhotoUrl != null
                ? NetworkImage(apt.lawyerPhotoUrl!)
                : null,
            child: apt.lawyerPhotoUrl == null
                ? Text(Helpers.initials(apt.lawyerName),
                style: const TextStyle(
                    color: AppColors.navyLight,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    fontFamily: 'Poppins'))
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(apt.lawyerName, style: AppTextStyles.heading4),
                    const SizedBox(height: 2),
                    Text(apt.consultationType.label,
                        style: AppTextStyles.bodySmall
                            .copyWith(color: AppColors.slate500)),
                  ])),
          StatusBadge.fromAppointmentStatus(apt.status),
        ]),
        const Divider(height: 20),
        Row(children: [
          _InfoChip(
              icon: Icons.calendar_today_rounded,
              text: Helpers.formatDate(apt.appointmentDate)),
          const SizedBox(width: 10),
          _InfoChip(icon: Icons.access_time_rounded, text: apt.timeSlot),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          _InfoChip(
              icon: typeIcons[apt.consultationType]!,
              text: apt.consultationType.label),
          const Spacer(),
          Text(Helpers.formatFee(apt.fee),
              style:
              AppTextStyles.heading4.copyWith(color: AppColors.navyButton)),
        ]),
        if (apt.status == AppointmentStatus.confirmed) ...[
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                  label: const Text('Chat'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.navyButton,
                    side: const BorderSide(color: AppColors.navyButton),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                )),
            const SizedBox(width: 10),
            Expanded(
                child: ElevatedButton.icon(
                  onPressed: apt.canJoin ? () {} : null,
                  icon: const Icon(Icons.videocam_rounded, size: 16),
                  label: Text(apt.canJoin ? 'Join Now' : 'Join Call'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                    apt.canJoin ? AppColors.success : AppColors.slate200,
                    foregroundColor:
                    apt.canJoin ? AppColors.white : AppColors.slate500,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                )),
          ]),
        ],
        if (apt.status == AppointmentStatus.completed) ...[
          const SizedBox(height: 12),
          SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.star_rounded,
                    size: 16, color: AppColors.gold),
                label: const Text('Write a Review'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.gold,
                  side: const BorderSide(color: AppColors.gold),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              )),
        ],
      ]),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: AppColors.slate500, size: 14),
        const SizedBox(width: 4),
        Text(text, style: AppTextStyles.bodySmall),
      ]);
}