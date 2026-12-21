import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../analytics/analytics.dart';
import '../pogl.dart';
import '../screens/home_screen.dart' show privacyPolicyUrl;
import '../settings/game_fx.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'winter_controller.dart';

/// 이 빌드에 들어간 앱 아이콘. 아이콘을 바꿔 내보낼 때 같이 바꾼다.
/// - 'winter': 겨울 아이콘 (12월 업데이트)
/// - 'default': 원래 아이콘 (3월 업데이트)
const appIconVariant = 'winter';

void _toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), duration: const Duration(milliseconds: 2600)));
}

/// 홈 화면 오른쪽 위 ❄ 버튼: 눈 내리기 전체를 끄고 켠다. 겨울이 아니면 숨는다.
class HomeSnowButton extends StatelessWidget {
  const HomeSnowButton({super.key});

  @override
  Widget build(BuildContext context) {
    final winter = WinterScope.maybeOf(context);
    if (winter == null || !winter.season) return const SizedBox(width: 48, height: 48);
    final on = winter.snowOn;
    return Tooltip(
      message: on ? '눈 내리기 끄기' : '눈 내리기 켜기',
      child: Semantics(
        button: true,
        toggled: on,
        label: '눈 내리기',
        child: InkWell(
          key: const Key('home-snow'),
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            winter.setSnow(!on);
            Analytics.instance.track('snow', mode: 'home', k: !on ? 'on' : 'off');
            _toast(context, !on ? '눈 내리기를 켰어요' : '눈 내리기를 껐어요 · ❄ 버튼이나 설정에서 다시 켤 수 있어요');
          },
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.panel,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.line, width: 1.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.ac_unit, size: 18, color: on ? AppColors.chalk : AppColors.disabled),
                const SizedBox(width: 5),
                Text(
                  '눈',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: on ? AppColors.chalk : AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 게임 화면 오른쪽 위 ❄ 버튼: 게임 중 눈만 끄고 켠다. 겨울이 아니면 아무것도 그리지 않는다.
class GameSnowButton extends StatelessWidget {
  const GameSnowButton({super.key});

  @override
  Widget build(BuildContext context) {
    final winter = WinterScope.maybeOf(context);
    if (winter == null || !winter.season) return const SizedBox.shrink();
    final on = winter.gameSnow;
    return IconButton(
      key: const Key('game-snow'),
      tooltip: on ? '게임 중 눈 끄기' : '게임 중 눈 켜기',
      isSelected: on,
      onPressed: () {
        winter.toggleGameSnow();
        Analytics.instance.track('snow', mode: 'game', k: winter.gameSnow ? 'on' : 'off');
        _toast(context, winter.gameSnow ? '게임 중 눈을 켰어요' : '게임 중 눈을 껐어요 · 홈의 눈은 그대로예요');
      },
      icon: const Icon(Icons.ac_unit, size: 18),
      color: on ? AppColors.chalk : AppColors.disabled,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.panel,
        side: const BorderSide(color: AppColors.line, width: 1.5),
        fixedSize: const Size(38, 38),
        minimumSize: const Size(38, 38),
      ),
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    );
  }
}

/// 홈 화면 왼쪽 위 톱니 버튼으로 여는 설정.
Future<void> showSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _SettingsSheet(),
  );
}

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context) {
    final winter = WinterScope.maybeOf(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Text('설정', style: AppFonts.display(const TextStyle(fontSize: 28, color: AppColors.chalk))),
            ),
            if (winter != null && winter.season) ...[
              SwitchListTile(
                key: const Key('settings-snow'),
                title: const Text('눈 내리기', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('겨울 동안 화면 뒤로 눈이 내려요', style: TextStyle(color: AppColors.muted)),
                value: winter.snowOn,
                onChanged: (v) {
                  winter.setSnow(v);
                  Analytics.instance.track('snow', mode: 'settings', k: v ? 'on' : 'off');
                },
              ),
              SwitchListTile(
                key: const Key('settings-game-snow'),
                title: const Text('게임 중에도 눈', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('숫자를 입력할 때 아주 옅게 보여요', style: TextStyle(color: AppColors.muted)),
                value: winter.gameSnowOn,
                onChanged: winter.snowOn
                    ? (v) {
                        winter.setGameSnow(v);
                        Analytics.instance.track('snow', mode: 'settings', k: v ? 'game_on' : 'game_off');
                      }
                    : null,
              ),
              const Divider(color: AppColors.line, height: 1),
            ],
            ListenableBuilder(
              listenable: GameFx.instance,
              builder: (context, _) {
                final fx = GameFx.instance;
                return Column(
                  children: [
                    SwitchListTile(
                      key: const Key('settings-sound'),
                      title: const Text('효과음', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: const Text('던지기, 결과, 정답, 내 차례 소리', style: TextStyle(color: AppColors.muted)),
                      value: fx.sound,
                      onChanged: (v) {
                        fx.setSound(v);
                        if (v) fx.play(Sfx.strike);
                      },
                    ),
                    if (!kIsWeb)
                      SwitchListTile(
                        key: const Key('settings-vibrate'),
                        title: const Text('진동', style: TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: const Text('던지기, 정답, 내 차례, 남은 10초', style: TextStyle(color: AppColors.muted)),
                        value: fx.vibrate,
                        onChanged: (v) {
                          fx.setVibrate(v);
                          if (v) fx.buzz(Buzz.medium);
                        },
                      ),
                  ],
                );
              },
            ),
            const Divider(color: AppColors.line, height: 1),
            ListTile(
              leading: const Icon(Icons.help_outline, color: AppColors.chalk),
              title: const Text('게임 규칙'),
              trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
              onTap: () {
                Navigator.of(context).pop();
                showRulesSheet(context);
              },
            ),
            if (!isPogl)
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined, color: AppColors.chalk),
              title: const Text('개인정보처리방침'),
              trailing: const Icon(Icons.open_in_new, size: 18, color: AppColors.muted),
              onTap: () => launchUrl(privacyPolicyUrl, mode: LaunchMode.externalApplication),
            ),
          ],
        ),
      ),
    );
  }
}

