# TrailCanvas 독립 QA 검토 이력

> 최신 최종 판정 — 2026-12-07, 문서 말미 참조: **LF 정규화 beta.21 오프라인 동작 PASS / 증거 품질 APPROVED / 지정 runtime의 로컬 설치 기술 게이트 PASS(HOLD 해제) / 실클라이언트 미검증**. 기준 runtime은 `d1b5e8baa56a00a2c0c0521f5565109b964dc5308df1357fe7d4305fa0fd8ced`, 코드 커밋은 `3c8d5f25f958f69ee853e576545577f4fbfa49d3`. 원본 fallback은 clearance 검증 합격이 아니며 전체 좌표쌍의 물리 통행성은 보증하지 않는다. 아래 과거 FAIL·예비 검토·LF HOLD는 당시 정책·소스에 대한 역사 기록이다.

검토일: 2026-12-06 KST. 검토자는 구현·기존 시험 파일을 수정하지 않았다. 게임 실행·컴퓨터 유즈·플레이어 조작·설치·패키징은 하지 않았다.

## 판정: FAIL — 시체 연동 결함 재현 / 종합 지역 검증은 BLOCKED

현재 beta.19의 기존 자동 시험은 통과하지만, 일시적인 유령 위치 조회 실패 후 시체 목적지를 영구적으로 대기열에서 잃는 결함을 독립 재현했다(F-01). 따라서 초기 전체 판정은 **FAIL**이다. 전 지역·전 대륙 종합 보고서와 재현 가능한 실행 산출물은 아직 제출받지 않았으므로 그 부분은 **BLOCKED(증거 대기)**다. 향후 통과를 보장하지 않는다.

이 판정은 현재 고정 소스의 오프라인 검토다. 모든 좌표쌍의 통행성을 시험했다는 뜻이 아니며, 자동 시험 PASS는 실클라이언트 UI·전투 API·충돌·프레임 성능 PASS가 아니다.

## 검토 소스와 실행 연결

기준 HEAD: `9f7efafcb83fc997dffd88b91e7b5c60e8492157`. 최초 `git status --short`는 빈 출력이었다. 시험 후 아래 Main/시험 파일 해시는 동일했다. 검토 중 다른 작업자가 생성한 `tests/fixtures/` 미추적 경로를 관찰했으며, 이 초기 실행의 입력으로 사용하지 않았다. HEAD만으로 후속 미커밋 변경을 대표하지 않는다.

다음 경로는 모두 `addons/TrailCanvas/` 기준이며 SHA256은 소문자로 표기했다.

| 입력 | SHA256 |
|---|---|
| `addon/TrailCanvas/Core/Main.lua` (실제 시험이 로드한 생성 번들) | `4fd798d979a0b40a8be1b7ad201d71a9c38ab610828d4519e1c359c45c6cdb38` |
| `addon/TrailCanvas/Core/TerrainPath.lua` | `984528f067ded5f4aa49a1d1afe70d0dc31155012f1f954b48f4b92f086c6166` |
| `addon/TrailCanvas/Core/QuestieBridge.lua` | `76dd80d5ba14358d744343a53789c0b8bc389d6a20b01bfb0e92efcdc972afb8` |
| `tools/build.cjs` | `86c78529079e916acac39ef2e3eac180d6e24193cf48d6c3328964378254b152` |
| `tools/test.cjs` | `be9917e404e2cf0c7d7f109f3478d7f3f4e9ec0bd0b39f57e06cac9456a03c30` |
| `tools/test-routing.cjs` | `a5e6fb8c55692787895daebba0fab8d06e5b48419519bad715344a54d934baad` |
| `tests/run.lua` | `dd6aa55f26b446435319de2b5f13ef2ce8935cae15e7aeaaa45b87d66c357cc4` |
| `tests/routing.lua` | `2ac142b1c3750a451aa3c216a55dacfc0ae42a9e1c48246c885fb937e6d357d0` |
| `addon/TrailCanvas/Vendor/SPFWalking/MANIFEST.json` | `b686d623827b45950df395a6a337796a37d936a368c25a09caa77d53eb41d6e1` |

환경: Node v22.14.0, npm 10.9.2, 저장소 Fengari, Node zlib, SPF 1.53.2 / Nav 71309. 캐릭터 상태 reader도 지침에 따라 실행했으나 개인 상태는 이 감사의 시험 입력·합격 근거로 사용하지 않았다. 저장 상태는 실시간 상태가 아니다.

### 기존 동작·기하 및 엔진 시험 재실행

작업 디렉터리 `addons/TrailCanvas`에서 `node tools/test.cjs`를 실행했다. 소스 불변을 위해 npm pretest/build는 실행하지 않고 기존 생성 번들을 검토했다.

- 종료 코드 0, `RESULT: 98 tests passed; geometry fuzz cases: 1500; runtime errors: 0`.
- 설치본 TomTom parser 5개 + corpse 모듈 1개는 기본 실행에서 명시적 SKIP.
- `ROUTING RESULT: 24 tests passed`; `realTerrainDecodes: 378`.
- 실제 Nav 결과: 가젯잔 60점/1100.3, 크로스로드 6점/111.0, 스톰윈드 11점/75.8·38점/455.3·67점/798.7, 아이언포지 4점/64.8, 달의 숲 45점/471.5, 가젯잔→크로스로드 461점/8511.1. 비용은 엔진 출력이며 실제 이동 시간 측정이 아니다.
- 378은 `tools/test-routing.cjs`에서 inflate 호출을 센 값이다. 고유 지역 수·고유 타일 수·모든 Nav 블록 수 또는 커버리지 비율로 해석하지 않는다.

### 설치본 연동 재실행

로컬 설정의 AddOns 경로를 `WOW_ADDONS_PATH`로 지정하고 `WOW_REQUIRE_INTEGRATION=1`로 `node ../../node_modules/fengari-node-cli/src/lua-cli.js tests/run.lua`를 실행했다. 종료 코드 0, 오류 출력 없이 최종 `RESULT: 104 tests passed; geometry fuzz cases: 1500; runtime errors: 0`을 확인했다. Fengari 종료 코드만으로 합격 처리하지 않았다. 설치본 `TomTom/modules/slash.lua`와 `TomTom/modules/corpse.lua`가 실행되었으며 mock API 위에서의 연동이지 실제 게임 연동 성공은 아니다.

### 정적 검사 재실행

`node tools/check.cjs`: 종료 코드 0. Lua 5.1 문법, stable TOC entry 1개, binding 8개, 아이콘 3개, Interface 16001, 내장 SPF 1.53.2 고지 및 manifest 항목 수 76 확인. 이 명령만으로 전체 벤더 해시·빌드 재생성 일치·공개 감사·ZIP 검증을 완료했다고 주장하지 않는다. 후속 종합 실행에는 별도로 포함해야 한다.

## 구체적 결함 및 잘못된 합격 기준

### F-01 / 높음 / 실제 결함: 유령 위치 일시 누락 시 시체 대기 목적지 소실

근거: `addon/TrailCanvas/Core/QuestieBridge.lua:108-120`, 특히 117행과 119행, `B.Import` 62행.

`B.Update`는 유령·비전투 상태에서 `C.Player()` 또는 `C.FromMap()`이 nil이어도 대기하지 않는다. `B.pending=nil`을 먼저 수행하고 Import가 좌표 없음으로 거절한다. 다음 Update에서 좌표가 정상이어도 재시도할 대기 항목이 없다. 유령/묘지 위치가 준비될 때까지 기다리라는 beta.18 지침을 충족하지 못한다. 기존 시체 시험 `tests/run.lua:754`는 유효한 플레이어 좌표가 시체와 같다가 묘지 좌표로 바뀌는 경우만 다루며 nil 전환을 놓친다.

독립 재현은 기존 시험을 수정하지 않고 별도 scratch Lua에서 Geometry와 QuestieBridge 원본을 로드해 수행했다. 아래 코드는 같은 모듈 계약의 최소 재현으로, `addons/TrailCanvas`에서 Fengari로 실행 가능하다. 게임 API는 mock이다.

```lua
local NS={ready=true,db={settings={corpse=true}},model={},WorldMap={}}
assert(loadfile('addon/TrailCanvas/Core/Geometry.lua'))('TrailCanvas',NS)
local available=false
NS.Coordinates={
 Try=function(fn,...) if type(fn)=='function' then return fn(...) end end,
 Player=function() if available then return {x=400,y=-200},1 end end,
 FromMap=function() return {x=700,y=-200},1 end}
function UnitIsDeadOrGhost() return true end
function UnitIsGhost() return true end
function InCombatLockdown() return false end
NS.Print=function() end
local imports=0
NS.SetDestination=function() imports=imports+1;return false end
TomTom={RegisterCallback=function() end,UnregisterCallback=function() end,
 RemoveWaypoint=function() end,IsValidWaypoint=function() return true end}
assert(loadfile('addon/TrailCanvas/Core/QuestieBridge.lua'))('TrailCanvas',NS)
local B=NS.QuestieBridge
assert(B.Register())
B.Added(nil,{1446,.2,.3,corpse=true})
assert(B.pending)
B.Update()
print('after missing position: pending='..tostring(B.pending~=nil)..' imports='..imports)
available=true
B.Update()
print('after position recovers: pending='..tostring(B.pending~=nil)..' imports='..imports)
assert(B.pending==nil and imports==0,'reproduction changed')
```

관찰 출력은 두 단계 모두 `pending=false imports=0`이었다. 마지막 assert는 결함 재현의 성공 표시이며 제품 요구의 합격 표시가 아니다. 설치된 TomTom corpse 모듈은 waypoint 생성 후 poll frame을 Hide하므로 자동 재이벤트가 반드시 올 것이라고 기대할 수 없다.

수정 합격 기준: 유효한 corpse UID·설정·죽음 상태가 유지되는 동안 일시적인 player/goal 변환 실패는 대기 항목을 유지하고, 좌표 복구 후 정확히 한 번 가져온다. UID 제거·부활·설정 OFF·새 목표 등 대기 무효화는 별도 검증한다. 실제 UI 재현은 수행하지 않았다.

### F-02 / 중간 / 시험 기준 결함: 아이언포지 성공 회귀를 실패도 PASS로 허용

`tests/routing.lua:44-47`은 아이언포지에서 경로가 없어도 이유가 `offmesh`이면 PASS다. 현재 동일 입력은 4점/64.8로 성공했다. 향후 이 고정 성공 사례가 망가져도 시험은 녹색일 수 있다. `wiki/City-Endpoints.md`의 성공 회귀 주장과 분리해야 한다. 성공이 기대되는 고정 좌표와 의도적으로 연결이 불가능한 거절 fixture를 별도 사례로 고정하고, 각각 결과·사유를 단일 기준으로 검사해야 한다.

### F-03 / 중간 / 커버리지 공백: 전 지역·전 대륙 근거 부족

`tests/routing.lua:25-53`은 Nav 0·1·2991 테이블 존재와 일부 대표 경로만 검사한다. 2991(원본 헤더: Zephras Isle)은 실제 경로 사례가 없다. Nav0/1/2991의 nx×ny 외곽 범위(42×23, 56×49, 7×6)는 데이터가 채워진 타일 수가 아니다. 전체 인벤토리·비어 있는 구역·실제 해독 성공률·지역 대응표·층/방향 링크별 분모가 없다. 장거리 461점 사례도 전 지역 검증이 아니다.

### F-04 / 중간 / 시험 기준 공백: 층 관측 시험이 전부 nil이어도 PASS 가능

`tests/routing.lua:142-145`는 floor height가 nil 또는 0 아님을 요구할 뿐이다. 높이 0 배제의 음성 검사로는 유효하나 관측/저장/복구가 동작한다는 양성 증거가 아니다. 알려진 층 fixture에서 기대 관측값·band 유지·관측되지 않은 nil을 구분하는 검사가 필요하다. `EndpointOnSurface` 합성 시험은 같은 셀 제한을 확인하지만 실제 다층 끝점의 방향별 clearEnd 거절까지 증명하지 않는다.

### F-05 / 중간 / 실행 모델·성능 증거 공백

`tests/routing.lua:16-23`의 drain은 now를 진행시키지 않고 `at>now+1`인 timer를 제거한 채 실행하지 않는다. 게임의 시간 순서·긴 지연·전투 진입 중간 시점을 일반적으로 재현하지 않는다. 즉시 취소·처음부터 전투인 사례는 있지만, 중간 decode/refine/대기 callback에 대한 취소·전투와 시간 순서의 전체 행렬은 없다. 출력된 slices와 `Path.budget=2.5` 설정값은 실제 프레임 상한 증거가 아니다. 긴 경로의 p95/max slice 시간·cold/warm cache·메모리·반복 작업 해제 결과가 아직 없다.

