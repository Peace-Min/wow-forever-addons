# 전 지역·전 대륙 경로 감사 결과

검증일: 2026-12-06. 대상은 SPF1.53.2 / Nav71309를 내장한 **미배포 beta.20 후보**다. 설치본은 beta.19로 유지했다. **제품 회귀 FAIL, 배포·설치 NO-GO**다. 독립 검토자가 승인할 대상은 아래 시험·증거의 적절성과 정직한 분류이며, 제품의 전체 시험 통과와 구분한다. 최종 독립 판정은 구현자가 수정하지 않는 [Review.md](Review.md)에 있다.

## 판정과 분모

| 검증층 | 결과 | 해석 |
|---|---|---|
| 압축 자료 전체 | 3개 map, 1,740tile, 8,434압축 필드 오류0 | zlib 무결성 및 키 대응. 경로 성공률이 아님 |
| 독립 JS 의미 해독 | 7,810,860cell, 전체 base height stream / floor header 오류0 | 완전한 resolved link graph 재구현은 아님 |
| 실제 Nav 지역 표본 | 50지역 × 6 = 300건: PASS247 / DIVERGENCE41 / 양쪽 미도달12 | 모든 좌표쌍·실제 통행성의 증명이 아님 |
| 고정 connected 양성 | 100/100 PASS | 원작 dry 이웃으로 선정한 local 및 unknown-z 양성 |
| 상태·UI·설치본 연동 | 107/107 PASS | mock 및 설치된 TomTom slash/corpse 모듈 실행. 실제 UI QA 아님 |
| 기존 실제 경로 회귀 | 24PASS / 3FAIL | 실패 assert 유지. 전체 제품 NO-GO |
| 국소·층·Band 계약 | 26/26 PASS | 합성 계약·원작 Band.Measure 포함 |
| bounded A* | 66/66 PASS | 고정 경계16 + 독립 Dijkstra와 비교50. 실제 충돌 oracle 아님 |
| 원작 clearance 반례 | 9/9 PASS | 원작 neighbours/toward로 dry 음성·양성, wet, centre-only, 역방향 검사 |
| 외부 map·물·tile 경계 | 41PASS / 1FAIL | Zephras의 기존 permissive 양성 fixture가 dry 정책에서 미도달 |
| 호스트 성능 | 8회 중 경로 생성6 / 실패2, 취소20/20 | 실패2는 장거리 cold/warm searchlimit. 실패 지연도 측정 |
| 기하 fuzz | seed1201, 1,500회 PASS | 한 이름 있는 단위시험 내부 반복. 지역 표본과 합산하지 않음 |
| 실클라이언트 | 미검증 | GUI·게임 조작 금지 준수. 실제 FPS·충돌·렌더링 미검증 |

[전체 사례 표](Cases.md) · [각 입력과 결과 JSON](evidence/cases.json) · [지역 CSV](evidence/regions.csv) · [suite 종료 코드·sentinel·원문 해시](evidence/suites.json) · [소스·증거 manifest](evidence/manifest.json).

각 PASS는 **해당 assert**의 통과다. 안전한 거절을 기대하는 단위시험의 PASS를 실제 경로 생성 성공으로 세지 않는다. `DIVERGENCE`, `OBSERVED_UNREACHABLE`, `searchlimit`을 보고서 생성기가 PASS로 바꾸지 않는다. suite 및 지역 driver는 실패·차이가 있으면 비정상 종료한다. `npm run verify`도 기존 회귀 실패로 전체 FAIL이다. 정적 검사는 별도 실행에서 통과했다.

## 자료 범위와 미지원

| map | 범위 | tile | cell | base node | floor node |
|---|---|---:|---:|---:|---:|
| 0 | 동부 왕국 | 736 | 3,303,904 | 3,079,403 | 400,075 |
| 1 | 칼림도어·하이잘·Shen'dralas | 979 | 4,394,731 | 3,937,356 | 510,993 |
| 2991 | Zephras Isle | 25 | 112,225 | 53,578 | 12,465 |

