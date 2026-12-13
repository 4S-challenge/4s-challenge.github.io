import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../analytics/analytics.dart';
import '../api/four_s_api.dart';
import '../game/game_logic.dart';
import '../game/solo_game.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/history.dart';
import '../winter/snow.dart';
import '../winter/winter_controller.dart';
import '../winter/winter_controls.dart';
import 'result_screen.dart';

/// 혼자 하기: 숨겨진 네 자리 숫자를 맞힐 때까지 던진다.
class SoloPlayScreen extends StatefulWidget {
  const SoloPlayScreen({super.key, this.game});

  /// 테스트처럼 게임을 미리 만들어 넘기고 싶을 때 쓴다.
  final SoloGame? game;

  @override
  State<SoloPlayScreen> createState() => _SoloPlayScreenState();
}

class _SoloPlayScreenState extends State<SoloPlayScreen> with SingleTickerProviderStateMixin {
  SoloGame? _ownGame;
  final _scroll = ScrollController();
  final _focus = FocusNode(debugLabel: 'solo-keyboard');
  bool _navigated = false;

  // 겨울 정답 연출
  late final AnimationController _celebration;
  final _stackKey = GlobalKey();
  final _slotsKey = GlobalKey();
  bool _celebrating = false;
  bool _still = false;
  Offset _burstOrigin = Offset.zero;

  SoloGame get _game => widget.game ?? _ownGame!;

  @override
  void initState() {
    super.initState();
    _celebration = AnimationController(vsync: this, duration: WinCelebration.duration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.game == null && _ownGame == null) {
      _ownGame = SoloGame(api: ApiScope.of(context))..start();
      Analytics.instance.gameStarted('solo');
    }
  }

  @override
  void dispose() {
    _ownGame?.dispose();
    _celebration.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final result = await _game.submit();
    if (!mounted) return;
    if (result == null) {
      final error = _game.error;
      if (error != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(error)));
      }
      return;
    }
    if (_game.isWon) {
      _finish();
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _finish() async {
    if (_navigated) return;
    _navigated = true;
    Analytics.instance
      ..gameEnded('solo')
      ..track('solo_tries', mode: 'solo', k: _game.tries.clamp(1, 15));
    final summary = SoloSummary(
      tries: _game.tries,
      history: _game.history,
      answer: _game.answer!,
      elapsed: _game.elapsed,
      gameId: _game.gameId,
    );
    if (WinterScope.maybeOf(context)?.season ?? false) {
      // 겨울: 네 칸이 튀어 오르고 눈송이가 퍼진 뒤 "4S!" 도장을 찍고 결과 화면으로.
      _startCelebration();
      await Future<void>.delayed(
        _still ? const Duration(milliseconds: 1400) : WinCelebration.duration,
      );
    } else {
      // 마지막 판정을 잠깐 보여준 뒤 결과 화면으로.
      await Future<void>.delayed(const Duration(milliseconds: 600));
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => ResultScreen(summary: summary)),
    );
  }

  void _startCelebration() {
    final stack = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final slots = _slotsKey.currentContext?.findRenderObject() as RenderBox?;
    if (stack != null && slots != null && stack.hasSize && slots.hasSize) {
      _burstOrigin = slots.localToGlobal(slots.size.center(Offset.zero), ancestor: stack);
    }
    setState(() {
      _celebrating = true;
      _still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    });
    if (!_still) _celebration.forward(from: 0);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.backspace) {
      _game.backspace();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _submit();
      return KeyEventResult.handled;
    }
    final ch = event.character;
    if (ch != null && ch.length == 1 && '0123456789'.contains(ch)) {
      _game.press(ch);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: PhoneFrame(
        snow: SnowLevel.game,
        child: ListenableBuilder(
          listenable: _game,
          builder: (context, _) => Stack(
            key: _stackKey,
            fit: StackFit.expand,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Header(tries: _game.tries),
                    if (!_game.isOnline && _game.phase != SoloPhase.starting)
                      _OfflineNote(fellBack: _game.fellBackOffline),
                    const SizedBox(height: 12),
                    Expanded(
                      child: _HistoryBoard(game: _game, controller: _scroll),
                    ),
                    const SizedBox(height: 16),
                    _InputSlots(
                      key: _slotsKey,
                      input: _celebrating && _game.answer != null ? _game.answer!.split('') : _game.input,
                      celebration: _celebrating && !_still ? _celebration : null,
                    ),
                    const SizedBox(height: 14),
                    _Keypad(game: _game, onSubmit: _submit),
                  ],
                ),
              ),
              if (_celebrating && !_still)
                Positioned.fill(child: SnowBurst(progress: _celebration, origin: _burstOrigin)),
              if (_celebrating)
                Positioned.fill(
                  child: Align(
                    alignment: const Alignment(0, -0.25),
                    child: WinStamp(
                      progress: _celebration,
                      caption: '${_game.tries}번 만에 정답',
                      still: _still,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.tries});

  final int tries;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: '홈으로',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          color: AppColors.chalk,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        ),
        const Expanded(
          child: Text(
            '혼자 하기 · 4자리',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        SizedBox(
          width: 48,
          child: Text(
            '$tries회',
            key: const Key('tries-count'),
            textAlign: TextAlign.right,
            style: AppFonts.mono(
              const TextStyle(fontSize: 14, color: AppColors.muted),
            ),
          ),
        ),
        const GameSnowButton(),
      ],
    );
  }
}