### F-06 / 검토 위험 / 아직 실제 버그로 단정하지 않음: 3D 결과의 2D 안내 변환

`Core/Recommended.lua:42-52`는 embedded points에서 XY 거리 0.01 이하 점을 합치고 z를 보존하지 않는다. 달의 숲 시험은 4yd 수직 하강이 엔진 points에 있음을 확인한 뒤 Convert가 truthy인지만 검사한다(`tests/routing.lua:93-104`). 다층 경로의 동일 XY·서로 다른 z가 2D 지도/최근접 안내에서 의도대로 표현되는지 추가 기준이 필요하다. 이것만으로 지형 경로가 끊겼다고 판정하지 않지만, 모든 층을 올바르게 안내한다고도 합격 처리할 수 없다.

## 후속 종합 결과의 필수 합격 기준

| 검증 축 | 제출·확인해야 할 증거와 합격 조건 |
|---|---|
| 소스와 재현성 | commit, dirty diff/파일 해시, 생성 Main hash, manifest와 벤더 검증 결과, 시험 harness hash, 명령·환경·seed·종료 코드·오류·최종 sentinel을 실행별로 연결. 분석 중 소스 변경 시 구분 또는 재실행. |
| 전체 데이터 인벤토리 | map 0/1/2991 및 미지원 맵을 명시. 파일/압축 블록/실제 존재 타일/노드/층/방향 링크 등 각각의 분모와 성공·실패·미시험을 구분. 전체 압축 자료의 구조·해독 검증과 경로 샘플링을 별도 집계. |
| 지역별 경로 표본 | 지원 데이터 구역별 표본 선정 규칙과 고정 seed·좌표·기대 결과·층을 기록. 인접/구역 경계/장거리/도시/산길/물/자료 가장자리/자료 없는 끝점·다른 대륙 포함. 지역 대표성의 누락을 표에 드러내고 전 좌표쌍 검증으로 표현하지 않음. |
| 층·방향 링크 | 알려진 z는 보존. unknown z는 같은 셀에서 기존 clearEnd를 통과할 때만 허용. 실제 층 전이·일방 하강/역방향 거절·5yd 경계 초과·동일 XY 다층·확인되지 않은 connector 거절의 양성/음성 사례를 각각 고정. |
| 지형 | 반환 선분이 허용된 방향의 refined 이웃과 검증된 끝점 연결에서 나왔는지 추적. U자/산길 우회, 물 및 centre-only/비국소 링크 종류를 구분. 경로 없음도 정상일 수 있으나 성공 예상 사례를 사후 fail-closed 합격으로 바꾸지 않음. |
| 취소·이동·전투 | 새 목표·편집·삭제·설정 OFF 후 stale 성공/실패/예외 callback 무효화. 탐색 중 decode/refine/전투 진입·해제·중복 요청 시점 검증. 12yd 경계와 corridor 이동·최대 두 번 재탐색·대륙 변경·좌표 nil, 안내/waypoint 소유권 확인. |
| 시체·복원 | F-01 해결 및 회귀 시험. 유령 전환/묘지 위치 지연·nil·맵 변환 실패·전투·UID 제거·설정 OFF·부활·새 목표/삭제·paused/계산 중 경로·저장 후 복구에서 이전 경로와 안내 상태를 보존. |
| 연동 | 기본 mock과 설치본 slash/corpse 결과를 분리. 실제 설치본 버전/해시·skip 수 기록. Questie/way 반복·재생·다른 addon UID·OpenMap 좌표 변환·미설치 fallback과 소유권 보존. |
| 경로 크기·성능 | 실제 경로와 합성 한계값을 구분. 현재 700점 성공만으로 8192점 상한을 증명하지 않음. embedded 변환·모델·표시에서 8192 수용/8193 거절 경계 확인. 호스트의 시간/메모리·최악 사례·반복 해제·취소 지연에 사전 수용 기준을 두고 결과 기록. 클라이언트 FPS로 환산하지 않음. |
| 전체 회귀·배포 산출물 | 관련 회귀, `npm test`, `npm run check`, 빌드 재현 및 패키징 증거를 최종 검토 hash와 연결. 현재 초기 감사는 패키징/설치의 합격 판정이 아님. |
| 결론의 정확성 | F-01 같은 확인된 결함을 해결하고 F-02 같은 약한 oracle을 수정. 모든 예외/실패 유형과 잔여 공백을 설명. 실클라이언트 UI·실제 충돌·FPS는 미검증으로 계속 구분. 오프라인 분석 범위에 한정한 PASS만 고려하며 전 지역 실이동 보증은 하지 않음. |

후속 보고서 경로를 받으면 실행 입력·해시·원시 결과와 실패 분류를 먼저 대조하고, 필요한 대표/반례를 독립 재실행한 뒤 판정을 갱신한다. 숫자 합산이나 구현자의 PASS 문자열만으로 이 판정을 바꾸지 않는다.

## 후속 설계 검토 — 같은/이웃 셀의 직접 끝점 연결

2026-12-06 추가 요청에 따른 설계 검토다. 구현자는 F-01/F-02 수정 중이며 전체 압축 8,434블록·1,740타일, grid/height 7,810,860셀, 지역 카탈로그 50×6 표본의 초기 실행을 알렸다. 이 숫자는 **구현자 보고**이며 이 검토에서 전수 재실행·확인한 결과가 아니다. 최종 판정 요청이 아니므로 위 초기 판정은 유지한다. F-01/F-02의 수정 완료도 아직 독립 판정하지 않았다.

초기 자료 중 `.local/qa/global-audit-initial/run.json`과 `region-1439.jsonl`의 첫 레코드를 읽었다. run manifest의 Main hash는 위 초기 감사의 `4fd798d9…`와 일치한다. `LOCAL-FWD-1439`는 `(6173.13432835821,-417.9104477611945,z=500)` → `(6181.094527363184,-409.9502487562204,z=490)`에서 strict `offmesh`, 원작 7점/49.692662186024를 기록한다. 이것은 초기 실행의 차이 증거이며, 두 엔진 mutable Nav 공유 가능성이 제기된 상태의 baseline은 신뢰성이 확정되지 않았다. 원작이 7점을 반환했다는 사실만으로 해당 두 끝점의 직선이 검증되는 것도 아니다.

### 원작 함수 계약에서 확인한 주의점

검토 원본은 `Vendor/SPFWalking/Routing/PathGrid.lua`의 `dryCell`(2376행 부근), `toward`(2408-2554행), `clearSight`(2563-2590행), `Routing/Path.lua`의 `own/clearEnd`(810-844행)다.

- `sightOnly`는 이미 해독된 단일 건조 표면을 위한 보수적인 경로다. **시작 셀은 호출 전에 직접 검증해야 한다.** `toward` 내부의 dryCell 검사는 다음 셀 및 대각선 옆 셀에 적용된다. 같은 셀에서는 crossing 루프를 실행하지 않으므로 시작 셀의 바닥·층·높이 유효성을 자동 증명하지 않는다. `clearSight`는 호출 전에 양 끝 dryCell과 표면 높이를 검사하는 참고 계약이다.
- `toward`는 원하는 `(wk,wn)`을 못 찾으면 도달한 다른 표면 중 가장 빠른 것을 반환할 수 있다. 성공은 첫 반환값의 truthy 여부가 아니라 **반환 cluster와 node가 목표 표면 둘 다와 같은지**로 판정해야 한다. `nil,true,time`은 일반 toward의 bare tail 상태이며 직접 연결 성공으로 인정하면 안 된다.
- `sightOnly`는 `costs[j]==0`을 요구하고 centre-only/offCentre 규칙을 검사한다. 일반 `neighbours`에서 발견한 cost=0만으로 임의 fractional 좌표 사이의 선분이 증명되지는 않는다. 대각선은 두 옆 셀도 읽으며, 직선이 cell centre line에서 벗어나면 연결이 거절될 수 있다.
- 알려진 z의 표면 선택 및 허용 오차는 기존 `standing/own` 계약과 비교해야 한다. unknown z를 다른 셀의 선택된 층 높이로 복사하는 것은 기존 beta.19의 동일 셀 제한과 다르다. 독립적으로 확인한 각 끝점 표면에서 directed connector를 증명하는 설계와 단순 재높이 추측을 구분해야 한다. band도 누락하거나 조용히 무시하면 안 된다.

### 추가 필수 반례와 양성 대조군

| 번호 | 고정해야 할 입력/변형 | 요구 결과 |
|---|---|---|
| L-01 | 같은 셀·서로 다른 fractional XY, start가 blocked/미해독/없는 타일/extra floor 위인 경우. 정상 단일 dry surface를 양성 대조로 둔다. | 같은 셀이라는 이유만으로 성공하지 않음. 양 끝의 유효 표면을 먼저 증명. unknown은 확인된 정책 범위만 허용. |
| L-02 | 같은 XY에 두 층, 알려진 z 서로 다름·서로 끊김, start/goal band 불일치, known z=0, 알려진 z가 허용 오차 밖. | 층 자동 교체 금지. 잘못된 층에서 반환된 truthy node도 거절. known z를 unknown 취급하지 않음. 다층 자체가 범위 밖이면 명시적으로 거절. |
| L-03 | 실제 단방향 이웃 A→B와 역방향 B→A, 높이 차가 큰 Darkshore 초기 좌표, 비국소 cost 링크·teleport·5yd 초과 하강. | 각각의 방향 원본 링크로 판정. A→B 성공을 B→A로 재사용하지 않음. cost=0의 실제 directed 인접 연결과 기존 짧은 same-cell descent 예외를 혼동하지 않음. |
| L-04 | format 4 centre-only 링크의 centre→centre 양성, 두 클릭을 평행 이동한 off-centre 선, 기울기를 바꾼 선, sight/no-straight 표시 링크. | 중심선 연결만 허용된 경우 offset 선을 거절. 셀 사이 연결 존재만으로 선분 임의 연결 금지. |
| L-05 | 대각선 이웃: 두 orthogonal side cell 중 하나 blocked/없는 tile/미해독/물/extra floor. 정확한 corner 및 ±epsilon, 음수 세계 좌표의 셀 경계. | 원작 dryCell·대각선 방향 계약을 그대로 적용. corner cut 및 floor/truncate 오류 금지. 셀 인접성은 world distance만으로 추정하지 않음. |
| L-06 | dry→water, water→dry, water→water, 같은 셀의 water, 건조 cover/underground 전환. | 단일 dry surface 전용 대체라면 물과 범위 밖 지형은 명시 거절하고 정상 원래 경로 탐색을 유지. water=true 등으로 검사를 느슨하게 만들어 통과시키지 않음. |
| L-07 | 타일 경계 양쪽의 인접 셀, 지도 외곽·누락 타일·다른 map/instance, 시작만 decoded/끝만 decoded, 초기 cold와 warm 상태. | 범위 밖은 거절. 필요한 자료를 정상 budget 내 decode 후 같은 결과를 내거나 명시적 pending/미지원으로 분리. cache 유무로 unsafe 성공이 달라지지 않음. |
| L-08 | 목표 `(wk,wn)`과 다른 node를 돌려주는 합성 toward, `nil,false`, `nil,true,time`, 오류, 0번 cluster/node 반환. | 정확한 목표 쌍만 수용. bare/다른 층·예외를 성공으로 바꾸지 않음. Lua 숫자 0을 없는 값으로 취급하지 않음. |
| L-09 | 같은/이웃 셀 상한의 바로 안/밖, 대각선 포함 여부, 2셀 이상 및 긴 경로의 한 끝만 실패. | 적용 범위를 코드와 시험에 고정. 임의 거리까지 확대 금지. 경로 전체 대체인지 한 끝 connector 대체인지 명시하고, 후자는 refined 시작/끝 node에 정확히 접속. |
| L-10 | HPA `offmesh`에 대한 직접 연결 성공 대조와 HPA의 `terrain-link` 실패·nodata·예외·취소·전투·stale callback 변형. | 이 대체가 처리할 실패 단계를 명시. 다른 실패를 catch-all 직선으로 숨기지 않음. 기존 terrain-link 차이의 원인을 별도로 남김. serial/revision·취소·전투 정책 유지. |
| L-11 | 직접 연결 성공의 반환 points·cost·map·z를 모델에 변환, 고도 차·동일 XY 중복, 끝점 fractional 좌표. | endpoint를 이동/스냅한 경우 공개하고 허용오차 검증. cost는 실제 toward 비용의 의미로 기록. 2D 변환 후 empty/퇴화 선·가짜 ETA가 생기지 않음. 엔진 증명과 표시 geometry를 연결. |
| L-12 | 원작 baseline과 strict를 각각 먼저 실행하고 순서를 역전, fresh/cold/warm 반복, 동일 seed. | mutable Nav와 decoded/cache 상태가 두 엔진 사이에서 공유되지 않음을 확인. 원작 예외 문자열/stack·소스 hash를 보존. baseline exception은 제품 경로 없음이나 PASS로 집계하지 않음. |

