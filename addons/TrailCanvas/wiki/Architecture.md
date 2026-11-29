# 구조와 OpenMap 호환

## 내장 도보 엔진 (beta.12)

추천은 NS.EmbeddedRouting.API.PlanRoute에서 private SPF 1.50.4 도보 엔진을 호출합니다. 외부 SPF 공개 API·설치·UI에 의존하지 않습니다. 원본 모듈·압축 Nav를 정해진 순서로 빌드에 포함하고 외부 SPF 데이터와 분리합니다. 월드 좌표 결과를 모델에 적용하며 지도와 미니맵·화살표는 동일한 선을 사용합니다. [기획·의존성·라이선스·검증](Embedded-Routing.md).

최신 안내 로직은 [전체 선 추종과 /way](Polyline-and-Way.md)입니다. 편집점 방문 순서/구간 도착 요구는 없으며 전체 선 투영과 선을 따른 앞보기로 계산합니다. 아래 beta.5 이전의 다음 꺾임점/순서 진행 설명은 역사 기록입니다.

## Questie 좌표 이벤트 연결 (beta.6)

`Core/QuestieBridge.lua`가 TomTom의 공개 WaypointAdded/WaypointRemoved/WaypointsReloaded 콜백을 구독합니다. Questie 출처의 좌표만 임시 저장하고, 발행 함수가 끝난 다음 UI 갱신 때 경로로 수신합니다. 이 사이 저장 목적지 재생 완료 이벤트가 오면 대기 요청을 폐기합니다. 수신 성공 시 전달용 UID만 공개 RemoveWaypoint로 제거합니다. Questie 원본 코드·TomTom 원본 함수·개인 단축키는 수정하지 않습니다. [수용 기준과 QA](Questie-Integration.md).

## TomTom 공개 API 연동 (beta.5)

기본 화면 안내는 설치된 TomTom의 실제 입체 Crazy Arrow입니다. 설치된 `TomTom/README.md`의 Manual control of the arrow 계약에 따라 `HijackCrazyArrow`, `SetCrazyArrowDirection`, `SetCrazyArrowColor`, `SetCrazyArrowTitle`, `ReleaseCrazyArrow`, `CrazyArrowIsHijacked`만 사용합니다. TomTom 소스·텍스처·개인 설정은 수정하거나 배포하지 않습니다.

`UI/TomTomArrow.lua`는 현재 구간의 다음 꺾임점을 가리키며, 이탈 시 해당 구간의 투영 복귀점을 가리킵니다. 거리도 같은 목표점으로 계산합니다. 방향은 월드 좌표와 캐릭터 시선을 사용해 매 프레임 갱신하며, 자체 경로 진행은 기존 순서 계산을 따릅니다. 단순 최종 목적지 직행으로 편집 경로를 대체하지 않습니다.

TomTom에 웨이포인트를 추가하지 않고 수동 제어 API만 사용하므로 기존 목적지 목록·화살표 위치·테마는 그대로 유지됩니다. 정지·도착·경로 삭제·로그아웃 시 제어를 반환합니다. 다른 애드온이 이미 제어 중이면 획득하지 않으며, 콜백이 교체되면 다른 제어를 해제하지 않습니다. TomTom 미지원/사용 중에는 카드 없는 자체 2D 화살표를 표시합니다. 상세 카드는 사용자가 선택해야 표시됩니다.

## 데이터 흐름

beta.3부터 런타임은 이미 설치된 `Core/Main.lua` 하나로 묶습니다. `tools/build.cjs`가 개별 모듈과 `src/Main.lua`를 독립 함수 범위로 합칩니다. 이전 TOC를 기억한 클라이언트가 기존 모듈을 먼저 실행하더라도 마지막의 같은 Main 경로에서 전체 기능을 다시 구성합니다. 새 Lua 파일 탐색 없이 업데이트가 적용되는지는 자동 시험으로 검사합니다. 재로딩 후 경로·입력 조합은 SavedVariables로 복원됩니다.

Lua 코드 갱신과 엔진의 리소스/애드온 검색 캐시는 구분합니다. 새로운 애드온 폴더의 첫 설치나 엔진이 캐시한 이미지·기본 단축키 목록을 Lua에서 강제로 다시 검색하게 할 수 있다고 주장하지 않습니다. 일반 업데이트는 기존 진입점·파일 경로를 유지하고 `/reload`를 사용합니다.

