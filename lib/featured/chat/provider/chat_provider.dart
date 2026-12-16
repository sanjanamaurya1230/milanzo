import 'package:date_your_love/core/storage/local_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ChatUiState {
  final bool hasSeenSafetyTips;
  final int safetyTipIndex;

  const ChatUiState({
    this.hasSeenSafetyTips = false,
    this.safetyTipIndex = 0,
  });

  ChatUiState copyWith({
    bool? hasSeenSafetyTips,
    int? safetyTipIndex,
  }) {
    return ChatUiState(
      hasSeenSafetyTips: hasSeenSafetyTips ?? this.hasSeenSafetyTips,
      safetyTipIndex: safetyTipIndex ?? this.safetyTipIndex,
    );
  }
}

class ChatNotifier extends Notifier<ChatUiState> {
  @override
  ChatUiState build() {
    return ChatUiState(hasSeenSafetyTips: LocalStorage.getHasSeenChatSafetyTips());
  }

  void nextSafetyTip(int totalTips) {
    final next = state.safetyTipIndex + 1;
    if (next >= totalTips) {
      completeSafetyTips();
    } else {
      state = state.copyWith(safetyTipIndex: next);
    }
  }

  void completeSafetyTips() {
    state = state.copyWith(hasSeenSafetyTips: true);
    LocalStorage.saveHasSeenChatSafetyTips(true);
  }
}

final chatProvider = NotifierProvider<ChatNotifier, ChatUiState>(
  ChatNotifier.new,
);