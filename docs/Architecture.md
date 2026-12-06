# 공통 설계 원칙

현재 TrailCanvas beta.15의 도보 엔진은 SPF 1.53.2/Nav 71309입니다. native 애드온 설정, 이동 중 재탐색과 지형 격자 경로 보존, 실패한 자동 경로의 직선 숨김은 [현재 설계](../addons/TrailCanvas/wiki/Terrain-and-Settings.md)를 따릅니다. 아래 초기 1.50.4/기본 직선 관련 설명은 사전 설계 기록입니다.

## 애드온 단위

각 addons/NAME에는 package.json, AGENTS.md, addon/NAME, tests, tools, wiki를 둡니다. 게임에는 addon/NAME만 설치합니다. 공통 Node 의존성·CI·설치·포장은 루트에서 관리합니다. 생성된 파일과 원본 소스를 구분하고 root MIT가 모든 애드온에 적용된다고 가정하지 않습니다.

## 계산과 게임 API 경계

순수 함수에는 프레임·게임 글로벌을 넣지 않습니다. 좌표 읽기, secret 값 검사, 현재 대륙 확인, UI projection과 외부 API 소유권은 어댑터가 담당합니다. API가 읽기 불가하면 현재 위치나 빈 목록을 만들어내지 않습니다. Lua 5.1에서 지원하지 않는 문법을 추가하지 않습니다.

## 좌표와 화면

TrailCanvas의 기준 월드 좌표는 UnitPosition 계열 x 북쪽/y 서쪽입니다. 지역 지도 0..1 좌표와 대륙 월드 좌표를 혼동하지 않습니다. 지도의 zoom/pan은 projection만 바꾸고 저장된 선은 바꾸지 않습니다. UnitPosition의 z=0은 실제 바닥 높이로 사용하지 않습니다.

OpenMap은 기본 캔버스와 전투 중 OwnView 캔버스가 다릅니다. 자체 선은 현재 사용 중인 캔버스에 투영하고 숨겨진 기본 캔버스의 변환을 신뢰하지 않습니다. 실제 클라이언트에서는 guarded 내부 어댑터의 호환성이 달라질 수 있습니다.

## 제어와 소유권

TomTom 화살표는 공개 manual hijack API로 잠시 소유하며 정지·도착·삭제 시 반환합니다. 다른 애드온이 교체한 소유권을 해제하지 않습니다. Questie/TomTom/way 목표는 공개 콜백으로 수신하고 출처를 검사한 뒤 다음 UI tick에서 처리합니다. 이벤트 버블링을 전제로 하지 않습니다.

전투에서 모든 기능을 한꺼번에 막지 않습니다. 접근 가능한 좌표를 이용한 자체 선 표시/수동 편집과 protected native waypoint 쓰기/비싼 추천 계산을 나눕니다. 현재 확인된 제한과 추정한 제한을 구분합니다.

## TrailCanvas 내장 엔진

SPF 1.50.4 도보 subset을 private namespace와 private Nav 테이블에 고정했습니다. 엔진/지형/도로 소스는 MANIFEST.json 해시로 검사합니다. 직선 생성은 기본이고 추천은 명시적 버튼/명령으로만 실행합니다. 도로 밖 비용 1.5, 층 관측, 프레임 분할 탐색을 사용하며 NPC 위협/교통수단 계획은 제외합니다.

꺾임은 편집점이며 의무 경유지가 아닙니다. 전체 선의 최근접 투영과 22yd 앞보기로 안내하고 최종 목적지에만 도착 판정을 합니다. 촘촘한 좌표는 선을 위해 보존하되 목적지만 상시 표시하고 커서 근처 편집점 하나만 드러냅니다. ETA는 남은 선 거리와 이탈 복귀 거리/현재 실제 이동속도입니다.

자세한 구현과 역사적 변경은 [TrailCanvas 위키](../addons/TrailCanvas/wiki/Home.md)를 봅니다.