```text
현재 캐릭터 위치 + 지도 클릭
       ↓ 좌표 어댑터
RouteModel: instance, mapID, points[{x,y}], manual
       ↑ 선 드래그 / 점 이동 / Undo / Redo
       ├→ WorldMap: 현재 지도 화면으로 투영
       ├→ Minimap: 캐릭터 상대 좌표·미니맵 회전·원형 경계 자르기
       └→ Geometry.Follow: 현재 순서 구간의 다음 목표점
                          ├→ 화면 방향 화살표
                          └→ C_Map 사용자 웨이포인트 / C_SuperTrack
```

`Core/Geometry.lua`는 프레임 없는 순수 계산, `Core/Route.lua`는 편집·히스토리, `Core/Coordinates.lua`는 게임/OpenMap 좌표 변환, `Core/Navigation.lua`는 기본 표식 소유권을 담당합니다. UI는 저장된 경로를 다시 계산하거나 대체하지 않습니다.

## OpenMap 계약

beta.2는 `UI/Input.lua`에서 목적지 입력 조합과 키보드 동작을 분리합니다. `Bindings.xml`은 게임이 자동으로 읽는 파일이므로 TOC에 다시 넣지 않습니다. 기본 단축키는 지정하지 않습니다. 새 아이콘은 `tools/make-icons.cjs`로 재현 가능한 자체 도형이며, 256px 화살표·128px 도착점·64px 조절점에 샘플링한 투명 경계와 LINEAR 필터를 사용합니다. 게임 기본 월드 3D 표식 이미지는 교체하지 않습니다.

단축키 XML 구조 참고: [Blizzard UI 소스의 Bindings.xml](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_Commentator/Bindings.xml).

설치된 `D:/World of Warcraft/_forever_/Interface/AddOns/OpenMap/API.lua`의 **major 1 / version 5**를 확인했습니다. 현재 설치 버전은 0.8.12입니다. API 원본 구현과 지도 그림은 배포에 포함하지 않습니다.

| 공개 API | 용도 |
|---|---|
| `IsStitched()` | OpenMap 연속 지도 여부 |
| `CursorPosition()` | 커서 아래 연속 지도 u,v |
| `MapAt(u,v)` | 해당 지역 uiMapID |
| `MapFromWorld(uiMapID,u,v)` | 해당 지역의 정규화 좌표 |
| `CanvasFromWorldPos(continent,x,y)` | 저장한 월드 좌표를 현재 캔버스 좌표로 변환 |
| `ArtTopLevel()` | 선을 지도 그림보다 위에 표시 |

OpenMap이 없거나 연속 지도 모드가 아니면 Blizzard 지도 좌표 API를 사용합니다. 실제 선은 WorldMapFrame.ScrollContainer의 별도 오버레이에 그립니다. 게임 지도 데이터 제공자나 OpenMap 설정을 덮어쓰지 않습니다.

일반 지도 클릭/이동은 선 근처·Ctrl 입력·편집점 외에서는 통과시키도록 구현했습니다. **실제 클라이언트에서 OpenMap의 클릭·스크롤과 동시에 작동하는지는 미검증**입니다. 자동 시험은 공개 API를 재현한 모의 환경의 좌표·상태 변화를 검증합니다.

## 안내와 다른 애드온

세계 좌표는 야드 단위로 저장합니다. 현재 구간에서 약 22야드 앞 목표를 갱신하며, 구간 끝 10야드 내 또는 가까운 끝 통과 시 다음 구간으로 이동합니다. 경로에서 35야드 이상 벗어나면 현재 구간의 가까운 점으로 돌아가도록 안내합니다. 수치는 베타 기본값이며 설정 UI는 아직 없습니다.

기본 웨이포인트는 최대 초당 2회 갱신합니다. 기존 웨이포인트·퀘스트 추적을 기억하고 안내 해제 시 자신이 만든 표식인 경우 복원합니다. 다른 애드온/사용자가 표식을 바꾸면 자동으로 덮어쓰지 않고 안내 재시작 필요 상태로 전환합니다. Shortest Path Forever·TomTom처럼 같은 표식을 사용하는 애드온과의 실게임 동시 실행은 미검증입니다.

## 저장·진단

`SavedVariablesPerCharacter: TrailCanvasDB`에 경로·이름별 저장본·설정·최대 40개 오류를 보관합니다. 진단에는 빌드·좌표·OpenMap 감지·표식 상태가 들어갑니다. 외부 전송은 없습니다. `/tc debug`는 메모리 진단을 만들며 파일 기록은 게임이 정상 저장하는 시점에 이루어집니다.
