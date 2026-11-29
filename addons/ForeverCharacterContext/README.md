# ForeverCharacterContext

WoW Forever에서 캐릭터·위치·장비·가방의 실제 슬롯·활성/완료 퀘스트·특성·은행 마지막 기록·보스 처치 기록을 **로컬**에 저장합니다. 버전 0.1.1, MIT.

```powershell
pwsh -File tools/install.ps1 -Addon ForeverCharacterContext  # 저장소 루트에서
npm run character -- status
npm run character -- quest 2078
npm run character -- item 2516
npm run qdb -- search quest "퀘스트 이름"
```

게임에서 `/fcc`는 메모리를 수집합니다. 디스크 반영은 `/reload`, 로그아웃 또는 정상 종료 시점입니다. 조회 결과는 실시간 캐릭터 API가 아닙니다. 개인 계정 경로는 config/local.json에만 둡니다. FDJ 내보내기 import는 선택 사항이며 일반 퀘스트 전체를 포함하지 않을 수 있습니다.

## 설계와 한계

- WoW API를 방어적으로 호출하고 수집 오류를 섹션별로 기록합니다. 값이 없으면 부재를 확정하지 않습니다.
- 은행은 실제 열었을 때의 별도 capturedAt으로 보관합니다. 가방과 합쳐 현재 수량이라고 표시하지 않습니다.
- UTF-8 JSON을 SavedVariables의 문자열로 기록합니다. 외부 리더는 Lua 문자열만 해독하며 Lua를 실행하지 않습니다.
- 네트워크 전송·애드온 메시지 전송·게임 조작·다른 애드온 수정 기능은 없습니다.
- 실제 계정·GUID·캐릭터 스냅샷과 설정은 공개 저장소에서 제외합니다.

## QA

tests/capture.lua는 합성 캐릭터와 모의 WoW API로 슬롯 수량·퀘스트 목표·장비·은행 복원·처치 기록·API 부재·수집 실패 격리를 검증합니다. Node 리더 시험은 UTF-8/JSON·손상 FDJ 거절을 확인합니다. 실제 게임 동작·저장 타이밍은 자동 시험으로 증명하지 않습니다.
