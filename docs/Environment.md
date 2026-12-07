# 개발 환경

검증 기준일: 2026-12-06. WoW Forever 클라이언트 1.60.1 계열, Interface **16001**. TrailCanvas beta.15의 내장 엔진은 SPF **1.53.2**, Nav 원천 클라이언트는 **1.60.1.71309**입니다. 버전이 바뀌면 API·지형 자료와 가정을 다시 확인합니다.

| 구성 | 필요 조건 |
|---|---|
| 소스와 기본 QA | Git, Node.js 22+, npm ci |
| ZIP·설치 | PowerShell 7 (`pwsh`) |
| 오프라인 Lua 실행 | Fengari 0.1.0 (잠금 파일로 설치) |
| Lua 5.1 문법 검사 | luaparse 0.3.1 |
| 게임 연결 | 사용자가 설치한 WoW Forever와 로컬 설정 |
| 선택 연동 검사 | 설치된 OpenMap 0.8.12 API major 1/version 5, TomTom 원본 slash.lua |

## 개인 설정

config/local.example.json을 config/local.json으로 복사하고 실제 경로를 입력합니다. local.json은 Git에서 제외됩니다. 다른 위치의 설정은 WOW_FOREVER_CONFIG로 지정할 수 있습니다. 설정에는 gameRoot, addonsPath, character, characterSavedVariables, questieToc, staleAfterMinutes를 사용합니다. 예제의 ACCOUNT/REALM/CHARACTER는 자리표시자입니다.

```powershell
npm ci --ignore-scripts
npm run doctor
npm run verify
$env:WOW_ADDONS_PATH = 'D:/World of Warcraft/_forever_/Interface/AddOns'
$env:WOW_REQUIRE_INTEGRATION = '1'
npm test --workspace trailcanvas-dev
Remove-Item Env:WOW_REQUIRE_INTEGRATION
```

WOW_REQUIRE_INTEGRATION=1이면 원작 파서가 없을 때 건너뛰지 않고 실패합니다. 경로를 지정하지 않은 CI는 원작 파서 4개를 SKIP으로 기록합니다. 모의 Questie·TomTom 이벤트 시험은 계속 실행합니다.

## 게임 자료 조사

설치된 애드온의 TOC·버전·Lua·공개 API·라이선스를 우선 확인합니다. 다른 WoW 버전의 API를 그대로 가정하지 않습니다. QuestieDB는 설정된 TOC에서 읽습니다. 이 저장소는 QuestieDB나 다른 애드온 전체를 복제하지 않습니다.

```powershell
npm run character -- status
npm run character -- quest 2078
npm run character -- item 2516
npm run qdb -- search quest "퀘스트 이름"
node addons/TrailCanvas/tools/check-openmap.cjs 'GAME/Interface/AddOns/OpenMap/API.lua'
```

캐릭터 데이터는 마지막 저장 시각·오류·coverage와 함께 판단합니다. 누락은 부재의 증거가 아닙니다. `tools/character-context/data`의 선택 FDJ 캐시는 비공개 로컬 자료입니다.

## 선택 native 감사 호스트

전 지역 감사의 추가 호스트는 Python과 `requirements-audit.txt`에 고정된 Lupa2.6이다. `lupa.lua51`을 사용하며 `_VERSION`을 검사한다. `QA_PYTHON`으로 실행 파일, 필요 시 `PYTHONPATH`로 로컬 설치 경로를 지정한다. 실행 애드온에는 Python이나 npm 모듈이 포함되지 않는다. 재현 명령과 현재 실패 상태는 [감사 보고서](../addons/TrailCanvas/wiki/qa-audit/Report.md)에 있다. 테스트용 설치 경로·개인 데이터는 저장소에 공개하지 않는다.

## 업데이트

기존 애드온 코드 교체는 /reload를 기본으로 합니다. TrailCanvas는 새 파일을 TOC가 발견하지 않아도 기존 Core/Main.lua에 실행 코드가 들어가도록 빌드합니다. 첫 폴더 발견·새 Bindings/리소스 검색 등 클라이언트 캐시의 한계는 별개입니다. 게임 자동 종료나 GUI 조작은 하지 않습니다.