허용 가능한 설계의 핵심은 지역 이름 예외가 아니라 **범위가 고정된 실제 endpoint 선분의 directed 표면 증명**이다. 함수 이름이나 `cost=0`만으로 설계 합격을 미리 선언하지 않는다. `sightOnly`의 보수적 거절로 실제 가능한 경로를 놓치는 경우와 검증 없이 성공시키는 경우를 별도 집계한다. 이 추가 기록은 설계 검토이며 새 구현의 테스트 실행·승인 또는 최종 PASS가 아니다.

## 후속 설계 검토 2 — 복층 local walk 및 bounded fine-grid fallback

2026-12-06 두 번째 갱신 요청에 따른 추가 기준이다. 구현자는 원본 PathGrid를 다시 무수정으로 유지하고, dry sight 실패 시 주변 1셀·최대256노드 local walk를 추가했으며, 별도로 실패 시 bounded fine-grid A*를 기획 중이라고 알렸다. 원본 baseline과 현재 엔진의 Nav 격리 후 9지역54건에서 baseline 예외0이라는 수치는 **구현자 보고이며 아직 독립 재실행하지 않았다**. 이번 판정 갱신은 없다.

### 읽은 현재 구현의 범위와 확인할 차이

이번에 읽은 `Core/TerrainPath.lua` SHA256은 `7d4a65cfd85be7402773007cc499aebe751d977989e14da0d68bc66ac2d78ef9`다. 작업 중 파일이므로 최종 구현을 대표하지 않는다. `tools/build.cjs`의 localStart 주입은 `CheckedLocalPath`를 **HPA 실패 후가 아니라 snap/HPA 탐색 전에** 호출한다. 이 local 경로와 제안한 실패 후 global fallback은 발동 조건을 별도로 기록해야 한다.

현재 local queue는 FIFO·seen 최초 방문·첫 goal 반환이며 도로 가중치가 없다. 이는 안전한 연결 찾기와 최저 비용 도로 우선 선택을 구분해야 하는 이유다. 비용 있는 walk 링크가 포함되므로 BFS의 최단 hop은 최저 비용 경로가 아니다. 정당한 도보 연결인지와 별개로, 이것을 도로 우선 최적 경로라고 주장하려면 비용 oracle 또는 범위가 명시된 품질 기준이 필요하다. 아직 이 차이의 사용자 영향이나 새 시험의 합격 여부를 판정하지 않았다.

원작 `PathGrid.neighbours`(2071-2207행)에서 outW는 WALK 비트이며 물 여부가 아니다. `water=false`는 dry clearance 및 물 표면 거절에 관여한다. `cost>0, outW=true`와 `cost>0, outW=false`를 별도 fixture로 검사해야 한다. centre-only 링크는 centre→centre의 실제 선분을 유지하고 임의 offset chord로 바꾸면 안 된다. 이전 표 L-02/L-06의 단일 dry sight 거절 기준은 **직접 chord 경로에 대한 기준**이다. 검증된 원작 연결을 따라 중간 centre 점을 보존하는 복층 경로까지 무조건 금지한다는 뜻은 아니다.

### 추가 필수 시험

| 번호 | 입력·상황 | 요구 결과/확인할 계약 |
|---|---|---|
| G-01 | 같은 셀 내 floor→floor, floor→base, base→floor의 cost0·WALK 비용 링크 각각. 역방향 링크 없음, 두 번의 층 전이가 필요한 경로. | 실제 방향의 노드/층 전이를 그대로 보존. XY가 같아도 노드 ID를 합치지 않음. 전이점 제거 후 임의 chord로 바꾸지 않음. |
| G-02 | cost>0 WALK=true와 WALK=false를 같은 좌표/고도에 배치. FREE 비트와 WALK 비트를 독립 변화. | FREE 또는 고도차만으로 도보를 승인하지 않음. 도보 허용 정책을 원본 비트/지형 계약에 연결. 금지 drop/teleport를 제외. |
| G-03 | fractional endpoint→centre는 거절되지만 centre→centre는 통과하는 좁은 링크, 그 역방향 및 goal centre→fractional 거절. | 이웃 탐색 성공만으로 endpoint connector 거절을 덮어쓰지 않음. goal connector는 실제 진행 방향으로 검증. |
| G-04 | 같은 목표로 가는 짧은 고비용 WALK 경로와 긴 저비용 경로, 도로 경로와 지름길의 길이비 1.5 전후. | 도로 선호 가중 비용과 보고할 실제 비용을 분리. local FIFO를 유지한다면 비용 최적성 주장을 제한하고 허용 품질을 명시. global A*는 작은 독립 Dijkstra oracle과 비용/경로 유효성을 비교. |
| G-05 | 명시 링크 비용이 XY 거리보다 작은 하강, 동일 XY의 0비용 전이, 저비용 링크가 목표 반대쪽에 있는 그래프. | Euclidean heuristic의 admissibility/consistency를 증명하거나 0 heuristic 등을 사용. 목표 최초 발견만으로 종료하지 않음. 더 싼 경로 발견 시 g/parent 갱신·필요한 재개방을 검증. |
| G-06 | 비대칭 비용·물 진입/이탈·waterWalking ON/OFF·road preference ON/OFF. | 원작 비용은 destination surface·명시 override 의미와 일치. dry local 정책과 water 지원 global 정책을 분리. 금지 물 통과를 water=true로 무조건 허용하지 않음. 비용 단위가 거리/초/가중치 중 무엇인지 고정. |
| G-07 | 같은 `(cluster,node)` 재방문, 서로 다른 층·map·cluster의 유사 ID, zero-cost cycle, 여러 start/goal 후보. | 충돌 없는 identity, 부모 cycle 없음, floor node 보존. FIFO seen 및 A* closed를 혼동하지 않음. start 후보 중 최저 hop을 임의의 최저 비용으로 취급하지 않음. |
| G-08 | local 256, global expanded8192/discovered32768 경계의 바로 전·정확한 한계·바로 다음, goal이 마지막 노드인 경우. | 무엇을 expanded/discovered로 세는지 고정하고 메모리 할당 전 한계 적용. 중복 heap entry/pop은 구분. 한계 초과는 `searchlimit`로 보고하며 unreachable/통과로 재분류하지 않음. |
| G-09 | global 실패가 실제 disconnected인 작은 그래프와 경로가 있지만 한계 초과인 그래프, 매우 긴 얇은 corridor. | 탐색 소진의 unreachable과 resource limit를 구분. 발견한 일부 경로/직선으로 성공 처리하지 않음. 8192점 경로 한도는 expansion 한도와 별도로 검사. |
| G-10 | 주변1셀 경계 밖으로 잠깐 나갔다 돌아와야 하는 local 경로, tile/map 경계·음수 world 좌표, 다층 node가 많은 local 셀. | local 한계를 넘는 우회를 몰래 허용하지 않음. 실패 후 global로 넘어가는 정책·원인 보존. local256 처리 한도와 enqueue/seen 총량을 구분. |
| G-11 | yield 직전/직후의 취소·새 목표·수동 편집·죽음/부활·전투 진입/해제, 탐색 실패 후 늦은 성공/예외. | 최종 callback까지 serial/revision 확인. 취소 즉시 재개 불필요한 상태와 메모리를 해제하고 stale 결과·실패를 전달하지 않음. per-step yield가 실제 scheduler budget과 연결되는지 측정. |
| G-12 | decode가 유발되는 최초 접근, cacheKB 초과·tile eviction 후 이전 frontier 확장, 여러 job/idle floor 관측이 교차. | Lua 배열 참조를 yield 전후로 무조건 신뢰하지 않음. 재조회 후 동일 노드의 데이터와 directed link를 확인. cold/warm/interleaved에서 결과가 일치하고 예외 없음. |
| G-13 | 부모 복원 중 긴 경로, 출력 점수 상한, 3D 수직 전이의 2D Convert·RouteModel·최근접 안내. | endpoint와 각 edge 증명을 출력 geometry에 연결. 복원/변환도 취소·예산 고려. 수직점 제거의 의미를 문서화하고 안내가 잘못된 층으로 건너뛰는 범위를 평가. |
| G-14 | HPA 성공, endpoint offmesh, terrain-link의 missing-directed-edge/nonwalking-link, nodata, decode exception, cancelled. | fallback 발동 이유를 실행별 기록. 오류·취소·자료 없음까지 catch-all 재탐색하지 않음. HPA 실패 원인과 fallback 성공/실패 원인을 함께 보존. |
| G-15 | 여러 요청에서 각각 다른 terrain 실패를 낸 뒤 교차 callback, 성공 후 다음 실패. | 전역 `lastTerrainFailure`만을 job의 실패 근거로 사용하지 않음. job별 원인·단계가 해당 요청과 연결되고 성공/새 요청에 이전 진단이 섞이지 않음. |
| G-16 | baseline isolated/strict/local/global을 각각 fresh/cold/warm에서 실행, 실행 순서 역전, 구조 검증과 경로 검증의 독립 oracle. | 같은 Nav·원본 neighbours를 재호출한 것만으로 독립 물리 검증이라 부르지 않음. oracle 간 공유 가정·예외0의 분모를 명시. 증명 가능한 edge 안전성과 실제 클라이언트 통행성을 구분. |

성능 증거에는 HPA→실패→fallback을 합친 전체 요청 지연·최대 slice·decode·메모리·취소 지연을 포함해야 한다. local search 본문의 `neighbours` 반복은 자동으로 `Grid.tick()`을 보장하지 않으므로, 단지 256노드 제한이 있다는 이유만으로 프레임 예산 합격으로 처리하지 않는다. 최종 `searchlimit`의 사용자 표시와 자동 무한 재시도 방지도 함께 확인한다.

이 추가 항목은 새 탐색기를 금지하거나 승인하는 판정이 아니다. 원본 Nav/이웃을 사용하더라도 탐색 범위·비용·휴리스틱·취소·표시 변환은 새 코드의 검증 대상이며, 최종 소스 hash와 재현 결과를 받은 뒤 독립적으로 판단한다.

## 후속 위험 우선 검토 — F-07 / 높음 / dry clearance 거절이 fallback 성공으로 전환

2026-12-06 세 번째 진행 공유 후 현재 fallback의 검증 없는 성공 가능성을 우선 점검했다. 전체300건 PASS275·양쪽 미도달14·차이11, native/Fengari 교차검증 및 Dijkstra50건 등의 숫자는 **구현자 보고이며 여기서 재실행한 결과가 아니다**. 이번 독립 실행은 아래 한 반례다. 최종 판정 요청은 없으며 초기 FAIL을 유지한다.

확인 소스 SHA256:

- `Core/GridFallback.lua`: `12e1a3793347ee3bfbd8368f3798bbe479f38c2bf42419c88b221faa67a60891` (관찰 전·후 동일).
- `Vendor/SPFWalking/Routing/PathGrid.lua`: `5c64391ed5960af3361cfbcd7400b948d66ac73fe0801009bb6a8b48b021e678`.

### 결함과 근거

fallback의 이웃 확장은 `Grid.neighbours(...,true,...,nil,walk)`로 물/비건조 연결을 허용한다. 이후 `cost==0 or walk or shortDrop`만 확인하고 반환 centre 점들을 그대로 선으로 연결한다. 원작 `PathGrid.lua`의 `dryBlocked`(2047행) 및 format4 neighbours(2084-2100행 부근)는 `water=true`이면 dry clearance 거절을 우회한다. **양 끝 표면이 모두 dry여도** 이 차이가 발생한다. 물 비용 배율 계산은 이 선분의 clearance 재검증을 대신하지 않는다.

따라서 endpoint fractional→centre가 각각 통과하더라도, 그 사이의 centre→centre 선분이 dry `toward`에서 거절되는 경로를 성공 반환할 수 있다. 물을 통한 실제 우회가 가능한 링크인지, 표시한 직선이 검증되었는지는 별개다. 이 재현은 원작 clearance 계약을 따르지 않는 성공을 증명하며 실제 특정 게임 지형에서 벽을 뚫었다는 관찰은 아니다.

`tests/audit-fallback.lua`의 synthetic neighbours는 water 인자를 사용하지 않으며 authored cardinal 연결만 제공하므로 이 반례를 검출하지 못한다. 같은 mock 위의 Dijkstra 비용 일치는 dry clearance 준수의 증거가 아니다.