보관된 base 방향-mask bit52,609,947개 / floor bit4,482,886개는 **전체 resolved edge 수가 아니다**. clearance·특수 링크의 전체 조합 의미는 원작 Lua의 표본·합성 계약 검사에 의존한다. 전체 의미 검사 원문은 [semantics.json](evidence/semantics.json), 모든 압축 필드 원문은 [regions-inventory.json](evidence/regions-inventory.json)에 있다.

50지역은 설치 SPF의 Zones/ZoneCells 메타데이터에서 고정 fixture를 만들었다. 각 지역 후보는 최대100개 raster 좌표다. Zephras는 zone raster가 없어 해당 Nav bounds/tile 중심42개를 사용했다. 원본 추출 해시와 범위는 `tests/fixtures/audit-regions.json`에 있다. 이것은 지역 이름50개 전체에 표본을 배치한 것이며, Nav의 모든 좌표·모든 층·모든 던전을 표본화했다는 뜻이 아니다. 대륙 간 배/비행/포탈 교통과 Nav 외부 map은 지원하지 않는다. 대표 미지원 map33개와 각 실제 map 외곽 거절을 별도 시험했다.

## 오류 패턴·변경과 남은 문제

| 패턴 | 근거·조치 | 현재 판단 |
|---|---|---|
| 유령 위치/좌표 변환 nil일 때 시체 표식을 소비 | pending을 보존하고 유효 ghost 위치 후 한 번만 처리. 새 목표/삭제가 pending을 무효화 | 관련 회귀 PASS, 실제 유령 이동 미검증 |
| 인접 셀의 실제 dry 연결이 HPA entrance rescue에서 offmesh | 동일/인접 셀의 알려진 표면·정확한 connector를 원작 toward로 확인; 필요 시 주변1cell·최대256node 국소 탐색 | 계약·지역 connected100건 PASS. 국소 FIFO는 최소 비용/도로 최적 보장 없음 |
| HPA의 금지된 연결·끝점 실패 뒤 대안 없음 | offmesh/unreachable에만 원작 Nav bounded A* 추가. 취소·nodata·exception은 catch-all 재탐색하지 않음 | 일부 안전 대안 성공, 도시/장거리 한계 남음 |
| **dry clearance 우회** | 독립 검토 F-07: 양 끝 dry인데 water=true가 clearance를 건너뜀. smooth와 fallback 모두 실제 양 끝 표면으로 water 선택 | 고정 반례와 원작9개 회귀 PASS. 이 변경 후 전 지역 재실행 |
| 잘못된 양성 oracle | 초기 지역·tile fixture가 water=true 연결을 dry 양성으로 간주. 지역 corpus는 전 지역 동일 규칙 dry로 수정 | 과거 결과 별도 보존. Zephras 기존 tile 시험은 삭제/녹색화하지 않고 FAIL 유지 |
| 전역 mutable 진단·원본 Nav 공유 | baseline/제품 Nav를 독립 복제; job별 cause·fallback stats; strict→raw→raw→strict 실행 순서 대조 | 최종300건 순서 불일치0. 원작 계약을 공유하는 한계 있음 |
| 탐색 한도와 불가능 혼동 | expanded32768 / discovered131072 / 출력8192점, searchlimit 구별; 실패 시 부분 경로·직선 성공 금지 | 계약 경계 시험 PASS. 한도는 실제 경로 존재 여부 판정이 아님 |
| 2D 변환의 층 정보 손실 | 3D 노드 ID·z를 탐색에서 유지; 감사는 수직 전이 directed edge도 검사 | 2D 선·최근접 안내는 동일XY 다른 층을 구분하지 못함. 층 안내 기능 완성 아님 |

국소 solver는 안전한 작은 연결을 찾는 제한된 FIFO다. A* fallback은 `max(XY거리, explicitCost)`에 실제 물 목적 표면 및 도로 선호를 적용한 **새 보수적 점수**를 최소화한다. 원작 비용과 동일하지 않다. heuristic은 해당 정규화 점수의 XY 하한이며, 여러 goal connector의 총비용 비교 후 종료한다. 이 점수의 최소화가 실제 최단 시간이나 물리 충돌 안전성을 증명하지 않는다. ETA는 기존 별도 기하·이동속도 계산이다.

## 미해결 회귀와 비교 차이

