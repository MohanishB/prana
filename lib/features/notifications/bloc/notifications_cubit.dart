import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/api_error_handler.dart';
import '../../../core/errors/app_exception.dart';
import '../data/notification_models.dart';
import '../data/notification_repository.dart';
import 'notification_badge_cubit.dart';

class NotificationsState {
  const NotificationsState({
    this.messages = const [],
    this.loading = false,
    this.loadingMore = false,
    this.loaded = false,
    this.hasMore = false,
    this.error,
  });

  final List<InboxMessage> messages;
  final bool loading;
  final bool loadingMore;
  final bool loaded;
  final bool hasMore;
  final AppException? error;

  NotificationsState copyWith({
    List<InboxMessage>? messages,
    bool? loading,
    bool? loadingMore,
    bool? loaded,
    bool? hasMore,
    AppException? error,
    bool clearError = false,
  }) =>
      NotificationsState(
        messages: messages ?? this.messages,
        loading: loading ?? this.loading,
        loadingMore: loadingMore ?? this.loadingMore,
        loaded: loaded ?? this.loaded,
        hasMore: hasMore ?? this.hasMore,
        error: clearError ? null : (error ?? this.error),
      );
}

/// The inbox list: first page, "Load more", mark one / all as read, swipe to hide, Clear all.
class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit(this._repository, this._badge)
      : super(const NotificationsState());

  final NotificationRepository _repository;
  final NotificationBadgeCubit _badge;

  /// Hide / Undo / Clear all calls run one after the other, so an Undo can never overtake its own hide.
  Future<void> _queue = Future<void>.value();

  Future<void> load() async {
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final page = await _repository.getPage();
      emit(NotificationsState(
        messages: page.messages,
        loaded: true,
        hasMore: page.hasMore,
      ));
      _badge.setCount(page.unreadCount);
    } on Object catch (error, stackTrace) {
      emit(state.copyWith(
        loading: false,
        error: ApiErrorHandler.normalize(error, stackTrace: stackTrace),
      ));
    }
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.loadingMore || state.messages.isEmpty) return;
    emit(state.copyWith(loadingMore: true, clearError: true));
    try {
      final page = await _repository.getPage(beforeId: state.messages.last.id);
      emit(state.copyWith(
        messages: [...state.messages, ...page.messages],
        loadingMore: false,
        hasMore: page.hasMore,
      ));
      _badge.setCount(page.unreadCount);
    } on Object catch (error, stackTrace) {
      emit(state.copyWith(
        loadingMore: false,
        error: ApiErrorHandler.normalize(error, stackTrace: stackTrace),
      ));
    }
  }

  /// Marks one message read: shown as read at once, saved in the background.
  Future<void> markRead(InboxMessage message) async {
    if (message.isRead) return;
    emit(state.copyWith(messages: [
      for (final m in state.messages) m.id == message.id ? m.asRead() : m,
    ]));
    try {
      _badge.setCount(await _repository.markRead(message.id));
    } on Object {
      // The next refresh shows the real state.
    }
  }

  Future<void> markAllRead() async {
    if (state.messages.every((m) => m.isRead) && _badge.state == 0) return;
    emit(state.copyWith(
      messages: [for (final m in state.messages) m.asRead()],
    ));
    try {
      _badge.setCount(await _repository.markAllRead());
    } on Object {
      // The next refresh shows the real state.
    }
  }

  /// Swipe: the message leaves the list at once; the server only marks it hidden (nothing is deleted).
  /// If the server call fails the message comes back.
  Future<void> hide(InboxMessage message) {
    emit(state.copyWith(messages: [
      for (final m in state.messages)
        if (m.id != message.id) m,
    ]));
    return _enqueue(() async {
      try {
        _badge.setCount(await _repository.hide(message.id));
      } on Object {
        _putBack(message);
      }
    });
  }

  /// Undo (offered for a few seconds after a swipe): the message returns to its place.
  Future<void> undoHide(InboxMessage message) {
    _putBack(message);
    return _enqueue(() async {
      try {
        _badge.setCount(await _repository.unhide(message.id));
      } on Object {
        // It stays hidden on the server, so show the list as the server has it.
        emit(state.copyWith(messages: [
          for (final m in state.messages)
            if (m.id != message.id) m,
        ]));
      }
    });
  }

  /// Clear all: every message is hidden (not deleted). The list and the bell badge empty at once.
  Future<void> clearAll() {
    final before = state.messages;
    emit(state.copyWith(messages: const [], hasMore: false));
    _badge.setCount(0);
    return _enqueue(() async {
      try {
        _badge.setCount(await _repository.hideAll());
      } on Object {
        emit(state.copyWith(messages: before));
        await load();
      }
    });
  }

  void _putBack(InboxMessage message) {
    if (state.messages.any((m) => m.id == message.id)) return;
    final list = [...state.messages, message]..sort((a, b) => b.id.compareTo(a.id));
    emit(state.copyWith(messages: list));
  }

  Future<void> _enqueue(Future<void> Function() job) {
    final next = _queue.then((_) => job());
    _queue = next.catchError((Object _) {});
    return next;
  }
}