### 독립 재현

기존 시험·생산 소스를 수정하지 않고 scratch Lua를 Fengari에서 실행했다. 실제 원작 PathGrid를 로드하고, 이미 해독된 format4 형태의 2×2 synthetic grid에서 +x 이동 비트와 같은 방향의 dry clearance 금지 비트를 함께 설정했다. `State`와 `Hold`만 fixture로 연결했으며 **neighbours·toward는 원작 함수 그대로**다. 기본 전역 API가 필요하지 않은 실행이다.

작업 디렉터리 `addons/TrailCanvas`, 명령 `node ../../node_modules/fengari-node-cli/src/lua-cli.js <scratch.lua>`. 아래 코드로 재현 가능하다.

```lua
local E={}
assert(loadfile('addon/TrailCanvas/Vendor/SPFWalking/Routing/PathGrid.lua'))('Audit',E)
local G=E.PathGrid
local st={map=0,C=2,ny=1,x0=0,y0=0,cs=1,GX=2,GY=2,fmt=4,swim=3,
 val={[0]={1,1,1,1}},z={[0]={0,0,0,0}},at={[0]={}},used={},
 moves={[0]={1,0,0,0}},links={[0]={clearance={[0]=1}}}}
G.State=function()return st end
G.Hold=function()end
local ks,ns,costs,w={},{},{},{}
local dry=G.neighbours(st,0,0,0,0,1,0,false,ks,ns,costs,nil,w)
local permissive=G.neighbours(st,0,0,0,0,1,0,true,ks,ns,costs,nil,w)
print('original neighbours: dry='..dry..' permissive='..permissive)
assert(dry==0 and permissive==1)
local reached=G.toward(st,{swim=3},0,0,.5,.5,1.5,.5,
 false,nil,nil,true,0,2,true)
print('original dry toward reached='..tostring(reached))
assert(reached==nil)
assert(loadfile('addon/TrailCanvas/Core/GridFallback.lua'))('Audit',E)
local points,cost=E.CheckedGridPath(0,{x=.5,y=.5,z=0},
 {x=1.5,y=.5,z=0},false,{roads=false},{})
print('fallback points='..tostring(points and #points)..' cost='..tostring(cost))
assert(points and #points==4 and cost==1)
print('REPRODUCED: dry clearance refusal becomes fallback success')
```

종료 코드 0, 예외 없음. 관찰 출력(영어 원문):

```text
original neighbours: dry=0 permissive=1
original dry toward reached=nil
fallback points=4 cost=1.0
REPRODUCED: dry clearance refusal becomes fallback success
```

위 assert의 성공은 결함 재현 성공이며 제품 합격이 아니다. 출력 경로는 두 중복 endpoint/centre를 포함한 4점이며, 최종 XY 중복 제거 후에도 거절되어야 할 centre 간 선분은 남는다.

### 수정 수용 기준

1. 원작 이웃의 도달 가능성만 아니라 **실제로 표시·안내하는 각 선분의 표면/방향/clearance 정책**까지 확인한다. 비용 정규화나 원작이 연결했다는 사실만으로 dry 선분을 승인하지 않는다.
2. 양 끝이 dry이나 clearanceWet/clearancePlanes/clearance의 해당 방향 비트가 설정된 사례, centre-only 허용·off-centre 거절 사례, 실제 water 진입/이탈을 분리한다. 각 표현 형식에서 직접 원작 함수로 양성·음성 대조를 둔다.
3. 수영을 허용한다면 실제 검증된 수영 geometry와 비용을 제공하거나 해당 미검증 선분을 거절한다. wet/dry라는 변수 이름만으로 WALK 비트나 clearance 의미를 혼동하지 않는다.
4. 같은 `neighbours(...,true)` 정책을 쓰는 기존 `TerrainPath.Grid.smooth`에도 같은 유형의 거절을 재검사한다. 이번 독립 실행은 GridFallback의 재현이며 기존 smooth까지 동작 재현한 것은 아니다.
5. 성공한 전 지역 표본도 이 edge-level 검사로 다시 검증하고 이전/수정 후 hash·결과를 구분한다. 실제 Nav에서 이 패턴이 발견되지 않아도 합성 계약 반례를 수정하거나 정당한 예외 계약과 증거를 명시해야 한다.

별도 검토 위험: 현재 WALK 링크는 원작 주석에서 모퉁이를 도는 dry walk로 설명된다(`PathGrid.lua:261`). WALK를 허용한 centre 간 선분의 기하가 어디까지 원작이 보증하는지 확인해야 한다. 이 주석만으로 WALK 전체를 unsafe라 단정하지는 않지만, 원작 비용과 XY 거리의 차이를 `max`로 정규화하는 것은 선분의 실제 통행 증명이 아니다. 새 점수는 원작 비용과 다르다는 고지는 적절하며, 그 점수에서의 heuristic 하한과 선분 안전성은 별도로 검증해야 한다.

## 후속 독립 재확인 — F-07 수정 및 스톰윈드 성공 oracle

2026-12-06 네 번째 진행 공유 후 재검토했다. 구현자가 메시지에서 부른 dry-clearance 문제는 이 문서의 **F-07**이다(F-03은 초기 지역 커버리지 공백 번호다). 최종 판정 요청은 아니므로 전체 판정은 유지한다.

### F-07의 기존 반례: 수정 확인, 전체 안전성 판정은 대기

다음 소스를 관찰한 전·후 해시가 동일했다.

| 입력 | SHA256 |
|---|---|
| `Core/GridFallback.lua` | `dfa4bb1c2a7bc8d83527d2ff1ebd8595c75b7feaad0e93dc36ce787331679da5` |
| `Core/TerrainPath.lua` | `fbc380e86298af8f4858494466412ca8366b4f7236bceb95684c14b39aa0f2ee` |
| `tests/audit-clearance.lua` | `cdb5b67cd247bd5b47698faac0ec9f38e54f1bd08306bb38ccecb13769fdda12` |
| 현재 `Core/Main.lua` | `6a8fabd0ba1848a3ba3bed79f0ae81abca9dcee05f32df78f272320859966035` |

`node ../../node_modules/fengari-node-cli/src/lua-cli.js tests/audit-clearance.lua`를 독립 실행해 예외 없이 `CLEARANCE RESULT: 9 tests passed`를 확인했다. 원작 table/Wet/planes의 음성·양성, 실제 wet 비용, centre-only detour, 역방향 거절 사례다.

이전 F-07 scratch도 현행 의존성인 TerrainPath를 먼저 로드하도록 바꾸고, 성공 기대 assert를 `not points and reason=='unreachable'`로 바꿔 독립 재실행했다. 원작 `dry=0 permissive=1`, dry toward=nil은 그대로였고 수정 fallback 출력은 `points=nil cost=unreachable`이었다. **이 고정 반례의 수정은 확인했다.** 모든 지역·모든 edge·모든 물 geometry의 안전성을 이 9건으로 합격 처리하지 않는다.

### 스톰윈드 gate→cathedral: 과거 성공 자체가 dry 선분 검증의 합격 oracle은 아님

고정 요청은 map0, from `(-9077.7,425.4,z 미지정)` → to `(-8520,800,z 미지정)`다. 현재 Nav를 별도 복제해 원본 PathCeiling/PathGrid/Path를 로드한 baseline `FindSync`와 **원본 toward**로 선분을 재검사했다. NativeClock/Node zlib를 제공하는 기존 `tools/test-routing.cjs <scratch.lua>` 호스트에서 실행했다. 이 독립 실행은 Fengari이며 새 Python/Lupa 호스트의 실행 검증을 대신하지 않는다.

검사 방법: 각 endpoint의 알려진 z에 대해 원작 `standing`과 gap<=10으로 표면을 얻고, unknown z이면 해당 셀의 표면 후보를 열거한다. 각 수평 선분을 `(a→b)`의 실제 방향으로 원작 `toward`에 전달하고 목표 cluster/node가 모두 일치할 때만 인정한다. water는 양 끝 실제 표면 중 하나가 val2일 때만 true로 선택했다. 실패 선분에는 water=true 검사를 별도로 수행했다. 이것은 원작 Nav 계약 검사이며 실클라이언트 물리 충돌 검사가 아니다.

관찰 결과:

- 원작 baseline: **62점 / 비용798.73068191524**. 수평 선분 중 **22개가 위 정책으로 거절**, 같은 22개 모두 permissive water=true에서 통과했다. 즉 거절 선분의 양 끝 표면은 dry다.
- 첫 실패는 baseline segment12: `(-8959.203980,537.313433,z96)` → `(-8959.203980,545.273632,z95)`다. 반환 경로가 있다는 사실만으로 해당 dry 선분이 검증되지는 않는다.
- 초기 beta.19 adapter/빌드 소스(HEAD의 TerrainPath, QuestieBridge, src/Main, build.cjs)를 읽기 전용으로 가져오고 출력만 scratch로 돌려 재구성한 엔진에서는 **67점 / 같은 비용**, 같은 종류의 dry 거절 **22개**를 관찰했다. 첫 실패는 segment17의 위 좌표다. 재구성 번들 hash는 `37f5b5a953fae26f6b9a0432fdb3391585312540783987fb095deb5f210ee32b`이며, 초기 실제 번들 `4fd798d9…`와 byte-identical하지 않다. 일부 기타 모듈은 작업본에서 읽었으므로 이것을 초기 전체 배포본의 동일 바이트 재실행으로 주장하지 않는다. 엔진/adapter 재구성과 원작 baseline의 결과를 보조 근거로 구분한다.

독립 판단: **기존 “67점 경로가 나왔으므로 안전한 성공을 계속 요구한다”는 oracle은 유지할 수 없다.** 원작 baseline에도 dry clearance 거절 선분이 포함된다. 다만 이 사실은 도시 사이에 안전한 대안 도보가 없음을 증명하지 않고, 새 `searchlimit`이 기능 회귀가 아니라는 증명도 아니다. 새 결과는 안전 검사 강화로 이전 성공을 거절한 사실과, 운영 예산 내 대안을 못 찾은 기능 제한을 함께 기록해야 한다.

시험 갱신 시 과거 성공 사례와 좌표를 삭제하지 말고, 초기 반환 선분의 dry 거절 재현을 별도 음성 회귀로 고정한다. 현재 정책/고정 한도에서 `searchlimit`을 기대하는 사례는 정확한 사유·tcFailure·tcFallback 한도 근거를 검사하고 **안전한 도시 경로 생성 성공 사례 수와 분리**한다. 같은 도시의 안전 검증을 통과하는 양성 경로도 유지한다. “성공 또는 실패 아무거나 PASS”로 바꾸면 F-02와 같은 약한 기준이 되므로 허용하지 않는다.

### 추가 감사 기준 — 수직 전이는 개수만 세어 안전 합격으로 간주하지 않음

현재 `tests/audit-region.lua`의 `validatePolyline`은 XY 거리<0.01인 구간에서 z 차이가 있으면 vertical count만 올리고 실제 링크를 검사하지 않는다. 따라서 `geometryOK=true`는 현재 **검사한 수평 선분에 대한 결과**이며 모든 3D 전이의 검증을 뜻하지 않는다. 수직 구간에는 해당 층 노드 사이의 directed edge·비용/WALK/짧은 하강 정책을 별도로 검사하거나 `verticalTransitionsUnverified`로 명시해야 한다. 각 수평 구간의 양성 판정이 중간 정점에서 서로 다른 층을 골라도 통과하는지와, 알려진 z로 선택된 표면의 일관성도 검토한다. 이번 메시지의 “모든 horizontal segment 검사”라는 범위 표시는 정확하며 이를 “전 경로 지형 안전성 검증”으로 확대하면 안 된다.

### 현재 스톰윈드 실행 확정 및 일반 수정 방향

위 현재 번들 hash `6a8fabd0…`를 로드해 동일 gate→cathedral 요청을 `EmbeddedRouting.Path.FindSync`로 독립 실행했다. 결과는 `CURRENT points=nil reason=searchlimit`, inflate142, 종료 코드0였다. 호스트는 Fengari+Node zlib이며 `FindSync`여서 프레임 slicing/비동기 취소 성능을 측정한 것은 아니다. 이 결과는 구현자가 보고한 생산 한도32768에서의 실패와 일치한다. 구현자가 추가로 보고한 offline expanded262144/discovered524288에서도 한도 초과라는 결과는 아직 독립 실행하지 않았다.

