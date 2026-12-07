# TrailCanvas

**2026-12-07 beta.21:** 검증 계산이 경로를 반환하지 못하면 **원본 SPF API 결과를 사용하는 Fallback**을 기본 적용합니다. 원본 출처·jump·높이·원래 목적지를 보존하며 검증 경로와 구분합니다. 오프라인 동작·증거 품질·설치 기술 게이트의 독립 검토를 통과하고 105개 설치 파일을 해시 검증했습니다. 게임에서 `/reload`로 적용합니다. [현재 기획·QA](wiki/qa-fallback/Report.md) · [설치 기록](wiki/qa-fallback/Release.md). 실제 게임 통행성·렌더링·FPS는 미검증입니다. 아래 beta.20 NO-GO는 이전 strict-only 정책의 역사 기록입니다.

**2026-12-06 전 지역 감사:** 설치본은 beta.19, 작업본 beta.20은 미배포 후보이며 **제품 회귀 FAIL / 설치·배포 NO-GO**입니다. 아래 과거 성공 설명은 새 후보의 전체 합격을 뜻하지 않습니다. [종합 보고서·남은 실패](wiki/qa-audit/Report.md) · [전체 시험 사례](wiki/qa-audit/Cases.md) · [별도 독립 판정](wiki/qa-audit/Review.md).

WoW Forever에서 **현재 캐릭터 위치 → 찍은 도착지**의 직선을 그리고, 지도에서 선 자체를 드래그해 직접 경로를 편집하는 애드온입니다. 한국어 UI를 제공합니다. OpenMap을 우선 호환 대상으로 구현했습니다.

**0.1.0-beta.20: 도시 끝점 층 검사 수정.** 스톰윈드의 정상 경로를 잘못 거절하던 사례를 고치고 실패 사유와 로컬 진단을 보강했습니다. [수정 근거](wiki/City-Endpoints.md). 이동 시 지나간 선을 숨기고 편집 시 전체 선을 보여줍니다. TomTom의 시체 자동 표식을 유령 상태에서 받아 경로를 만들고 부활 후 이전 경로로 복원합니다. [설계·사용 조건](wiki/Remaining-and-Corpse.md). 지도 클릭·`/way`·`/tomtomway`·Questie 목표에서 내장 도보 경로를 자동 계산합니다. 화살표 좌클릭은 경로 삭제, 우클릭은 현재 위치에서 다시 계산합니다. 직접 선 편집과 드래그 이동은 유지합니다. `/tc routing manual`로 수동 직선 모드도 선택할 수 있습니다. SPF 별도 설치는 필요 없습니다. 실클라이언트 UI·통행성·성능은 미검증입니다. [현재 기획·QA](wiki/Default-Routing.md).

## 사용

beta.6는 **Questie 목록의 TomTom 목표 설정 클릭**을 받아 편집 가능한 경로를 만듭니다. 지도 클릭 키와 목록 키는 각각 TrailCanvas와 Questie에서 설정합니다. `/tc questie on|off`로 연동을 바꿀 수 있습니다. [연동 기획·구현·QA](wiki/Questie-Integration.md).

beta.5부터 설치된 **TomTom의 공개 API**로 실제 TomTom 입체 화살표를 사용합니다. 기본 상단 카드는 숨기고 다음 경유지/복귀 지점과 거리만 표시합니다. `/tc guide auto|compact|card`로 전환합니다. 이 연동의 실제 게임 표시는 아직 미검증입니다.

1. `TrailCanvas` 폴더를 게임의 `Interface/AddOns`에 넣습니다. 새 폴더를 게임이 발견하려면 재접속 또는 정상 재시작이 필요할 수 있습니다.
2. M으로 OpenMap 지도를 열고 Ctrl+좌클릭 또는 Ctrl+우클릭으로 도착지만 지정합니다.
3. 금색 선을 잡아 끌어 꺾임을 만듭니다. 만들어진 점을 다시 끌어 이동하고, 중간점을 우클릭하면 삭제합니다.
4. 미니맵과 안내창이 같은 경로를 사용합니다. 직접 캐릭터를 이동합니다.

[위키](wiki/Home.md) · [사용법](wiki/User-Guide.md) · [기획](wiki/Design.md) · [구조와 OpenMap 호환](wiki/Architecture.md) · [QA 결과](wiki/QA.md) · [빌드와 배포](wiki/Release.md)

## 개발

```powershell
npm ci --ignore-scripts
npm test
npm run check
powershell -NoProfile -File tools/package.ps1
powershell -NoProfile -File tools/install.ps1
```

실행 애드온에는 npm 도구가 들어가지 않습니다. SPF 1.50.4 원본 모듈·지형·도로 자료를 포함한 결합 배포는 GPL-3.0-or-later이며 자체 코드의 기존 MIT 허용은 LICENSE-MIT로 유지합니다. 대응 source ZIP을 함께 제공합니다. 지도 그림은 포함하지 않습니다. CurseForge에는 아직 게시하지 않았습니다.










