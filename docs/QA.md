# QA 운영

**2026-12-07 최신 기준: [beta.21 원본 Fallback](../addons/TrailCanvas/wiki/qa-fallback/Report.md).** 검증/원본/no-route를 별도 분모로 집계하고 원본이 반환한 좌표·비용 동일성을 검사합니다. 이전 beta.20 FAIL을 새 결과로 덮지 않습니다. 최신 cases/manifest와 독립 판정에 연결합니다.

**2026-12-06 전 지역 감사가 아래 과거 성공 요약보다 우선한다.** beta.20 작업본은 제품 회귀 FAIL / 배포 NO-GO이며 설치하지 않았다. [보고서](../addons/TrailCanvas/wiki/qa-audit/Report.md), [전체 사례](../addons/TrailCanvas/wiki/qa-audit/Cases.md), [독립 판정](../addons/TrailCanvas/wiki/qa-audit/Review.md)을 확인한다. 실패한 suite 뒤에도 나머지를 수집하는 `audit-suites.cjs`와 전50지역 driver는 실패를 비정상 종료로 유지한다.

현재 beta.19 기준은 설치본 파서·시체 모듈 포함 104개 동작 + 실제 엔진 24개 + 기하 1,500개입니다. 원본 모듈이 없는 오프라인 환경은 98개 동작입니다. 스톰윈드·아이언포지 대표 좌표는 도시 끝점 재검증 후 성공했습니다. [도시 끝점 QA](../addons/TrailCanvas/wiki/City-Endpoints.md), [달의 숲 디버깅](../addons/TrailCanvas/wiki/Moonglade-Debug.md), [지형·설정 QA](../addons/TrailCanvas/wiki/Terrain-and-Settings.md).

현재 자동 GitHub Actions는 토큰 권한 제한으로 미활성이며 [템플릿과 활성화 절차](../ci/README.md)를 제공합니다. 아래 기준 결과는 로컬 실행 결과입니다.

## 실행

```powershell
npm ci --ignore-scripts
npm run verify
pwsh -File tools/package.ps1 -Addon TrailCanvas
pwsh -File tools/package.ps1 -Addon ForeverCharacterContext
```

| 단계 | 증명하는 범위 | 증명하지 않는 범위 |
|---|---|---|
| 순수 모델·기하 1,500 사례 | 편집·히스토리·최근접 선·앞보기·좌표 계산 | 실제 지형 통행성 |
| 모의 게임 UI/API | 클릭·드래그·소유권·보호 분기·ETA 출력 | 실제 프레임 레이어·secret 동작 |
| 실제 Nav/Fengari/Node zlib | 고정 Nav 해독과 원작 Lua 탐색 실행 | 게임의 현재 충돌/성능 |
| 정적 검사 | Lua 5.1·TOC·XML·아이콘·벤더 해시·공개 파일 | 모든 런타임 오류·모든 비밀 탐지 |
| 설치 원본 파서 시험 | 지정한 설치본 TomTom slash 처리 | 전체 TomTom 게임 UI |
| 실제 게임 | 별도 기록할 관찰 | 자동 QA 결과로 대신 표시하지 않음 |

## 기준 결과

TrailCanvas beta.13의 기존 로컬 기준은 **84개 모의/통합 동작 + 16개 내장 엔진 + 기하 1,500개**입니다. 게임 없는 기본 실행은 원작 TomTom 4개를 명시적으로 건너뛰어 **80 + 16**입니다. 단순 합산으로 서로 다른 시험층을 혼동하지 않습니다. 원본 Nav 블록 65개, 가젯잔·크로스로드·스톰윈드·아이언포지 경로를 사용합니다.

ForeverCharacterContext는 합성 데이터로 수집기·슬롯 수량·퀘스트 목표·은행/처치·오류 격리를 확인하고 Node에서 UTF-8 문자열·JSON·손상 FDJ 거절을 확인합니다. 개인 SavedVariables를 시험 fixture로 쓰지 않습니다.

Fengari CLI는 오류를 출력하고 종료 코드 0을 돌려줄 수 있어 stderr와 마지막 성공 표식을 함께 검사합니다. 성공 표식 없이 종료하거나 실제 Lua 예외가 나오면 실패합니다. root npm scripts도 하위 실패를 전달합니다.

## 증거

소스 변경의 커밋 SHA, 도구/클라이언트/원본 버전, 시험 명령, 통과·SKIP·미검증을 남깁니다. 원시 로그·화면에는 계정·경로가 들어갈 수 있으므로 공개 전에 검토하고 요약만 올립니다. 향후 CI를 활성화하면 로그·ZIP을 Actions에서 확인할 수 있습니다. 로컬 원본 기록은 개인 작업 폴더에 보관합니다.

실게임 렌더링, 한국어 폰트 배치, 실제 이동·통행성·프레임 시간은 별도 미검증으로 남깁니다. 자동 시험 통과를 근거로 이 상태를 통과로 바꾸지 않습니다.