최신 전체50지역300건 `PASS247 / DIVERGENCE41 / OBSERVED_UNREACHABLE12`, geometry/order ERROR0도 **구현자 보고**다. 이전 candidate275/11과 입력 oracle·clearance 정책이 달라 단순 증감으로 수정 품질을 판정하지 않는다. 41건은 각각 baseline geometry 위반 여부, 새 안전 경로의 유무, searchlimit/실제 graph 소진, endpoint 제약을 분해해야 한다. 수평 검사 오류0이 기존 경로 기능 회귀0이나 전체3D 안전성 PASS라는 뜻은 아니다.

요청된 일반 수정 방향은 다음과 같다.

1. **abstract 연결과 그리기 선분을 구분한 채 오류 edge를 국소 복구한다.** 실패한 dry edge의 위치/층/방향/clearance/WALK를 고정하고, 주변의 실제 원작 directed edge로 대체되는 짧은 centre 경로가 존재하는지 먼저 확인한다. 그 경로의 모든 수평 선분·수직 전이·양 끝 connector를 검증한 뒤 전체 원래 경로에 접속한다. 수정된 abstract edge를 이용할 수 없으면 제외하고 다른 corridor를 탐색한다. 도시 전체를 더 크게 flood하는 것보다 실패 위치와 대안 유무를 설명하기 쉽다. 이것은 설계 제안이며 해당 대안이 현재 자료에 있다는 증명은 아니다.
2. **clearance 거절을 곧 벽이라고 해석하지 않는다.** 원작 주석이 보증하는 것은 straight dry segment의 부재 및 centre-only 제한 등이다. 실제 중간 수면, 건물 모퉁이, 세부 navmesh 우회 중 어느 이유인지 현재 비트만으로 모두 구분된다고 주장하면 안 된다. 양 끝이 dry라는 사실은 중간도 dry라는 증명도, `water=true`로 연결된 선분이 실제 충돌 없이 통과한다는 증명도 아니다. mixed-water 경로를 지원하려면 그 선분/우회의 실제 검증 계약과 geometry·비용을 별도로 확보한다.
3. **WALK 가격은 우회 geometry를 대신하지 않는다.** 원본 baked 링크가 모퉁이를 돌아 연결한다는 정보와 그 우회의 상세 점열이 같은 것은 아니다. coarse 8yd 자료에 검증 가능한 대체 centre 경로가 없으면, 검증된 더 세밀한 corridor/우회 점열을 제공하는 원작 자료·API를 사용할 수 있는지 조사한다. 그런 자료 없이 임의 중간점·높이를 만들어 chord를 통과시키는 것은 제안하지 않는다. 같은 셀 안에서 toward가 loop 없이 통과하는 점을 이용한 임의 subcell 우회도 추가 지형 증명이 되지 않는다.
4. **안전한 경로 존재와 탐색 예산 실패를 분리한다.** 제한된 진단 실행에서 safe directed graph의 실제 연결 component/목표 도달 여부를 조사하고, 있으면 corridor 지향 탐색·cache·휴리스틱 개선을 검토한다. 없으면 “안전 경로 미확인/현행 자료 표현의 한계”로 남긴다. 예산 확대만으로 경로 부재나 자료 부족이 해결된다고 가정하지 않는다. 기획 중 국소 repair도 원래 dry clearance를 우회하는 규칙을 넣어서는 안 된다.
5. **기존 성공 계약의 변경을 명시한다.** 이전 스톰윈드 성공은 source-level dry geometry 검사로 유효성이 부정되는 선분을 포함하지만, 사용자 관점에서는 여전히 도시 경로 생성이 제한된 상태다. 이를 안전 거절 회귀 시험의 PASS와 기능 성공의 PASS로 동시에 세지 않는다. 해당 기능 제한을 제거했거나, 지원 범위/수용 기준의 명시적 변경으로 인정된 뒤에만 그 범위의 최종 합격을 고려한다. 현재 실패 중인 기존 assert를 그대로 둔 상태는 전체 회귀 통과가 아니다.

이번 권고와 국소 수정 확인은 최종 PASS 약속이 아니다. 생산 코드·기존 시험은 이 검토자가 수정하지 않았다.

## 판정 범위 검토 — 증거 품질 승인과 제품 NO-GO의 분리

2026-12-06 다섯 번째 진행 공유에서 구현자는 native routing 24PASS/3FAIL(gate→cathedral·장거리 칼림도어 searchlimit, 달의 숲 경로 성공이나 특정4yd 하강 포함 assert 실패), 성능8회 중 장거리2회 실패, Zephras tile boundary fixture 실패를 보고했다. **이 수치는 구현자 보고이며 이번 절에서 독립 재실행한 집계가 아니다.** 제품 NO-GO·미설치 계획도 확인했다. 최종 보고서/manifest의 심사 요청 전이므로 이번에는 판정 체계만 정한다.

### 독립 판단: 두 종류의 승인을 분리할 수 있음

실패를 빠짐없이 수집하고 원인·범위·한계를 검증할 수 있는 보고서는, 제품 시험이 실패 중이어도 **증거 품질 감사의 수용 기준**을 충족할 수 있다. 그러나 이것을 “시험 통과”, “제품 PASS”, “요청 전체 완료”로 표현하면 안 된다. 현재 사용자가 요청한 별도 판단 채팅의 통과가 어떤 범위인지 문서에서 좁혀 정의할 수는 있지만, 기능 실패를 승인된 지원 범위 변경으로 임의 간주할 수는 없다.

최종 문서 머리에는 반드시 다음 판정들을 각각 적는다.

| 판단 대상 | 승인 의미 | 현시점 상태 |
|---|---|---|
| 전 지역 시험 케이스·결과의 **증거 품질 감사** | 시험 설계/분류/원문/소스 연결이 정확하고 한계가 드러나 후속 판단에 사용할 수 있음. 시험 성공률 또는 제품 보증이 아님. | **PENDING** — 최종 보고서·manifest·원문과 독립 재실행 검토 대기. |
| **제품 기능·회귀** | 승인된 기능/안전 요구를 충족하고 필수 회귀가 통과함. | **FAIL / NO-GO** — 알려진 경로/기존 회귀 실패가 남아 있음. |
| **배포·설치** | 최종 소스/패키지와 허용 범위의 배포 기준을 충족함. | **NO-GO**, 현 검토는 설치 승인이 아님. |
| **실클라이언트·전 좌표쌍 물리 통행성** | 별도의 관찰/검증이 필요한 주장. | **미검증**, 오프라인 증거 품질 승인으로 바뀌지 않음. |

최종적으로 증거 품질이 승인되더라도 권장 문구는 “**증거 품질 감사: 승인 / 제품: FAIL·NO-GO / 실클라이언트: 미검증**”이다. 제목·요약에 단독 PASS를 쓰지 않는다. 지금 증거 품질을 미리 승인한 것은 아니다.

### 증거 품질 감사의 필수 수용 기준

1. 실행별 source/runtime/harness/fixture/한도/도구/seed 해시와 원시 로그·종료 코드·성공/실패 sentinel이 연결되고, 최종 manifest가 검토 대상과 일치해야 한다. 수정 전 결과와 수정 후 결과를 합쳐 하나의 최종 통과 수로 만들지 않는다.
2. 기존 실패 assert·재현 좌표·예외·SKIP·timeout·searchlimit·실제 unreachable·geometry 위반·oracle 불확실성을 보존한다. 실패와 정상적인 음성 시험 성공은 별도 분모로 집계한다. NO_ANCHOR·NO_DISTANT_ANCHOR도 지역 커버리지 누락으로 보존한다.
3. connected oracle 선정에서 `water=true`를 dry-aware로 바꾼 경우 이전/새 fixture ID·좌표·선정 규칙·탈락 사유를 대응시킨다. 옛 실패 입력을 단순 삭제하면 안 된다. “예전 oracle이 잘못됨”은 각 고정 사례의 원작 clearance/표면 검증 근거로 확인하며 Zephras에도 스톰윈드 결론을 추정 적용하지 않는다.
4. 모든 성공 경로의 검사 범위를 정확히 기술한다. 현재 수평 선분 검사와 수직 전이 개수 집계를 구분하고, 전체3D geometry 검증으로 과장하지 않는다. 성능 실패2회를 제외한6회만으로 성능 합격률을 보고하지 않는다.
5. pcall 집계는 첫 실패 후 나머지 결과를 얻는 데 적절하지만 **실패 후 fixture·전역·모델·timer·mock API가 복구되는지** 확인한다. 환경 오염에 따른 연쇄 실패를 독립 결함 수로 세지 않는다. 필요하면 사례별 fresh VM 또는 보장된 cleanup으로 재실행하고 primary/cascade를 구분한다.
6. `tests/routing.lua`의 현재 wrapper는 실패 수를 센 뒤 `ROUTING FAILURE`를 출력하고 error를 내며, `tools/test.cjs`는 최종 성공 sentinel·stderr·종료 상태를 검사하는 것을 소스에서 확인했다. 실제 native/Fengari 실행에서도 회귀 실패가 비정상 종료·실패 요약으로 보존되는지 최종 로그로 확인해야 한다. 파일을 실행했다는 이유만으로 그 파일의 전체 사례가 실행됐다고 집계하지 않는다.
7. 현재 `tools/test.cjs`는 routing 실패 시 즉시 종료하여 뒤의 contracts/fallback/clearance/terrain 실행을 생략한다. 종합 증거를 위해서는 별도 suite별 실행/집계가 필요하다. 이를 전체 npm test가 모든 suite를 끝까지 수집했다고 표현하지 않는다. 제품 게이트가 실패하는 것과 분석용 수집기가 계속 도는 것을 분리한다.
8. 검토자가 대표 성공·주요 실패·dry-clearance 반례·한도·층/방향·oracle 변경 사례를 골라 재실행할 수 있어야 한다. 독립 재실행의 범위/호스트 차이·불일치를 남긴다. native와 Fengari가 서로 다른 hash를 로드한 결과를 교차검증 성공으로 간주하지 않는다.

### 기존 assertion의 정당한 변경과 약화의 구분

달의 숲에서 새로 검증된 안전 대체 경로가 존재한다면 “반드시 예전4yd 하강을 포함”은 기능 요구가 아니라 과거 경로의 모양을 고정한 기준일 수 있다. 그 경우 기존 실패를 보존·설명한 뒤, real-data 회귀의 기대를 **동일 목적지까지 안전한 geometry로 연결됨**으로 수정하는 것은 합리적이다. 단, original4yd 하강 허용/역방향·5yd 경계 거절은 독립 고정 fixture로 계속 검증한다. 아직 보고된59점 경로의 전체 안전성은 이 검토자가 재실행하지 않았다.

반면 경로 생성이 요구되는 도시/장거리 사례에서 현재 `searchlimit`을 반환했다는 이유만으로 “성공 또는 searchlimit이면 PASS”로 변경하는 것은 기능 회귀의 해결이 아니다. 그 사례는 기능 실패/운영 한계로 유지하거나, 사용자가 승인한 지원 범위 변경을 별도 기록해야 한다. 스톰윈드의 과거 geometry 음성 회귀와 현재 경로 기능 제한도 별개다.

따라서 **실패한 기능을 PASS로 바꾸지 않고 종합 감사보고의 증거 품질을 승인받는 것은 가능하다.** 다만 위 조건을 만족한 최종 산출물을 실제 심사한 후의 제한된 승인이고, 사용자 요청 전체 또는 제품 배포의 통과로 대신할 수 없다. 이 문서는 현재 어떠한 최종 승인도 발급하지 않는다.

## 2026-12-07 정책 변경 — beta.21 원본 API fallback 예비 검토

적용 기준: 오늘 `addons/TrailCanvas/AGENTS.md`에 기록된 사용자 override는 checked 경로 실패 시 **원본 SPF API 결과를 원본 geometry로 사용**하도록 명시하고 이전 hard refusal 정책을 덮어쓴다. 원본 결과는 `original-fallback`, `clearanceVerified=false`로 분리하며, 양쪽 모두 경로가 없으면 가짜 직선을 만들지 않는다. 새 정책에서 원본 반환 경로의 dry clearance 거절만을 이유로 제품 실패라고 판정하지 않는다. 이는 원본 경로가 clearance 검증을 통과했다는 뜻도 아니다.

새 전체50지역300건과 최종 hash/evidence는 아직 제출 전이다. 제품/API 정책 적합성·새 증거 품질 모두 **최종 심사 대기**다. 아래 재현 F-08은 새 후보의 실제 회귀이므로 해결 또는 명시적 수용 판단이 필요하다. 구현자가 보고한 초기19/108/28 등 suite 숫자를 최종 합격으로 인정한 것은 아니다.

