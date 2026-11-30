import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/api_error_handler.dart';
import '../../../core/errors/app_exception.dart';
import '../data/prakriti_models.dart';
import '../data/prakriti_repository.dart';

enum PrakritiPhase {
  /// Fetching the quiz.
  loading,

  /// The quiz could not be fetched.
  failed,

  /// Instructions (or "Continue where you stopped").
  welcome,

  /// One question per screen.
  question,

  /// Thank-you line and the disclaimer, shown before the result.
  closing,

  /// The result, either just taken or the last saved one.
  result,
}

class PrakritiQuizState {
  const PrakritiQuizState({
    this.phase = PrakritiPhase.loading,
    this.quiz,
    this.answers = const {},
    this.index = 0,
    this.result,
    this.error,
    this.submitting = false,
    this.submitError,
    this.versionChanged = false,
  });

  final PrakritiPhase phase;
  final PrakritiQuiz? quiz;

  /// question id -> option id
  final Map<int, int> answers;

  /// Index of the question on screen.
  final int index;
  final PrakritiResult? result;
  final AppException? error;
  final bool submitting;
  final AppException? submitError;

  /// The quiz was updated while the person was answering.
  final bool versionChanged;

  int get total => quiz?.questions.length ?? 0;
  PrakritiQuestion? get question {
    final q = quiz;
    if (q == null || phase != PrakritiPhase.question) return null;
    if (index < 0 || index >= q.questions.length) return null;
    return q.questions[index];
  }

  int? get chosen {
    final q = question;
    return q == null ? null : answers[q.id];
  }

  PrakritiQuizState copyWith({
    PrakritiPhase? phase,
    PrakritiQuiz? quiz,
    Map<int, int>? answers,
    int? index,
    PrakritiResult? result,
    AppException? error,
    bool? submitting,
    AppException? submitError,
    bool? versionChanged,
    bool clearError = false,
    bool clearSubmitError = false,
  }) =>
      PrakritiQuizState(
        phase: phase ?? this.phase,
        quiz: quiz ?? this.quiz,
        answers: answers ?? this.answers,
        index: index ?? this.index,
        result: result ?? this.result,
        error: clearError ? null : error ?? this.error,
        submitting: submitting ?? this.submitting,
        submitError: clearSubmitError ? null : submitError ?? this.submitError,
        versionChanged: versionChanged ?? this.versionChanged,
      );
}

/// The Prakriti quiz: instructions, 40 questions one at a time, the disclaimer,
/// and the result (signed-in students only). The server does the scoring.
class PrakritiQuizCubit extends Cubit<PrakritiQuizState> {
  PrakritiQuizCubit(this._repository) : super(const PrakritiQuizState());

  final PrakritiRepository _repository;

  Future<void> load({bool versionChanged = false}) async {
    emit(PrakritiQuizState(versionChanged: versionChanged));
    try {
      final quiz = await _repository.getQuiz();
      PrakritiResult? saved;
      try {
        saved = await _repository.myResult();
      } on Object {
        // The saved result is a bonus; the quiz still works without it.
      }
      if (saved != null && !versionChanged) {
        emit(PrakritiQuizState(
          phase: PrakritiPhase.result,
          quiz: quiz,
          result: saved,
        ));
        return;
      }
      emit(PrakritiQuizState(
        phase: PrakritiPhase.welcome,
        quiz: quiz,
        versionChanged: versionChanged,
      ));
    } on Object catch (error, stackTrace) {
      emit(PrakritiQuizState(
        phase: PrakritiPhase.failed,
        error: ApiErrorHandler.normalize(error, stackTrace: stackTrace),
      ));
    }
  }

  /// Starts from question 1. Answers are never kept anywhere except in this screen.
  void start() {
    if (state.quiz == null || state.total == 0) return;
    emit(state.copyWith(
      phase: PrakritiPhase.question,
      answers: const {},
      index: 0,
      versionChanged: false,
      clearSubmitError: true,
    ));
  }

  /// Saves the answer and goes straight on; after the last question comes the
  /// disclaimer screen.
  void select(int optionId) {
    final q = state.question;
    if (q == null) return;
    final answers = {...state.answers, q.id: optionId};
    final last = state.index >= state.total - 1;
    emit(state.copyWith(
      answers: answers,
      phase: last ? PrakritiPhase.closing : PrakritiPhase.question,
      index: last ? state.index : state.index + 1,
      clearSubmitError: true,
    ));
  }

  /// True while there are answers that would be lost by leaving (a question
  /// or the disclaimer is on screen).
  bool get hasProgress =>
      state.phase == PrakritiPhase.question || state.phase == PrakritiPhase.closing;

  /// Throws the answers away and shows the instructions screen again. The quiz
  /// has no "previous question": back always means "leave the quiz".
  void backToStart() {
    if (state.submitting) return;
    emit(state.copyWith(
      phase: PrakritiPhase.welcome,
      answers: const {},
      index: 0,
      versionChanged: false,
      clearSubmitError: true,
    ));
  }

  /// After the disclaimer the answers go to the server (the quiz needs a login).
  Future<void> continueFromClosing() => submit();

  Future<void> submit() async {
    final quiz = state.quiz;
    if (quiz == null || state.submitting) return;
    if (quiz.questions.any((q) => !state.answers.containsKey(q.id))) return;
    emit(state.copyWith(submitting: true, clearSubmitError: true));
    try {
      final result = await _repository.submit(
        versionId: quiz.versionId,
        answers: state.answers,
      );
      emit(state.copyWith(
        phase: PrakritiPhase.result,
        result: result,
        submitting: false,
      ));
    } on Object catch (error, stackTrace) {
      final normalized =
          ApiErrorHandler.normalize(error, stackTrace: stackTrace);
      if (normalized.errorCode == 'QUIZ_VERSION_CHANGED') {
        // The doctors published a new quiz: the old answers no longer fit.
        await load(versionChanged: true);
        return;
      }
      emit(state.copyWith(submitting: false, submitError: normalized));
    }
  }

  /// "Take the quiz again" from the saved result.
  void retake() {
    emit(state.copyWith(
      phase: PrakritiPhase.welcome,
      answers: const {},
      index: 0,
      clearSubmitError: true,
    ));
  }
}
