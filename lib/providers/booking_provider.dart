import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/lawyer_model.dart';
import '../core/utils/enums.dart';

class BookingState {
  final LawyerModel? selectedLawyer;
  final ConsultationType? consultationType;
  final DateTime? selectedDate;
  final TimeSlot? selectedSlot;
  final int currentStep;
  // Bumped whenever a stale/conflicting slot is cleared, so the UI can
  // force TimeSlotStep to rebuild from scratch (new State → refetch),
  // instead of showing the same cached (now-wrong) slot list.
  final int slotRefreshTick;

  const BookingState({
    this.selectedLawyer,
    this.consultationType,
    this.selectedDate,
    this.selectedSlot,
    this.currentStep = 0,
    this.slotRefreshTick = 0,
  });

  BookingState copyWith({
    LawyerModel? selectedLawyer,
    ConsultationType? consultationType,
    DateTime? selectedDate,
    TimeSlot? selectedSlot,
    int? currentStep,
    int? slotRefreshTick,
  }) {
    return BookingState(
      selectedLawyer: selectedLawyer ?? this.selectedLawyer,
      consultationType: consultationType ?? this.consultationType,
      selectedDate: selectedDate ?? this.selectedDate,
      selectedSlot: selectedSlot ?? this.selectedSlot,
      currentStep: currentStep ?? this.currentStep,
      slotRefreshTick: slotRefreshTick ?? this.slotRefreshTick,
    );
  }

  double get totalFee => selectedLawyer?.consultationFee ?? 0;
}

class BookingNotifier extends StateNotifier<BookingState> {
  BookingNotifier() : super(const BookingState());

  void startBooking(LawyerModel lawyer) {
    state = BookingState(selectedLawyer: lawyer, currentStep: 0);
  }

  void selectType(ConsultationType type) {
    // Update the selection immediately so the UI reflects the choice,
    // then advance the step on the next frame — this prevents the
    // semantics-parentDataDirty assertion that fires when a state update
    // both animates the current widget AND replaces it in the same frame.
    state = state.copyWith(consultationType: type);
    SchedulerBinding.instance.addPostFrameCallback((_) {
      state = state.copyWith(currentStep: 1);
    });
  }

  void selectDate(DateTime date) {
    state = state.copyWith(selectedDate: date);
    SchedulerBinding.instance.addPostFrameCallback((_) {
      state = state.copyWith(currentStep: 2);
    });
  }

  void selectSlot(TimeSlot slot) {
    // Only record the selection here — do NOT jump to the next step.
    // The user confirms with the "Confirm Date & Time" button in
    // TimeSlotStep, which calls nextStep() explicitly.
    state = state.copyWith(selectedSlot: slot);
  }

  void nextStep() => state = state.copyWith(currentStep: state.currentStep + 1);
  void prevStep() => state = state.copyWith(currentStep: state.currentStep - 1);
  void reset()    => state = const BookingState();

  /// Called when the slot the user picked turns out to be already booked
  /// (caught either by a fresh re-check before payment, or by the backend
  /// rejecting /booking/create). Drops the stale selection, sends the user
  /// back to the Slot step, and bumps slotRefreshTick so that step is
  /// rebuilt fresh and re-fetches availability from AWS instead of
  /// reusing its cached (now-wrong) list.
  void clearSlotAndReturnToSelection() {
    state = BookingState(
      selectedLawyer: state.selectedLawyer,
      consultationType: state.consultationType,
      selectedDate: state.selectedDate,
      selectedSlot: null,
      currentStep: 2,
      slotRefreshTick: state.slotRefreshTick + 1,
    );
  }
}

final bookingProvider = StateNotifierProvider<BookingNotifier, BookingState>(
      (ref) => BookingNotifier(),
);