이전 strict-only 최종 증거 심사도 진행 중 정책이 변경되어 최종 승인을 발급하지 않았다. 당시 manifest의 isolate 도구 해시 불일치를 발견했으며, 구현자는 즉시 표식 후 의도적 종료를 추가한 isolate 결과와 새 manifest `6356c7c4af197766c8297bb8f14d2ae1d05f8a52e1bac2db11c84139dc613889`로 교체했다고 통지했다. 이 manifest의 실제 해시를 확인했다. 그 전 manifest `18bae204…`는 철회된 대상으로 구분한다. 역사 자료에 대한 source-current 일치를 새 beta.21 작업본에 억지로 요구하거나, 새 작업본의 통과 수와 합산하지 않는다.

참고로 이전 제출 자료의 전체29 artifact와 27 input을 자동 대조했을 때 최초 mismatch는 당시 변경 중인 `tools/audit-isolate.cjs` 한 항목이었다. 원문에서 50지역×6건, PASS247/차이41/양쪽 미도달12, 차이18searchlimit/23unreachable, connected100PASS, 수직전이0을 직접 재집계했다. JS 전체 의미 해독도 별도 output으로 재실행해 3map/1,740tile/7,810,860cell 및 count 일치를 확인했다. Zephras2521의6건을 Fengari로 독립 재실행했고 성공 결과를 관찰했다. 이 작업은 역사 자료에 대한 부분 재확인이지 최종 감사 승인 선언이 아니다.

### 현재 원본 fallback 코드·재실행

읽은 파일과 SHA256:

- `Core/OriginalFallback.lua`: `ab2330166bd2e21153f86c01950410895faa7de9b341ca1d58ec2ae0804b2741`.
- `Core/Recommended.lua`: `5e859dd372b1820e25fa57afcfefe98efb0278a62df9f5bfe26abdef93186048`.
- `Core/QuestieBridge.lua`: `e641fee8919124598ec7631540778394e635f422f874aa608f123fcaa6d2674a`.

`node ../../node_modules/fengari-node-cli/src/lua-cli.js tests/original-fallback.lua`를 독립 실행했다. 19건 모두 PASS, 마지막 `ORIGINAL FALLBACK RESULT: 19 tests passed`, 예외 없음. checked 성공 시 lazy 원본 초기화 없음, 실패 원인별 원본1회, 원본 좌표열/비용·snapped 결과 보존, 양쪽 경로 없음, nodata/outside/cancelled, 양 phase 취소, stale checked/중복 오류, 원본 초기화·enqueue·coroutine 오류, malformed 응답 거절을 확인하는 **합성 API 계약 시험**이다. 실제 원본 Nav 전체 경로·캐시 격리·게임 UI 검증을 뜻하지 않는다.

소스상 `GetOriginalEngine`은 별도 Nav deep copy와 무변형 PathCeiling/PathGrid/Path/PathJobs를 사용한다. `OriginalFallback.complete`는 원본 table/cost를 callback으로 그대로 전달하고 method/clearanceVerified를 별도 metadata로 표시한다. 취소는 양 scheduler job에 전달하며 `done/cancelled/phase`로 늦은 checked 응답·중복 완료를 막는다. 새 전역 증거에서 같은 입력의 원본 namespace 직접 호출과 실제 fallback 반환값을 점별 비교해야 한다.

### F-08 / 높음 / 실제 회귀: snapped fallback의 같은 목적지 반복이 편집 경로를 교체

근거: `Core/Recommended.lua`는 재계산에 `route.requestedGoal`을 사용하지만, `Core/QuestieBridge.lua:65`의 `same` 조건은 여전히 `route.points[#route.points]`와 새 입력을 비교한다. 원본 경로가 클릭에서 떨어진 위치로 snap되었으면 동일 Questie 또는 `/way` 좌표를 다시 선택해도 같은 목적지로 인식하지 못한다. `SetDestination`을 재호출하여 사용자 편집을 지울 수 있다. 반복 선택 시 편집 경로를 유지하라는 기존 계약은 오늘 fallback 허용으로 취소되지 않았다.

기존 생산/시험 파일을 수정하지 않고 다음 최소 scratch를 Fengari에서 실행했다.

```lua
local NS={ready=true,db={settings={way=true}},model={},WorldMap={},
 Guide={Draw=function()end}}
assert(loadfile('addon/TrailCanvas/Core/Geometry.lua'))('Audit',NS)
NS.Coordinates={
 Try=function(fn,...)if type(fn)=='function'then return fn(...)end end,
 Player=function()return{x=700,y=-200},1 end,
 FromMap=function()return{x=300,y=-800},1 end}
function InCombatLockdown()return false end
NS.Print=function()end;NS.Persist=function()end;NS.RouteChanged=function()end
local replaced=0
NS.SetDestination=function(p,instance,map)
 replaced=replaced+1
 NS.model.route={instance=instance,points={{x=700,y=-200},p}}
 return true
end
TomTom={RegisterCallback=function()end,UnregisterCallback=function()end,
 RemoveWaypoint=function()end,IsValidWaypoint=function()return true end}
assert(loadfile('addon/TrailCanvas/Core/QuestieBridge.lua'))('Audit',NS)
local route={origin='TomTom/way',goalLabel='same goal',instance=1,manual=true,
 requestedGoal={x=300,y=-800},
 points={{x=700,y=-200},{x=600,y=-500},{x=250,y=-790}}}
NS.model.route=route
local B=NS.QuestieBridge;assert(B.Register())
B.Added(nil,{1446,.8,.7,from='TomTom/way',title='same goal'})
B.Update()
print('replacement calls='..replaced..
 ' edited route preserved='..tostring(NS.model.route==route))
assert(replaced==1 and NS.model.route~=route)
```

관찰: `replacement calls=1 edited route preserved=false`, 종료 코드0, 예외 없음. assert는 결함 재현 성공이지 제품 합격이 아니다. 수정 수용 기준은 requestedGoal이 유효한 경우 그 목표로 반복 입력을 비교하고, **목표 endpoint를 사용자가 직접 옮겼을 때만** 새 목표로 바뀌도록 하는 것이다. Questie/way/시체 반복·목표 endpoint 편집·중간 bend 편집·Undo/Redo·저장/복원을 함께 검증한다. 같은 제목이라도 다른 목표 좌표는 정상 새 목표여야 한다.

### 새 정책 최종 검토의 추가 필수 기준

| 검증 축 | 요구 증거 |
|---|---|
| 원본 호출 경계 | checked 결과 없음/끝점 gap/예외/한도와 malformed·nodata·outside·cancelled를 분리. 각 정책상 필요한 경우에만 원본1회, 양쪽nil이면 명시 no-route. checked 실패 원인과 원본 실패 원인을 둘 다 보존. |
| 원본 결과 보존의 범위 | `E.FindRoute`/`API.PlanRoute` 반환에서 원본 points의 map/XY/z/jump/depth 및 비용을 직접 비교. 원본이 snapped한 점을 클릭 위치로 덧붙이거나 옮기지 않음. 모델/표시는 기존 XY 변환이 z/jump/depth를 버리고 XY 중복을 합치므로 **어느 단계까지 원본 그대로인지** 구분. 원본 비용은 callback에서 보존되지만 모델에는 저장하지 않는 현 구조도 문서화. 기존2D 안내의 한계를 원본 API 충실 재현으로 과장하지 않음. |
| jump·층·표시 의미 | 원본 jump/depth와 수직 전이가 모델에서 누락된 뒤 선·도착 안내가 어떻게 보이는지 검토. 새 정책은 원본 경로 사용 승인이지 외부 API가 보증하지 않는 새로운 connector 삽입 허용이 아님. 원본과 다르게 만들어진 선분이 있다면 별도 결과로 드러냄. |
| snapped 시작/목표 | 플레이어에서 먼 snapped 시작·요청점에서 먼 snapped 끝점 허용을 검증. 실제 이동 시 재시도, 가짜 출발/끝 연결 금지. `requestedGoal` 보존·재계산·반복 입력(F-08)·수동 목표 변경·도착 상태를 구분. 반환 끝점 도착을 원래 클릭 위치 도착으로 단정하지 않음. |
| 원본 namespace·가변 자료 | fresh/warm·checked가 이미 해독/evict한 뒤·실행순서 역전에서 원본 반환 geometry/cost가 원본 직접 호출과 일치. deep copy 격리·원본 vendor hash 및 주입 없는 original Path/Grid/Jobs 입증. 공유 Road/Band가 가변 상태나 patched getter를 유출하는지도 확인. |
| phase·취소·전투 | checked 중/원본 초기화 전후/원본 decode/refine/완료 직전의 취소, 새 목표·편집·삭제·부활·대륙 변경, 전투 진입/해제. 두 scheduler와 callback의 취소·단일 완료를 실제 비동기 Nav 실행에서도 검증. |
| 원본 초기화 성능 | lazy `Geometry.Copy` 및 원본 모듈 초기화는 pcall 내부 동기 작업이고 yield하지 않음. 첫 fallback 초기화 지연·메모리 peak를 sliced 탐색 시간과 별도 계측. 두 scheduler 및 strict floor idle 작업이 같은 frame에서 합쳐지는 비용도 관찰. |
| 출처와 합격 분류 | checked/local/grid 성공과 original-fallback 성공, 양쪽 no-route·invalid/error/cancelled를 별도 분모로 기록. 원본 success를 clearanceVerified PASS로 집계하지 않음. UI의 “원본 경로” 고지와 metadata가 Undo/Redo·저장/복원에도 일관되는지 확인. |
| 과거 회귀 기준 변경 | 스톰윈드/장거리/Zephras 등은 원본 fallback을 허용하는 사용자 승인에 따른 **public pipeline** 기대 변경이라고 명시. checked-only 실패와 과거 safety 반례는 역사/하위계층 검사로 보존. 달의 숲 특정4yd 모양 요구와 목적지 도달·출처 요구를 구분. |
| 최종 hash/evidence | 새 `wiki/qa-fallback` Report·manifest·전체50×6·원문 종료코드·새 API/UI 시험을 동일 runtime과 연결. 기존 qa-audit의 FAIL을 새 데이터로 덮거나 이전 승인을 가정하지 않음. 최종 독립 재검토 전 설치하지 않는 오늘 AGENTS 기준을 유지. |

새 사용자 정책을 수용하며 원본 fallback 자체를 결함으로 취급하지 않는다. 다만 현재 발견된 F-08과 위 경계·보존·출처 검증은 새 정책에서도 필요하다. 이번은 예비 구현 위험 검토이며 최종 제품 PASS·증거 감사 승인·설치 승인 중 어느 것도 발급하지 않는다.

### 2026-12-07 F-08 고정 반례 수정 재확인

구현자가 QuestieBridge의 반복 비교를 `route.requestedGoal or route.points[#route.points]`로 변경했다. 관찰한 `Core/QuestieBridge.lua` SHA256은 `ec1f9d9a7dae91a3f9f27c17c3f331378aeff3875a09f3e4f0e97db39807d292`다.

위 F-08 독립 scratch를 동일 입력으로 재실행하고 기대를 `replaced==0 and NS.model.route==route`로 바꿨다. 관찰은 `replacement calls=0 edited route preserved=true`, 종료 코드0·예외 없음이었다. **F-08의 이 고정 반례 수정은 확인했다.** 새 `tests/run.lua`에는 Questie/way 두 출처의 snapped+manual 반복 입력 사례가 추가된 것을 읽었다. 이번 독립 실행은 이 원본 모듈 반례 하나이며 새 UI suite 전체 통과를 대신하지 않는다.

수정 전 runtime으로 실행 중이던 지역 자료는 중간 결과로 보존하고, 최종 전 지역·통합 증거는 이 변경을 포함한 새 runtime hash로 다시 연결해야 한다. 제품·증거 품질·설치의 최종 판정 대기 상태는 유지한다.

### 2026-12-07 원본 점 속성·jump 안내 변경 검토

구현자는 모델에 z/jump/depth 및 routingCost를 보존하고, jump 출발 edge를 지도·미니맵·선 hit 검사에서 제외하며, 최근접 투영/앞보기를 jump 출발에서 멈추도록 변경했다. 이는 원본의 명시 nonwalking-gap 표시를 보존하는 정책이며 일반 bend를 필수 경유점으로 바꾸는 것으로 해석하지 않는다. 원본의 같은 XY 다층을 유지해도 현재 층을 2D로 식별할 수 있다는 증거는 아니다.

관찰한 `Core/Geometry.lua` SHA256은 `ad1860048c1953fc56d0e8a782d6b5326092ba9be3863abf17c25b2f2769a7d1`, `Core/Recommended.lua`는 `0841eb5f897730d0ee2d7ae851437becde61cc006ade0c9f9f778d0ff0a08d70`다. 원본 모듈을 로드한 scratch에서 아래 pure geometry를 독립 확인했다.