class _OfflineNote extends StatelessWidget {
  const _OfflineNote({required this.fellBack});

  final bool fellBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        fellBack
            ? '서버에 연결할 수 없어 오프라인으로 진행해요 · 랭킹 등록 불가'
            : '오프라인 모드 · 랭킹 등록 불가',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 12, color: AppColors.muted),
      ),
    );
  }
}

class _HistoryBoard extends StatelessWidget {
  const _HistoryBoard({required this.game, required this.controller});

  final SoloGame game;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final history = game.history;
    final Widget body;
    if (game.phase == SoloPhase.starting) {
      body = const Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            color: AppColors.strike,
          ),
        ),
      );
    } else if (history.isEmpty) {
      body = const Center(
        child: Text(
          '아래 키패드로 숫자 4개를 입력해 보세요',
          style: TextStyle(fontSize: 14, color: AppColors.muted),
        ),
      );
    } else {
      body = HistoryList(records: history, controller: controller);
    }

    return SnowCap(
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.board,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line, width: 2),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const HistoryHeader(),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

class _InputSlots extends StatelessWidget {
  const _InputSlots({super.key, required this.input, this.celebration});

  final List<String> input;

  /// 겨울 정답 연출 중이면 진행도. 네 칸이 차례로 튀어 오른다.
  final Animation<double>? celebration;

  Widget _pop(int i, Widget child) {
    final anim = celebration;
    if (anim == null) return child;
    return AnimatedBuilder(
      animation: anim,
      builder: (context, child) => Transform.scale(scale: WinCelebration.slotScale(anim.value, i), child: child),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '입력한 숫자 ${input.isEmpty ? '없음' : input.join(' ')}',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < GameRules.digits; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            _pop(
              i,
              ScoreboardDigit(
                text: i < input.length ? input[i] : '',
                width: 60,
                height: 70,
                fontSize: 34,
                active: celebration != null || i == input.length,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({required this.game, required this.onSubmit});

  final SoloGame game;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final enabled = game.isPlaying && !game.busy;

    Widget row(List<String> digits) => Row(
          children: [
            for (var i = 0; i < digits.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _DigitKey(
                  digit: digits[i],
                  enabled: enabled && !game.isUsed(digits[i]),
                  onPressed: () => game.press(digits[i]),
                ),
              ),
            ],
          ],
        );

    return Column(
      children: [
        row(const ['1', '2', '3', '4', '5']),
        const SizedBox(height: 8),
        row(const ['6', '7', '8', '9', '0']),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 56,
                child: FilledButton(
                  key: const Key('key-back'),
                  onPressed:
                      enabled && game.input.isNotEmpty ? game.backspace : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.panel,
                    foregroundColor: AppColors.chalk,
                    disabledBackgroundColor: AppColors.ground,
                    disabledForegroundColor: AppColors.disabled,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: AppColors.line),
                    ),
                  ),
                  child: const Text('지우기', style: TextStyle(fontSize: 15)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 56,
                child: FilledButton(
                  key: const Key('key-submit'),
                  onPressed: game.canSubmit ? onSubmit : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.strike,
                    foregroundColor: AppColors.onStrike,
                    disabledBackgroundColor: AppColors.line,
                    disabledForegroundColor: AppColors.muted,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: game.busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.muted,
                          ),
                        )
                      : const Text(
                          '던지기',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DigitKey extends StatelessWidget {
  const _DigitKey({
    required this.digit,
    required this.enabled,
    required this.onPressed,
  });

  final String digit;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: FilledButton(
        key: Key('key-$digit'),
        onPressed: enabled ? onPressed : null,
        style: FilledButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: AppColors.panel,
          foregroundColor: AppColors.chalk,
          disabledBackgroundColor: AppColors.ground,
          disabledForegroundColor: AppColors.disabled,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: enabled ? AppColors.line : AppColors.panel),
          ),
        ),
        child: Text(digit, style: AppFonts.mono(const TextStyle(fontSize: 22))),
      ),
    );
  }
}
