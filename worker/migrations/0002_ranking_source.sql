-- 랭킹 기록의 출처 (web · pogl · android · ios · app). 화면은 그대로 하나의 랭킹이고, 나중에 나눠 보려고 저장만 한다.
-- 이 칸을 만들기 전에 쌓인 기록은 어디서 왔는지 알 수 없어 'unknown'.
ALTER TABLE rankings ADD COLUMN source TEXT NOT NULL DEFAULT 'unknown';
