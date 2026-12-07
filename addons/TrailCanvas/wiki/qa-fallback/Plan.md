# 원본 결과 Fallback 수용 기준

2026-12-07 사용자 명시 지시: 검증 계산이 실패하면 계산 API의 원본 결과를 fallback으로 사용한다. 이 지시가 과거 strict-only 거절 정책보다 우선한다. 이전 [감사](../qa-audit/Report.md)의 실패와 소스 해시는 역사 자료로 보존한다.

1. checked/local/grid 경로를 우선 사용한다. offmesh/unreachable/searchlimit/checked 예외/endpoint-gap이면 독립 원본 API를 한 번 호출한다. nodata/outside/cancelled는 무의미한 반복 호출을 하지 않는다.
2. 원본 SPF Path/Grid/Jobs/ceiling 소스와 Nav 복제 namespace를 쓴다. 원본 callback의 map/XY/z/jump/depth/depthCut/비용을 조작하지 않는다. 외부 SPF 설치나 전역 API monkey patch는 필요하지 않다.
3. original-fallback을 검증 경로와 구분한다. 원본 경로의 검증 정책 위반은 기록하지만 새 사용자 정책에 따라 경로 적용을 거절하는 근거로 쓰지 않는다. 실제 물리 통행 보증으로 해석하지 않는다.
4. 원본까지 nil이면 ready로 위장하지 않고 명시 no-route 상태를 반환한다. 기존 PlanRoute의 cancel/nil+reason 호환성은 유지하고 상태 정보를 추가한다. 취소한 작업은 완료 callback을 억제한다. 무조건 경로가 있다는 계약을 만들지 않는다.
5. 원본 snapped 시작/끝에 임의 직선을 붙이지 않는다. requestedGoal을 재계산·반복 입력·저장에 보존하고, 사용자가 마지막 점을 옮기면 새로운 목표를 따른다. 점 정보와 원본 비용을 보존하되 수동 편집 후 현재 검증/비용과 원본 출처를 구분한다.
6. jump gap을 일반 도보 선으로 표시·투영하지 않는다. 앞보기는 gap 출발에서 멈추고 실제 통과 후 다음 선을 따른다. 비도보 구간이 남았으면 도보 ETA를 확정하지 않는다. 동일XY 높이는 보존하지만 현재 층을 알아낸다고 주장하지 않는다.
7. 전체50지역×6 입력을 새 pipeline과 독립 원본으로 비교한다. checked PASS, ORIGINAL_FALLBACK, 양쪽 no-route를 별도 분모로 집계한다. original-fallback은 모든 반환점/비용이 직접 원본 호출과 같은지 확인한다. checked 선분 검증 실패·원본 불일치·순서 불일치·예외·timeout은 실패로 남긴다.
8. UI/원본 API 계약/실제 Nav/취소·전투/반복 목표/jump 편집·저장 및 성능을 실행한다. 동일 runtime SHA와 preferred sources 재현 검사, vendor pin76개, 원문·sentinel·종료코드·fixture 해시를 연결한다. 독립 판단 채팅의 최종 검토 전에 설치하지 않는다. 실제 게임 QA/전 좌표쌍 통행성은 별도 미검증이다.