/// 업데이트로 앱 아이콘이 바뀐 뒤 처음 켰을 때 한 번 알려준다 (앱에서만).
Future<void> showAppIconNoticeIfChanged(
  BuildContext context, {
  Future<SharedPreferences> Function()? prefs,
}) async {
  if (kIsWeb) return;
  const key = 'appIcon.seen';
  String? previous;
  try {
    final store = await (prefs ?? SharedPreferences.getInstance)();
    previous = store.getString(key);
    if (previous == appIconVariant) return;
    await store.setString(key, appIconVariant);
  } catch (_) {
    return;
  }
  // 겨울 아이콘은 처음 보는 모든 사람에게, 원래 아이콘은 겨울 아이콘을 봤던 사람에게만 알린다.
  final show = appIconVariant == 'winter' || previous == 'winter';
  if (!show || !context.mounted) return;
  final winter = appIconVariant == 'winter';
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.panel,
      icon: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Image.asset('assets/icon/notice.png', width: 80, height: 80),
      ),
      title: Text(winter ? '앱 아이콘이 겨울 옷을 입었어요' : '앱 아이콘이 원래대로 돌아왔어요'),
      content: Text(
        winter
            ? '홈 화면의 4S 챌린지 아이콘이 눈 내리는 겨울 모습으로 바뀌었어요. 3월에 원래 아이콘으로 돌아와요.'
            : '겨울 동안 쓰던 눈 아이콘을 원래 아이콘으로 바꿨어요. 다음 겨울에 다시 만나요.',
        style: const TextStyle(color: AppColors.muted, height: 1.5),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          style: FilledButton.styleFrom(backgroundColor: AppColors.strike, foregroundColor: AppColors.onStrike),
          child: const Text('확인'),
        ),
      ],
    ),
  );
}