1. **스톰윈드 gate→cathedral**: map0 `(-9077.7,425.4)`→`(-8520,800)`, z 미지정. 현재 searchlimit. 독립 검토에서 과거 반환 경로의 dry 정책 거절 선분22개를 확인했다. 첫 거절은 `(-8959.203980,537.313433,z96)`→`(-8959.203980,545.273632,z95)`. 과거 성공은 안전성 oracle이 아니지만 새 도시 경로 생성 기능도 해결되지 않았다. 별도 진단 cap262144에서도 한도 초과였으며 생산 cap을 더 높이지 않았다. 기존 성공 assert는 FAIL 유지했다.
2. **가젯잔→크로스로드 장거리**: map1 `(-7175,-3785)`→`(-450,-2650)`. 현재 searchlimit, 성능 cold/warm도 실패. 긴 경로가 없다는 증명이 아니며, 점8192개 제한과 탐색 expansion 제한은 서로 다르다.
3. **달의 숲 특정4yd 하강 모양**: map1 `(7885.8,-2307.1)`→`(8031.3945,-2697.6709)`는 새 대체 경로59점을 반환하지만 기존 assert가 특정4yd 하강 포함을 요구해 FAIL. 독립 검토는 안전한 대체 경로 및 별도 하강 단위시험을 근거로 oracle 수정이 가능하다고 보았으나, 이번 증거에서는 기존 assert를 유지해 기대 불일치로 분류했다. 단순히 경로 없음과 혼동하지 않는다.
4. **Zephras tile 경계**: 기존 water=true 연결에서 뽑은 양 끝 dry 양성 fixture가 unreachable. 정확한 기존 selector를 재실행한 좌표는 `(1890.547263681592,529.3532338308457,z608)`→`(1890.547263681592,537.3134328358209,z608)`다. 양 끝 val1, dry toward=false / permissive toward=true를 직접 확인했다. generic fixture 선정 가정의 문제이며 해당 지역 예외 whitelist를 넣지 않았다. 새 dry 양성 지역 표본6건과 이 기존 FAIL을 동시에 보존한다. 원문은 [oracle-provenance.jsonl](evidence/oracle-provenance.jsonl) 마지막 record다.

지역 비교41건은 모두 expected=`compare`다. **18건 searchlimit / 23건 unreachable**이며, 해당 원작 반환 경로도 모두 현행 선분 정책 검사에 거절되는 부분이 있었다. 각 거절 지점·상태는 `baselineBadSegment`, `baselineGeometryOK`, `job.failure`, `job.search`에 기록했다. 이것은 새 엔진의 기능 회귀가 없다는 증명도, 게임에서 이동 불가능하다는 증명도 아니다. 두 엔진 모두 경로를 반환하지 않은12건도 실제 불가능으로 확정하지 않았다. 개별 입력·실패 단계·차이는 [지역 원문](evidence/regions-results.json)에 있다.

## 시험 독립성·변경 이력

초기 실행과 중간 후보의 source/fixture/oracle이 서로 다르므로 PASS 숫자의 단순 증감을 개선율로 주장하지 않는다.

- 초기 beta.19 탐색 감사: PASS263 / ERROR7 / DIVERGENCE16 / 양쪽 미도달8 / FAIL6. 원본 Nav 공유와 permissive 양성 선정 문제가 있어 이 실행을 최종 정확도 근거로 사용하지 않는다.
- dry 보완 전 native 후보: PASS275 / 양쪽 미도달14 / DIVERGENCE11. 원작 clearance 반례를 놓쳤으므로 제품 합격 근거로 폐기했다.
- 최종 후보: source·fixture를 고정해 전300건 재실행했다. runtime hash는 manifest 및 각 지역 record에 동일하게 기록한다. 과거 로그와 결과를 덮어 최종 PASS로 바꾸지 않는다.

원작과 제품의 실제 Nav를 독립 복제해 mutable cache 오염을 줄였다. 단, 두 구현은 같은 지형 자료·원작 neighbours/toward 가정을 공유한다. 합성3×3 graph50개의 독립 O(V²) Dijkstra는 A* 비용·경로 계약을 검사하며, 원작 실제 지형의 물리적 독립 oracle이 아니다. 고정 dry 반례9개는 실제 원작 PathGrid 함수를 사용한다. 수평 선분은 실제 방향·표면·target node로 검증하고 수직 전이는 실제 directed edge/하강 정책으로 확인한다. 알려진 z는 원작 standing gap<=10으로 resolve하므로 동일 높이의 중복층 ID를 완전히 식별하는 증거는 아니다.

