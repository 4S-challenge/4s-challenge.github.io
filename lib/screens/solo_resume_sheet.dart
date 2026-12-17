import 'package:flutter/material.dart';

import '../api/four_s_api.dart';
import '../game/solo_game.dart';
import '../game/solo_save.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/history.dart';
import 'solo_play_screen.dart';

/// 홈의 "혼자 하기": 하던 판이 있으면 이어서 할지 새로 할지 묻고, 없으면 바로 시작한다.
Future<void> openSolo(BuildContext context, {SoloSaveStore? store}) async {
  final saves = store ?? SoloSaveStore();
  final api = ApiScope.read(context);
  var saved = await saves.load();
  // 서버 판인데 서버가 없는 빌드라면 이어서 던질 수 없다.
  if (saved != null && saved.gameId != null && api == null) saved = null;
  if (!context.mounted) return;

  SoloSnapshot? resume;
  if (saved != null) {
    final choice = await showModalBottomSheet<_Choice>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ResumeSheet(saved: saved!),
    );
    if (choice == null || !context.mounted) return;
    if (choice == _Choice.resume) {
      resume = saved;
    } else {
      await saves.clear();
      if (!context.mounted) return;
    }
  }
  await Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => SoloPlayScreen(resume: resume, store: saves)),
  );
}

enum _Choice { resume, fresh }

String _ago(Duration d) {
  if (d.inMinutes < 1) return '방금 시작';
  if (d.inHours < 1) return '${d.inMinutes}분 전에 시작';
  return '${d.inHours}시간 전에 시작';
}

class _ResumeSheet extends StatelessWidget {
  const _ResumeSheet({required this.saved});

  final SoloSnapshot saved;

  @override
  Widget build(BuildContext context) {
    final history = saved.history;
    final from = history.length > 3 ? history.length - 3 : 0;
    return SafeArea(
      child: Padding(
        key: const Key('solo-resume-sheet'),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('하던 게임이 있어요', style: AppFonts.display(const TextStyle(fontSize: 26, color: AppColors.chalk))),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _Chip(text: '${saved.tries}번 던졌어요', strong: true),
                _Chip(text: _ago(DateTime.now().difference(saved.startedAt))),
                if (saved.gameId == null) const _Chip(text: '오프라인'),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.board,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.line, width: 2),
              ),
              child: Column(
                children: [
                  for (var i = from; i < history.length; i++) HistoryRow(number: i + 1, record: history[i]),
                ],
              ),
            ),
            const SizedBox(height: 14),
            BigButton(
              key: const Key('solo-resume'),
              label: '이어서 하기',
              icon: Icons.play_arrow_rounded,
              height: 54,
              onPressed: () => Navigator.of(context).pop(_Choice.resume),
            ),
            const SizedBox(height: 10),
            BigButton(
              key: const Key('solo-fresh'),
              label: '새로 시작',
              icon: Icons.restart_alt,
              style: BigButtonStyle.outlined,
              height: 54,
              onPressed: () => Navigator.of(context).pop(_Choice.fresh),
            ),
            const SizedBox(height: 8),
            const Text(
              '새로 시작하면 하던 게임은 사라져요',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text, this.strong = false});

  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.board,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.line),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
          color: strong ? AppColors.strike : AppColors.chalk,
        ),
      ),
    );
  }
}
