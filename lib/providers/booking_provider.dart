import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/lawyer_model.dart';
import '../core/utils/enums.dart';

class BookingState {
  final LawyerModel? selectedLawyer;
  final ConsultationType? consultationType;
  final DateTime? selectedDate;
  final TimeSlot? selectedSlot;
  final int currentStep;

  const BookingState({
    this.selectedLawyer,
    this.consultationType,
    this.selectedDate,
    this.selectedSlot,
    this.currentStep = 0,
  });

  BookingState copyWith({
    LawyerModel? selectedLawyer,
    ConsultationType? consultationType,
    DateTime? selectedDate,
    TimeSlot? selectedSlot,
    int? currentStep,
  }) {
    return BookingState(
      selectedLawyer: selectedLawyer ?? this.selectedLawyer,
      consultationType: consultationType ?? this.consultationType,
      selectedDate: selectedDate ?? this.selectedDate,
      selectedSlot: selectedSlot ?? this.selectedSlot,
      currentStep: currentStep ?? this.currentStep,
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
    state = state.copyWith(consultationType: type, currentStep: 1);
  }

  void selectDate(DateTime date) {
    state = state.copyWith(selectedDate: date, currentStep: 2);
  }

  void selectSlot(TimeSlot slot) {
    state = state.copyWith(selectedSlot: slot, currentStep: 3);
  }

  void nextStep() => state = state.copyWith(currentStep: state.currentStep + 1);
  void prevStep() => state = state.copyWith(currentStep: state.currentStep - 1);
  void reset()    => state = const BookingState();
}

final bookingProvider = StateNotifierProvider<BookingNotifier, BookingState>(
      (ref) => BookingNotifier(),
);
