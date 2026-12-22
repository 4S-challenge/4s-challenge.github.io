import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../pogl.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../winter/snow.dart';
import '../winter/winter_controls.dart';
import 'ranking_screen.dart';
import 'solo_resume_sheet.dart';
import 'versus_lobby_screen.dart';

/// 스토어 등록에도 쓰는 개인정보처리방침 주소.
final privacyPolicyUrl = Uri.parse('https://4s-challenge.ohsangplay.com/privacy.html');

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.initialRoomCode, this.showIconNotice = false});

  /// 초대 링크(?room=XXXX)로 들어왔을 때의 방 코드. 있으면 바로 대결 화면을 연다.
  final String? initialRoomCode;

  /// 업데이트로 앱 아이콘이 바뀌었으면 처음 한 번 알려줄지 (실제 앱에서만 켠다).
  final bool showIconNotice;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    final code = widget.initialRoomCode;
    if (code != null && code.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openVersus(code);
      });
    } else if (widget.showIconNotice) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showAppIconNoticeIfChanged(context);
      });
    }
  }

  void _openVersus([String? code]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => VersusLobbyScreen(initialCode: code)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PhoneFrame(
      showAd: true,
      snow: SnowLevel.full,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          // 아래 여백은 개인정보처리방침 버튼의 터치 영역(48)이 이미 있어 작게 둔다.
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: (constraints.maxHeight - 24).clamp(0.0, double.infinity)),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      IconButton(
                        key: const Key('home-settings'),
                        tooltip: '설정',
                        onPressed: () => showSettingsSheet(context),
                        icon: const Icon(Icons.settings_outlined, color: AppColors.chalk),
                        iconSize: 26,
                        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                      ),
                      const Spacer(),
                      const HomeSnowButton(),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    '4S 챌린지',
                    textAlign: TextAlign.center,
                    style: AppFonts.display(
                      const TextStyle(
                        fontSize: 52,
                        color: AppColors.chalk,
                        height: 1.1,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '숫자야구',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      letterSpacing: 6,
                      color: AppColors.muted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Center(
                    child: SnowCap(
                      icicles: true,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.board,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.line, width: 2),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ScoreboardDigit(text: '?'),
                            SizedBox(width: 10),
                            ScoreboardDigit(text: '?'),
                            SizedBox(width: 10),
                            ScoreboardDigit(text: '?'),
                            SizedBox(width: 10),
                            ScoreboardDigit(text: '?'),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    '숨겨진 네 자리 숫자를 추리해 보세요',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: AppColors.muted),
                  ),
                  const Spacer(),
                  const SizedBox(height: 32),
                  // Pogl 빌드: 자동 검사가 이 버튼을 눌러 게임 안으로 들어간다.
                  // pogl-ready.js가 이 표시(flt-semantics-identifier)를 찾아 data-pogl-card="start"를 붙인다.
                  Semantics(
                    container: isPogl,
                    identifier: isPogl ? 'pogl-start' : null,
                    child: BigButton(
                      label: '혼자 하기',
                      icon: Icons.person_outline,
                      onPressed: () => openSolo(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  BigButton(
                    label: '친구와 대결',
                    icon: Icons.groups_outlined,
                    style: BigButtonStyle.outlined,
                    onPressed: _openVersus,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: BigButton(
                          label: '랭킹',
                          style: BigButtonStyle.tonal,
                          height: 52,
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => const RankingScreen()),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: BigButton(
                          label: '게임 규칙',
                          style: BigButtonStyle.tonal,
                          height: 52,
                          onPressed: () => showRulesSheet(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  // Pogl 빌드: 새 창이 막혀 있고 Pogl 개인정보처리방침이 적용되므로 숨긴다.
                  if (!isPogl)
                  Center(
                    child: TextButton(
                      onPressed: () => launchUrl(privacyPolicyUrl, mode: LaunchMode.externalApplication),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.muted,
                        minimumSize: const Size(48, 48),
                      ),
                      child: const Text('개인정보처리방침', style: TextStyle(fontSize: 13)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