- 경로 `(0,0)→(100,0,jump=1)→(200,0)→(300,0)`, 현재 `(100,0)`에서 앞보기 목표100, `manualLink=true`, 잔여 ETA 거리nil.
- 현재 `(150,0)`의 최근접 점은150으로 gap 내부에 투영되지 않음.
- 현재 `(220,0)`에서는 segment3의 일반 선을 따라 목표가220보다 앞으로 이동하고 잔여 거리 계산이 재개됨.

모두 assert 통과, 예외 없음. 지도·미니맵 jump 제외는 소스에서 읽었으며 이번 독립 실행은 pure geometry에 한정한다. 실제 UI 렌더링을 검증한 것은 아니다.

#### F-09 / 낮음 / 보존 계약 차이: 완전히 같지 않은 XY도 모델에서 합침

현행 `Recommended.Convert`는 z/jump/depth가 같으면 XY 거리<=0.01인 점을 합친다. 따라서 “완전히 동일한 XY/z/jump/depth 중복만 합친다”는 구현자의 명시 범위와 다르다. API의 원본 callback table을 바꾸는 문제는 아니고 모델 변환 단계의 차이다. 크기가 작으므로 이 반례를 실제 통행성 결함으로 과장하지 않는다.

최소 입력/관찰:

```lua
local NS={Coordinates={},RouteModel={MAX_POINTS=8192}}
assert(loadfile('addon/TrailCanvas/Core/Geometry.lua'))('Audit',NS)
assert(loadfile('addon/TrailCanvas/Core/Recommended.lua'))('Audit',NS)
local raw={{map=1,x=0,y=0,z=1},{map=1,x=.005,y=0,z=1},
           {map=1,x=1,y=0,z=1}}
local p=assert(NS.Recommended.Convert(
 {backend='embedded',instance=1,worldPoints=raw},1))
assert(#raw==3 and #p==2 and p[2].x==1)
```

독립 실행 출력은 `original points=3 model points=2 distinct middle retained=false`였다. 문서대로 정확한 원본 순서를 유지하려면 x/y도 정확한 동일성으로 중복 판별하거나, 허용 오차 병합임을 명시하고 사용자 승인 원본 보존 범위와 일치하는지 설명해야 한다. z·jump·depth가 다른 같은 XY 점의 보존은 별도로 유지한다.

추가 최종 시험에는 jump 속성 포함 모델의 Undo/Redo·저장/불러오기·편집(출발 node 이동, 중간점 삭제/삽입, 목표 변경), map/minimap line pool의 이전 ordinary 선 잔상 제거, jump-only2점·연속jump·마지막jump·물/층 전이 조합을 포함한다. 편집 후 routingMethod/clearanceVerified/routingCost가 원본 그대로인 현재 경로의 증명처럼 표시되지 않도록, manual 편집 상태와 원본 provenance·원본 비용을 구분한다. 기존 UI suite 통과 수나 일반 기하 fuzz를 이 신규 조합의 검증으로 대신하지 않는다.

원본 fallback을 검증 경로로 오분류하지 않는 기준과 최종 증거 대기 상태는 유지한다. 이번 검토자는 제품·시험 소스를 수정하지 않았다.

### 2026-12-07 최종 고정 전 추가 점검 — F-09 수정 확인

관찰 소스 hash:

- `Core/OriginalFallback.lua`: `dc923445cf1aeb011a05ff5fb9e6676f4e4d773c9fc8641003c28db7596849bf`.
- `Core/Recommended.lua`: `e440fb221f8d57c45f43ee8aa92fe8b655e434af7245837d70570ee40770e3aa`.
- `Core/Route.lua`: `646bab20d165beed9e99010a845fafe1068f5ef74f0ed3c8855f4dac8afd3338`.

`Recommended.Convert`의 중복 조건은 이제 x/y/z/jump/depth/depthCut 각각의 정확한 동일성이다. 이전 F-09의 같은3점 입력을 재실행해 `original points=3 model points=3 distinct middle retained=true`를 확인했다. **F-09 고정 반례의 수정은 확인했다.** 기존 jump 앞보기/투영/통과 후 재개 scratch도 함께 통과했다.

모델 원본 경로를 수동 편집한 별도 scratch에서는 `routingMethod=manual-edit`, 현재 `routingCost=nil`, `sourceRoutingMethod=original-fallback`, `sourceRoutingCost=12`를 확인했다. Undo는 원본 method/cost12를 복원하고 Redo는 수동 method/현재비용nil을 복원했다. 원본 출처와 현재 편집 결과의 의미를 구분하는 방향은 적절하다.

현행 `tests/original-fallback.lua`도 독립 재실행해 `ORIGINAL FALLBACK RESULT: 19 tests passed`를 확인했다. 위 검사는 원본 모듈과 합성 계약·기하 범위다. 추가된 line pool 잔상·저장복원·원본 비동기 전투/취소 시험은 소스상 존재를 확인했으나 이번 점검에서 해당 전체 suite를 다시 실행한 것은 아니다. 초기화 동기복사 계측은 최종 원문에서 cold/warm·메모리 및 한도와 연결해 판단한다.

**이번 한정 검토에서 새 high 등급 결함을 추가로 재현하지 않았다.** 이는 새 runtime/전체300건/통합·성능 증거의 최종 심사를 대체하지 않는다. known F-08/F-09의 위 고정 반례는 수정 확인 상태이며, jump2D 층 식별 한계·원본 fallback의 clearance 미검증·두 단계 탐색 및 lazy 초기화 비용은 최종 보고서에 계속 드러내야 한다. 최종 hash 고정과 증거 제출 후에만 제품·증거 품질·설치 게이트를 별도로 판정한다.

## 2026-12-07 beta.21 고정 스냅샷 독립 판정 및 LF 재고정 대기

### 판정과 범위

| 게이트 | 현재 판정 | 의미 |
|---|---|---|
| 사용자 승인 checked→원본 API fallback의 오프라인 동작 계약 | **PASS — 아래 6840 스냅샷 한정** | 제출 원문과 독립 확인에서 checked 우선·원본1회·출처 구분·양쪽nil의 no-route·취소/편집 계약을 충족했다. 모든 입력의 경로 생성·물리 통행성 합격이 아니다. |
| 해당 스냅샷의 시험·결과 증거 품질 | **APPROVED — 로컬 고정 바이트 한정** | 아래 Report/manifest/원문과 식별 가능한 로컬 입력의 연결을 확인했다. 이후 알림의 LF 정규화·공개 checkout 재현성 게이트까지 승인한 것은 아니다. |
| 최종 설치 게이트 | **HOLD — LF 정규화 후 새 hash·재시험 대기** | 구현자가 최종 확인에서 공개 checkout과 작업본의 LF/CRLF 차이를 발견해 재고정을 요청했다. 아래 ZIP 검토는 통과했지만 **현재 설치 게이트는 열지 않는다**. |
| 실클라이언트 UI·충돌·FPS·전 좌표쌍 | **미검증** | GUI/게임 조작을 하지 않았으며 오프라인 합격으로 대체하지 않는다. |

오늘 사용자 승인 정책을 적용했다. 과거 strict-only의 dry clearance 거절이 새 정책에서 원본 결과 사용을 금지하는 근거는 아니다. 원본 결과를 clearance 검증 합격으로 바꿔 집계하는 것도 허용하지 않는다. 아래 판정은 기존 로컬 스냅샷의 검토 결과를 보존한 것이며, 재정규화한 새 runtime이나 설치에 자동 승계하지 않는다.

### 심사한 스냅샷 식별

모두 SHA256이다. 미배포 작업본이므로 commit명만으로 식별하지 않고 manifest의 파일 hash·생성 runtime을 사용했다.

| 대상 | 확인 hash |
|---|---|
| `Core/Main.lua` | `6840f81432fdda446503288ca740574bb359729996121c2101784fa8db839785` |
| `wiki/qa-fallback/Report.md` | `6300021273767887d415670621db4876d30883d62b30f71abb9145e1725745c6` |
| `wiki/qa-fallback/evidence/manifest.json` | `ad8f36876ac952d8f0e372e3891ceab163c4dda9f7499ab0ae483fe974c7e8cd` |
| `TrailCanvas-0.1.0-beta.21.zip` | `d59a60960819dd61c1522a17877599b32d6bbd01dc53f6e189fca952e9e0e261` |
| `TrailCanvas-0.1.0-beta.21-source.zip` | `a783914c8552f2472ec5da5a04ba649a7313c242343a8d61f6c558b22d6ee59c` |

추가 npm verify·정적·패키지 자료가 포함된 위 Report/manifest를 최종 대조했다. 중간 제출의 `Report 9b1b1a64… / manifest c235a1e2…`도 당시 해시 일치를 확인했으나 이번 식별 대상은 위 표다.

### manifest·재빌드·원문 대조

독립 scratch checker의 최종 오류 목록은 빈 배열이었다.

1. **입력49개·artifact28개**의 실제 파일 hash와 manifest가 모두 일치했다. suite별 source/stdout/stderr/runtime hash 및 runtimeUnchanged도 대조했다.
2. vendor **76개 파일**을 고정 manifest와 직접 비교해 모두 일치했다.
3. 현 `tools/build.cjs`의 fs.writeFileSync만 메모리 수집으로 대체해 실행했다. 생산 파일에 쓰지 않고 생성 코드 hash가 위 runtime과 같은 것을 확인했다. 이는 **현재 로컬 preferred source 바이트**의 재현이며 이후 발견된 공개 checkout LF 차이를 검증한 것은 아니다.
4. native 원문의 suite별 종료코드0·성공 sentinel·stderr를 대조했다. 이름 있는 **308개=117+29+19+26+66+9+42**다. 비용 oracle50개는66개에 포함되고, 기하 fuzz1,500회는 내부 반복이다. 지역300건에 중복 합산하지 않는다.
5. 지역 원문을 재집계해 50지역 각6건, map0=156·map1=138·map2991=6, **checked247 / ORIGINAL_FALLBACK41 / OBSERVED_UNREACHABLE12**를 확인했다. checked geometry 위반·순서 불일치·runtime 불일치는 없었다. 원본41건 모두 originalMatchesBaseline=true이고 **geometryOK=false도41건 전부에 그대로 남아 있었다**.
6. `npm-verify-fengari.txt` 전체에서 UI117·Nav29·original19·contracts26·A*66·clearance9·terrain42의 성공 sentinel 및 후속 check/public audit 도달을 확인했다. 제출 root verify exit0와 일치했다. 별도 `static-check.txt`도 포함되어 있다.
7. 실제 ZIP을 읽어 runtime105 entries, 내부 `TrailCanvas/Core/Main.lua`의 위 runtime hash, 결합 LICENSE와 vendor LICENSE를 확인했다. source ZIP에는 OriginalFallback·preferred src/Main·build tool·제3자 고지/vendor LICENSE가 있었다. 다만 이 ZIP 검토 통과는 후속 LF 재고정 요청을 넘는 설치 승인으로 사용하지 않는다.

### 독립 재실행 범위

- 최종 runtime을 로드하는 UI suite를 Fengari에서 실행했다. 로컬 설정의 AddOns 경로와 `WOW_REQUIRE_INTEGRATION=1`을 사용해 **117개·기하1,500회·runtime errors0** sentinel을 확인했다. 설치된 TomTom slash/corpse도 mock API 위에서 실행되며 실제 게임 UI 시험이 아니다.
- `tests/original-fallback.lua` **19개**를 재실행해 성공 sentinel·예외 없음을 확인했다.
- 실제 원본 엔진의 비동기 fallback을 별도 scratch로 실행했다. checked 실패만 주입하고 원본 phase는 실제 Nav/원본 scheduler를 사용했다. map0 `(-8833,628)`→`(-8768,643)`에서 **11점·비용75.818249888914**를 받았다. 원본 직접 FindSync와 비용을 정확히 비교하고 각 점의 **map/x/y/z/jump/depth/depthCut 7필드 전부 일치**, method=original-fallback·clearanceVerified=false를 확인했다. 한 대표 경로의 원본 phase 검증이며 checked 실패까지의 전체 흐름을 이 주입 시험으로 검증했다는 뜻은 아니다.
- `tools/check.cjs`를 독립 실행해 Lua5.1·TOC·bindings·media·내장 version 결과를 확인했다. runtime hash는 같았다.
- F-08 반복 목표, F-09 정밀 XY, jump 전후 기하, 수동 출처/비용·Undo/Redo는 동일한 preferred module에 대해 앞 절에서 독립 재실행했다. contracts26/A*66/clearance9도 앞선 동일 소스 독립 실행에서 통과했다. 이 모든 것을 이번에 native로 다시 실행했다고 주장하지 않는다.
- 추가 Fengari 지역1411 재실행은 LOCAL-FWD PASS 이후 역방향 사례가 오래 완료되지 않아 검토자가 프로세스를 중단했다. **추가 시도는 미완료이며 합격 근거에서 제외**했다. 제출 native worker timeout0과 혼합하지 않는다. 과거 strict-only Zephras 재실행 역시 새 정책의300건 전수 재실행이 아니다. 이번 native300건은 입력·원문·해시·분류를 독립 감사했으며 검토자가 전부 다시 실행한 것은 아니다.

