# TrailCanvas 위키

**최신 정책: 2026-12-07 beta.21 원본 API Fallback.** 검증 계산 실패 시 독립 원본 API 결과를 사용하도록 사용자 승인으로 바뀌었습니다. [현재 보고서](qa-fallback/Report.md) · [새 사례·결과](qa-fallback/Cases.md) · [독립 판정 최신 절](qa-audit/Review.md). 아래 beta.20 판정은 이전 strict-only 기록이며 최신 후보와 구분합니다.

beta.21은 오프라인 동작 PASS·증거 품질 APPROVED·로컬 설치 기술 게이트 PASS 후 백업·105파일 설치/해시 검증을 마쳤습니다. [설치 기록](qa-fallback/Release.md). 게임에서는 `/reload`가 필요하며 실제 게임 QA는 미검증입니다.

**현재 감사 판정 우선:** 설치본 beta.19 / 작업본 beta.20 미배포. 전 지역 표본과 기존 회귀에서 미해결 FAIL이 있어 후보의 설치·배포는 NO-GO다. 아래 자동 QA 통과·로컬 설치 문구는 과거 버전 기록이며 현 후보에는 적용되지 않는다. [종합 보고서](qa-audit/Report.md) · [사례·결과](qa-audit/Cases.md) · [독립 판정](qa-audit/Review.md).

현재 버전: **0.1.0-beta.20**, 2026-12-06. [도시 끝점 층 오거절](City-Endpoints.md)을 수정하고 실패 기록을 보강했습니다. [남은 구간·시체 안내](Remaining-and-Corpse.md)를 추가했습니다. 달의 숲의 짧은 층 하강 오거절을 수정했습니다. [디버깅 근거](Moonglade-Debug.md). 화살표 팝업 메뉴를 제거했습니다. 좌클릭은 삭제, 우클릭은 현재 위치에서 같은 목적지로 다시 계산합니다. [설정·지형 경로](Terrain-and-Settings.md). SPF 1.53.2와 클라이언트 71309 자료를 내장합니다. 아래 이전 메뉴 설명은 역사 기록입니다.

현재 위치에서 도착지로 직선을 만든 뒤 사용자가 선을 편집하고, 그 경로로 지도·미니맵·화면 안내를 연결합니다. **OpenMap 호환을 우선합니다.**

| 단계 | 결과 | 근거 |
|---|---|---|
| 기획 | 확정 | [Design](Design.md), 사용자가 승인한 직선·직접 편집 사양 |
| 개발 | 베타 구현 | `addon/TrailCanvas` 원본 Lua, 한국어 UI |
| 자동 QA | 통과 | [QA](QA.md), 설치본 연동 포함 96개 동작 + 18개 내장 엔진 시험 + 1,500개 기하 계산 사례 |
| 실클라이언트 QA | 미검증 | 사용자 요청으로 컴퓨터 유즈 중단; 게임 UI 조작을 하지 않음 |
| WIKI | 작성 | 사용·구조·검증·배포 문서 |
| 로컬 설치 | 파일 복사·해시 검증 완료 | AddOns/TrailCanvas만 갱신, 게임 활성화는 미검증 |
| CurseForge 공개 | 미게시 | 로컬 ZIP 제공 단계 |

- [사용법과 명령어](User-Guide.md)
- [OpenMap 전투용 캔버스 수정](OpenMap-Combat-Canvas.md)
- [내장 추천 경로 기획·개발·QA](Embedded-Routing.md)
- [SPF 계산 모듈 내장 사전 검토](Embedded-Routing-Feasibility.md)
- [현재 선 추종 사양·/way 연결](Polyline-and-Way.md)
- [경로 복귀 판정 수정과 QA](Route-Recovery.md)
- [SPF 추천 경로·전투 중 지도 입력](Recommended-and-Combat.md)
- [화살표 우클릭 메뉴·드래그 이동](Arrow-Controls.md)
- [Questie 목록 클릭 연동 기획·개발·QA](Questie-Integration.md)
- [기획과 수용 기준](Design.md)
- [구조와 OpenMap 계약](Architecture.md)
- [QA 결과와 미검증 범위](QA.md)
- [설치·빌드·배포](Release.md)

실게임 테스트를 사용자에게 떠넘기지 않습니다. 현재 자동 검증 결과를 제공하며, 실제 화면·클라이언트 3D 표식은 검증되기 전까지 통과로 표시하지 않습니다. 사용자 PC를 UI로 조작하는 도구는 사용하지 않습니다.










