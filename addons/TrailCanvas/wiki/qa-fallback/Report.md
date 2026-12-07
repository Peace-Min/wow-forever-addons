# 원본 API Fallback — beta.21

2026-12-07 사용자 승인 정책: **검증 계산에서 경로를 얻지 못하면 원본 API 결과를 사용한다.** 과거 strict-only 후보의 [실패 보고서](../qa-audit/Report.md)와 증거는 덮어쓰지 않는다. 이번 기대값은 사용자 지시에 따른 public pipeline 변경이며, 과거 실패를 근거 없이 통과로 바꾼 것이 아니다. 현재 최종 독립 판정은 [Review.md의 최신 절](../qa-audit/Review.md)을 확인한다. 실클라이언트 UI·FPS·전 좌표쌍 물리 통행성은 미검증이다.

## 구현 계약

동일 runtime의 최종 native 실행 결과는 다음과 같다. [집계 원문](evidence/summary.json)과 각 suite 로그를 함께 보관한다.

| 층 | 결과 |
|---|---|
| 상태/UI·설치본 연동 | 117/117 |
| 실제 Nav public pipeline | 29/29 |
| 원본 Fallback 계약 | 19/19 |
| 국소/Band·A*·원작 clearance·자료 경계 | 26/26 + 66/66 + 9/9 + 42/42 |
| 위 이름 있는 시험 합계 | **308/308**, geometry fuzz1,500회와 비용 oracle50개는 내부 반복으로 별도 분모 |
| 호스트 성능 | 경로8/8, 취소20/20 |
| 지역300건 | checked247 / original-fallback41 / 양쪽 no-route12 |
| 원본 비교 | fallback41/41 점열·비용 일치 |
| checked 선분 오류·원본 불일치·순서 불일치·예외·worker timeout | 0 |

전체300건은 모두 callback으로 끝났으며, no-route12건을 경로 생성 성공으로 세지 않는다. 데이터 무결성은 전체1,740tile / 8,434압축 필드, 독립 grid/base height/floor header 검사7,810,860cell 오류0이다. 이 수치는 resolved graph 전체 또는 실제 물리 통행성 검증량이 아니다.

호스트 지역 실행의 최대 slice, 첫 원본 초기화 시간, 최대 프로세스RSS는 [집계 원문](evidence/summary.json)에 실제 재실행 값으로 기록한다. RSS는 동일 worker에서 제품·원본·비교 baseline을 함께 로드한 프로세스 값이며 애드온 전용 게임 메모리 사용량이 아니다. 원본 초기화는 동기 작업이고 프레임 예산 합격이나 게임 FPS를 보증하지 않는다.

공개 checkout에서 같은 소스를 재현하도록 자체 Lua/CJS와 시험 소스는 LF로 고정하고 원작 vendor 및 측정 evidence는 Git 줄바꿈 변환에서 제외했다. [정규화 비교](evidence/line-endings.json)는 직전 승인 대상과 줄바꿈 이외의 텍스트가 같음을 확인한다. 정규화 후 전체 native suite/지역300건을 다시 실행했다. 소스 커밋과 실제 입력 파일 일치 검사는 [source-commit.json](evidence/source-commit.json)에 있다.