## 성능·중단·설치

회귀의 pcall 집계로 생길 수 있는 연쇄 실패를 확인하기 위해 스톰윈드·달의 숲·장거리의 세 실패 assert를 각각 fresh VM에서 재실행했다. 원본 assertion은 그대로 두고 다른 이름의 test 함수만 건너뛰었으며, 세 건 모두 같은 실패와 exit1을 재현했다. [독립 VM 결과](evidence/isolated-regressions.json)에 원본·계측 harness·runtime 해시를 남겼다. 이것은 세 기능 결함을 의미하는 집계가 아니라, 계산 한도 두 건과 경로 모양 기대 불일치 한 건의 재현이다.

실제 Lua5.1/Lupa2.6 + Python zlib와 Fengari/Node zlib를 구분한다. 최종 전 지역 및 모든 suite 원문은 native Lua5.1이다. Fengari `npm run verify`는 기존 회귀에서 실패한다. 테스트 도구는 종료 코드뿐 아니라 오류 출력과 마지막 성공 sentinel도 검사한다. 한 suite가 실패해도 `audit-suites.cjs`는 나머지를 실행하며 전체 비정상 종료를 유지한다.

각 지역은 비동기 Path.Find를 실행하고 timer queue를 drain해 전체 지연·slice p95/max·RSS·job stats를 기록한다. zero-delay timer의 가상시각은 그대로라 게임 FPS 시뮬레이터가 아니다. 지역 concurrency2 및 호스트 경합이 있으며 수치는 게임 성능 기준으로 쓰지 않는다. 별도 성능8회·취소20회 원문은 [audit-performance.stdout.txt](evidence/audit-performance.stdout.txt)다. cold는 decoder reset+새 profile key이며 OS/게임 cold start가 아니다. Lua heap과 프로세스 RSS는 분리한다. slice가 큰 사례는 최종 지역 JSON에 보존하며 프레임 예산 합격을 주장하지 않는다.

자동 전투·이동·GUI QA는 하지 않았다. 전투 중 새 추천 요청 거절/기존 작업의 전투 종료 후 재개 정책은 유지하고 시험했다. 원작 vendor76파일은 SHA 고정을 유지했다. 제품 FAIL 때문에 후보는 설치·공개 배포하지 않는다. 패키지 구조 확인이 있더라도 기능 승인으로 간주하지 않는다. 자동 GitHub Actions는 현재 미활성이며 모든 결과는 로컬 실행이다.

## 재현

일반 도구는 Node22+, npm lock과 PowerShell7을 사용한다. 추가 native 호스트는 `requirements-audit.txt`의 Lupa2.6을 개인 Python 환경에 설치한다. SavedVariables를 실행하거나 fixture로 복제하지 않는다.

```powershell
npm ci --ignore-scripts
npm run build --workspace trailcanvas-dev
# QA_PYTHON은 Lua51 호스트용 python 실행 파일, PYTHONPATH는 설치된 lupa 경로.
# WOW_ADDONS_PATH와 WOW_REQUIRE_INTEGRATION=1은 설치본 파서·corpse 필수 검사에 사용.
node addons/TrailCanvas/tools/audit-inventory.cjs .local/qa/semantics.json
node addons/TrailCanvas/tools/audit-suites.cjs .local/qa/suites
node addons/TrailCanvas/tools/audit-routing.cjs .local/qa/regions
node addons/TrailCanvas/tools/audit-report.cjs .local/qa/regions .local/qa/suites .local/qa/semantics.json
npm run check
```

현재 suite와 지역 driver의 exit1은 보존해야 할 FAIL/차이다. manifest는 소스 drift나 runtime 불일치가 있으면 보고서 생성을 거절한다. 최종 판단 채팅이 증거 감사를 승인하더라도, 도시·장거리 기능 회귀의 수정·재시험과 제품 승인 전에는 설치하지 않는다.