### 승인 범위와 남는 한계

요구는 “checked가 실패하면 원본 결과를 출처와 함께 사용하고 둘 다 없으면 no-route, 취소와 편집을 존중”하는 것이다. 모든 입력에서 clearance 검증 경로를 만드는 요구와 다르며, 제출 구현·시험·보고서는 이를 구분한다.

지역 원본41건의 비교기는 map/XY/z/jump와 비용차<0.001을 검사한다. depth/depthCut를 포함한 모든 속성의41건별 비트 일치를 판정한 비교기는 아니다. 원본 table을 무변경 전달하는 코드, 속성 보존 시험, 이번 대표7필드·비용 정확 비교를 보조 근거로 사용했다. **원본41건의 전 속성 비트 일치를 실측했다고 표현하지 않는다.** 모델의 정확한 중복 병합과 map의route.instance 집약은 보고서에 명시되어 있다.

전체1,740tile/8,434압축 필드/7,810,860cell은 자료 검사량이지 resolved graph 전수 또는 실제 경로 수가 아니다. 양쪽 no-route12건도 실제 길 부재의 증명이 아니다. 같은XY의 다층 현재 위치 식별은 여전히2D 안내의 한계다.

native 성능8경로·취소20회, 최대 동기 초기화28.15ms·지역 slice28.73ms를 관찰값으로 남긴다. **실클라이언트3ms 프레임 예산 통과나 FPS 합격을 발급하지 않는다.** 지연·메모리·호스트 경합과 추가 Fengari 미완료를 숨기지 않는다.

### 후속 LF 정규화 요청에 따른 설치 HOLD

위 스냅샷 검토 도중 구현자가 Git LF 정규화와 일부 작업본 CRLF 차이로 공개 checkout의 source/runtime SHA가 달라질 수 있음을 통지했다. preferred Lua/CJS/test를 LF로 통일하고 evidence 원문을 `.gitattributes -text`로 고정하며, vendor76개와 독립 Review는 바꾸지 않고 native 전체·지역300·npm verify를 새 runtime으로 재실행할 예정이라고 밝혔다.

이 사유는 알고리즘 변경과 별개지만 재현 가능한 배포 소스 게이트에 직접 해당한다. 따라서 위 로컬 동작/증거 판정을 보존하되 **현재 설치 게이트는 HOLD**다. 이전에 잠깐 기록된 설치 기술 게이트 PASS 문구는 이 최신 요청으로 대체한다. 새 소스의 의미 동일성·줄바꿈 규칙·vendor 불변·공개 checkout 재빌드·새 runtime/원문/manifest/ZIP을 대조한 뒤 최종 게이트를 다시 판정한다. 소스·문서 재포장 후 ZIP 해시가 달라지면 내부 Main hash도 다시 확인해야 한다.

검토자는 설치·게임 조작·제품/시험/Report 편집을 하지 않았다. 이번 저장소 수정은 Review.md에 한정한다.

## 2026-12-07 LF 정규화 beta.21 최종 재판정 — 설치 HOLD 해제

### 최종 게이트

| 대상 | 판정 | 범위 |
|---|---|---|
| 오늘 승인된 checked→원본 fallback 정책의 오프라인 제품 동작 | **PASS** | 아래 canonical runtime 및 코드 커밋에 한정. checked가 실패하면 원본 결과를 출처와 함께 사용하고, 둘 다 없으면 no-route를 반환하는 계약이다. |
| 시험 설계·결과 분류·원문·재현성 증거 품질 | **APPROVED** | 아래 Report/manifest와 실제 파일 해시 연결을 독립 확인했다. 원본41건을 검증 경로 PASS로 바꾸지 않는다. |
| 지정 runtime의 로컬 설치 기술 게이트 | **PASS — LF HOLD 해제** | Git 원본 blob 재빌드와 canonical ZIP 내부 Main 일치를 확인했다. 이 해시의 beta.21은 기존 대상 한정·백업·설치 후 hash 검증 절차로 적용 가능한 상태다. 검토자는 설치하지 않았다. |
| 실클라이언트 UI·충돌·FPS·전 좌표쌍 물리 통행성 | **미검증** | 오프라인 판정과 분리하며 게임 조작은 수행하지 않았다. |

앞 절의 LF 재현성 HOLD는 아래 확인으로 해제한다. 과거 beta.20 strict-only FAIL은 삭제하지 않으며, 오늘 사용자 승인에 따른 public pipeline 계약 변경과 구분한다. 기존 `6840f814…` 로컬 스냅샷의 판정도 역사 기록이며 최종 설치 기준은 아래 `d1b5e8ba…`다.

### 승인 대상 식별

| 항목 | 값(SHA256 또는 commit) |
|---|---|
| 코드 커밋 | `3c8d5f25f958f69ee853e576545577f4fbfa49d3` |
| canonical `Core/Main.lua` | `d1b5e8baa56a00a2c0c0521f5565109b964dc5308df1357fe7d4305fa0fd8ced` |
| `wiki/qa-fallback/Report.md` | `27c8595e089c968cd847d6158309e1dcc8bfbd929b0c4019a6ad6157dc96308f` |
| `wiki/qa-fallback/evidence/manifest.json` | `6edf1554594056a52cfaa2ffbcd34c7b19fdff684743f1ab58233e99fcb69d81` |
| runtime ZIP | `1192ab4863c38137a3b8778018d99d7aeb585754666cea11f33520b3a7e29f5c` |
| source ZIP | `922afc054655ce5310901fd6ee1cd2cdd4e56e4dd342bbf7056dbddcdb2764d5` |

ZIP 명칭은 각각 `TrailCanvas-0.1.0-beta.21.zip`, `TrailCanvas-0.1.0-beta.21-source.zip`이다. Review/문서만 추가해 다시 포장하면 archive hash는 바뀔 수 있으나, 코드 입력 hash와 ZIP 내부 Main이 이 승인 runtime과 같음을 다시 확인해야 한다. 코드·알고리즘·시험 기준 변경은 이 판정을 자동 승계하지 않는다.

### LF 재현성 문제의 독립 확인

1. 새 manifest의 **입력49개·artifact31개**를 실제 파일과 전부 hash 대조해 오류0을 확인했다. 각 suite source/stdout/stderr/runtime 연결도 모두 일치했다. vendor **76개**의 원본 바이트도 고정 manifest와 모두 일치했다.
2. `source-commit.json`의 **39개 파일**을 검토자가 직접 `git show 3c8d5f25…:<path>`로 읽었다. 각 Git blob의 SHA256이 기록값 및 현재 파일과 모두 같았다. 제품 Core/UI/src/tests/tools의 해당 커밋 대비 diff도 빈 출력이었다. 문서의 미커밋 변경을 제품 코드 drift와 혼동하지 않았다.
3. 한 단계 더 나아가, 빌드 도구와 **모든 빌드 입력을 작업본이 아닌 해당 커밋의 Git blob에서만 읽도록** 독립 scratch를 구성했다. 파일 쓰기는 메모리 수집으로 대체했다. 재빌드 hash는 정확히 `d1b5e8ba…`였고 오류0이었다. 따라서 단순히 보고서의 normalizedTextsEqual=true를 믿은 것이 아니라 **공개 소스 바이트로 지정 runtime이 재현됨**을 확인했다.
4. `git check-attr`에서 preferred Lua의 text/eol=lf, vendor의 text unset, evidence 원문의 text unset을 확인했다. `.gitattributes`의 SHA256은 `3f10ca01cf0142be4019c55a8750f3739288920cb720428e10391173d879b2b0`이었다. vendor/evidence가 Git 텍스트 정규화 대상에서 제외되는 규칙이 적용된다.
5. `line-endings.json`은 이전6840과 새d1b5 runtime의 줄바꿈 정규화 후 텍스트 동일성을 기록한다. 검토자가 이전 전체 runtime 바이트를 별도 보관해 다시 비교한 것은 아니므로, 그 필드 자체는 제출자의 계측 기록으로 구분한다. 실제 해제 근거는 위 Git-only 재빌드·새 전체 재시험·현재 소스/원문/ZIP 연결이다.

### canonical 시험 원문과 분류 대조

새 canonical 원문에서 UI117·실제Nav29·original19·contracts26·A*66·clearance9·terrain42, 합계 **308/308**, 각 suite exit0·성공 sentinel을 확인했다. fuzz1,500회와 oracle50개는 내부 반복/하위 사례로 분모를 중복 합산하지 않았다. 성능 원문은8/8 경로·취소20/20이다.

지역도 새 runtime으로 **50지역×6=300개**가 보존되어 있고, 독립 재집계는 **checked247 / original-fallback41 / 양쪽no-route12**였다. 원본41/41 비교 일치, checked geometry 오류·순서 오류·runtime 오류는0이다. 원본41건의 geometryOK=false가 그대로 남아 있어 검증 통과로 오인시키지 않는다. map별156/138/6 입력과 각 지역6개도 확인했다. 원본 점 비교기의 필드·비용 허용오차 범위와 물리 독립 oracle이 아니라는 한계는 앞 절과 동일하다.

`verify-command.json`은 새 runtime에서 `npm run verify` exit0를 기록한다. hash로 고정된 `npm-verify-fengari.txt` 전체에 UI117·Nav29·original19·contracts26·A*66·clearance9·terrain42의 성공 sentinel과 후속 public-source audit 완료가 있음을 직접 확인했다. native 원문을 Fengari 실행으로 바꾸어 표기하지 않았다.

### 새 runtime의 대표 독립 재실행·패키지 확인

- 새 canonical 번들을 로드한 실제 원본 fallback scratch를 다시 실행했다. checked 실패만 주입하고 실제 원본 Nav/scheduler를 사용했다. 스톰윈드 `(-8833,628)`→`(-8768,643)`는11점·비용75.818249888914, 원본 직접 호출과 **비용 정확 일치 및 map/XY/z/jump/depth/depthCut 전 필드 일치**, clearanceVerified=false였다. 원문상762 slice는 이번 Fengari 호스트 관찰이며 게임 프레임 시간이 아니다.
- 정규화된 `tests/original-fallback.lua`19건도 별도로 재실행해 성공 sentinel과 예외 없음을 확인했다. 이전 source/runtime 스냅샷에서 이미 독립 재현한 F-08/F-09 수정·수동 편집·jump 계약 근거는 보존하되, 새 전체308건을 검토자가 전부 재실행했다고 주장하지 않는다. canonical 전체 결과는 원문·hash·입력·계약의 독립 대조로 심사했다.
- 새 runtime ZIP을 직접 열어 **105 entries**, 내부 Main의 SHA256=`d1b5e8ba…`, 결합 LICENSE와 vendor LICENSE를 확인했다.
- source ZIP의 **39개 입력 파일도 직접 압축 해제 스트림으로 hash 계산**해 source-commit 기록/Git blob과 전부 일치했다. source ZIP의 단순 존재만으로 대응 소스라고 판정하지 않았다.

### 유지되는 한계와 적용 조건

원본 fallback41개는 사용자 승인에 따른 원본 경로 사용이지 clearance 안전성 승인41개가 아니다. no-route12개는 실제 길 부재의 증명이 아니다. 같은XY의 다층 현재 위치 식별, 실제 충돌·렌더링·FPS, Nav의 모든 좌표쌍은 미검증이다. 동기 lazy 초기화 지연·두 엔진과 baseline을 포함한 호스트 메모리 관찰은 기존 보고서에 남아 있으며 게임 성능 합격으로 바꾸지 않는다. 이전 추가 Fengari 지역 미완료도 숨기거나 canonical native timeout으로 재분류하지 않는다.

**최종 결론: canonical beta.21의 오프라인 동작 PASS, 증거 품질 APPROVED, 지정 runtime의 로컬 설치 기술 게이트 PASS로 LF HOLD를 해제한다. 실클라이언트·전 좌표쌍 물리 통행성은 미검증으로 유지한다.**

실제 설치는 기존 허가 범위·대상 addon 폴더 한정·백업·쓰기 후 hash 검증 절차를 따른다. 검토자는 설치나 게임 조작을 수행하지 않았으며, 제품·시험·Report는 수정하지 않고 Review.md에만 판정을 남겼다.