1. `EmbeddedRouting.FindRoute`가 checked/local/grid 결과를 우선 사용한다. offmesh/unreachable/searchlimit/checked 예외/endpoint-gap이면 original phase로 한 번 전환한다.
2. 원본 phase는 byte-identical SPF1.53.2의 PathCeiling/PathGrid/Path/PathJobs를 **별도 namespace, 복제된 Nav, 별도 decoder·scratch·scheduler**로 실행한다. 원본 엔진은 첫 fallback 때만 초기화한다. 공유 Road 입력은 읽기 전용이고 Band는 원작 Holds 함수만 소비한다. 설치된 SPF나 외부 서비스는 호출하지 않는다.
3. 원본 points와 비용은 callback에서 그대로 전달한다. 원본이 보정한 시작·끝을 사용자 위치/클릭으로 옮기거나 직선을 덧붙이지 않는다. `method=original-fallback`, `clearanceVerified=false`, checked 실패 사유를 보존한다. 원본까지 nil이면 `status=no-route`와 사유를 반환한다. **항상 성공 경로가 있다는 약속은 하지 않는다.**
4. 기존 PlanRoute v2의 cancel handle / preflight nil+reason / callback(points 또는 nil, reason) 호환성을 유지한다. 성공 객체에 status·출처·원본 비용·요청 당시 위치가 있고, no-route callback 및 preflight의 세 번째 값에 상태 객체를 추가한다. 취소 요청은 stale 완료 callback을 억제한다. 좌표 오류·다른 대륙·Nav 없음·취소는 원본을 무의미하게 반복 호출하지 않는다.
5. 원본 payload의 finite XY/대륙/점수/비용 형식을 확인한다. 손상된 payload는 경로로 전시하지 않고 no-route로 끝낸다. 원본에도 경로가 없을 때 가짜 직선을 만드는 fallback은 없다. 자동 추천 실패 시 이전 수동 경로 보존 정책은 유지한다.

## 모델·표시에서 보존하는 범위

API callback의 원본 map/XY/z/jump/depth/depthCut와 비용을 보존한다. 모델은 map을 `route.instance`로 집약하고, XY와 모든 보존 점 속성이 **정확히 같은** 연속 중복만 합친다. 0.005만큼 다른 좌표, 같은XY의 다른 높이·jump·depth·depthCut는 유지한다. 모델은 routingCost와 출처도 저장한다. ETA는 원본 비용을 시간으로 오인하지 않고 기존 현재 속도 기반으로 계산한다.

지도·미니맵은 원본 jump departure edge를 일반 걷는 선으로 그리지 않고 선 hit 판정에서도 제외한다. 최근접 계산은 jump gap 내부에 투영하지 않으며 앞보기는 출발점에서 멈춘다. 가까이 도달하면 `수동 통과 구간`을 표시하고 이후 실제 위치가 다음 일반 선에 도달하면 안내를 이어간다. 남은 경로에 비도보 gap이 있으면 도보 ETA를 확정하지 않는다. 일반 bend는 여전히 편집점이며 필수 경유지가 아니다.

z/depth를 저장해도 현재 층 식별이나 3D 물리 경로 검증을 구현한 것은 아니다. 2D 최근접/도착 판정은 같은XY 다층을 구분하지 못한다. 원본 snapped 마지막 점이 요청한 클릭과 다를 수 있으며, 경로 끝 도달을 원래 클릭 위치의 물리 도착으로 보증하지 않는다.

`requestedGoal`은 원본이 보정한 끝점과 별도로 보존한다. 우클릭 재계산, Questie·/way의 같은 목표 재선택, Undo/Redo 및 저장 복원은 원래 목표를 유지한다. 사용자가 마지막 점을 직접 옮기면 새 목표로 바뀐다. 수동 편집 이후는 `manual-edit`, 현재 routingCost 없음·clearanceVerified=false로 표시하고 sourceRoutingMethod/sourceRoutingCost에 이전 원본의 출처/비용만 보존한다. 편집한 경로를 원본 검증 결과라고 표시하지 않는다.

## 시험·독립 검토

실행별 정확한 수치·종료 코드·sentinel은 [suites.json](evidence/suites.json), 모든 지역 좌표와 원본 비교는 [regions-results.json](evidence/regions-results.json), 전체 사례는 [Cases.md](Cases.md)에 있다. [manifest.json](evidence/manifest.json)은 runtime·harness·fixture·preferred sources·증거를 연결하며, 보고서 생성 전 같은 소스로 빌드해 runtime 재현도 검사한다.

새 suite는 상태/UI·설치본 TomTom 통합, 실제 Nav public pipeline, original phase 계약19개, 별도 국소/Band26개, bounded A*66개(독립 Dijkstra50개 포함), 원작 clearance9개, 미지원map/물/tile42개, cold/warm8회와 취소20회를 각각 실행한다. original phase 계약은 원본 그대로 사용, 양쪽 없음, nodata/outside/cancelled, 중복 완료·늦은 응답·예외·취소를 구분한다.

실제 스톰윈드/장거리 public 경로는 original phase 결과와 원본 직접 호출의 좌표·비용을 대조한다. 실제 원본 coroutine이 두 slice 진행한 뒤 전투로 정지하고 취소되었을 때 두 scheduler가 co를 해제하고 늦은 callback을 전달하지 않는 시험도 수행한다. 원본 초기화의 동기 복사/모듈 시작 지연과 heap before/after는 `job.originalInit`에 별도 기록한다. cold/warm 전체 요청 지연·slice·RSS·취소 지연은 호스트 관찰이며 게임 FPS 합격을 뜻하지 않는다. timer queue는 실제 프레임 시뮬레이터가 아니다.

전 지역 표본은 같은 고정50지역×6입력300건이다. `PASS`는 checked 경로의 정책 검사 통과, `ORIGINAL_FALLBACK`은 원본 경로 사용이며 **checked geometry PASS와 다른 분모**다. 각 original-fallback은 별도 baseline의 점열·비용과 일치하는지 검사한다. `geometryOK=false`인 원본 경로도 기록하고 원본이 안전하게 검증되었다고 바꾸지 않는다. 양쪽 경로가 없으면 관찰 no-route로 기록하고, 게임에서 길이 없다는 증명으로 해석하지 않는다. 런타임 예외·checked geometry 위반·원본 불일치·순서 불일치·표본 누락·timeout은 실패로 유지한다.

독립 검토에서 발견한 F-08(같은 목표 재선택 시 편집선 소실)은 requestedGoal 비교와 두 출처의 회귀로 수정했다. 기존 반복 시험도 반환점에 입력을 맞추던 기준을 원래 명령 반복으로 고쳤다. F-09(0.01 이하 다른XY 병합)은 정확한 XY/속성 비교와 0.005 차이 고정 시험으로 수정했다. jump-only·연속jump·마지막 표식·높이 속성·편집/삽입/삭제·Undo/Redo·저장 복원·지도/미니맵 이전 선 잔상 제거도 별도 시험한다.

## 과거 결과와 현재 정책의 차이

beta.20 strict-only에서 스톰윈드/장거리 searchlimit과 Zephras 경계 거절이 남았다. 오늘 사용자 승인으로 원본 result를 fallback에 허용한 뒤, 실제 public pipeline이 같은 입력에서 원본 경로를 반환하는 것을 요구한다. 하위 checked 정책의 dry 반례는 별도 시험에 그대로 남기고 이를 원본 물리 안전성 합격으로 바꾸지 않는다. 달의 숲은 특정4yd 하강 모양 고정 대신 목적지 연결과 출처를 검사하며 원래 5yd 하강 정책 경계 시험은 따로 유지한다.

## 재현

```powershell
npm run build --workspace trailcanvas-dev
# QA_PYTHON: Lupa2.6/lua51 호스트 Python, PYTHONPATH: 해당 설치 경로
# WOW_ADDONS_PATH + WOW_REQUIRE_INTEGRATION=1: 설치본 parser/corpse 필수 검사
node addons/TrailCanvas/tools/audit-suites.cjs .local/qa/beta21-suites
node addons/TrailCanvas/tools/audit-routing.cjs .local/qa/beta21-regions
node addons/TrailCanvas/tools/audit-inventory.cjs .local/qa/beta21-semantics.json
node addons/TrailCanvas/tools/audit-report.cjs .local/qa/beta21-regions .local/qa/beta21-suites .local/qa/beta21-semantics.json addons/TrailCanvas/wiki/qa-fallback
npm run verify
```

vendor76개 SHA 고정과 GPL 원문을 유지한다. 일반 업데이트는 기존 Core/Main.lua 번들로 `/reload`를 사용하며 새 TOC 파일 발견을 요구하지 않는다. 자동 GitHub Actions는 미활성이다. 실제 클라이언트를 조작하거나 사용자에게 반복 수동 QA를 요구하지 않았다. 패키지는 구조 검사용으로 먼저 생성하고 설치는 최종 독립 검토 이후에만 수행한다.
