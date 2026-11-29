# 애드온 목록

| 경로 | 책임 | 저장 상태 | 의존성 |
|---|---|---|---|
| addons/TrailCanvas | 직접 편집 길 안내·선택적 도보 추천·ETA | TrailCanvasDB (캐릭터별) | OpenMap·TomTom 선택; SPF 엔진은 내부 고정 |
| addons/ForeverCharacterContext | 외부 질문·진단에 쓸 로컬 상태 기록 | ForeverCharacterContextDB (캐릭터별) | 필수 외부 애드온 없음 |

Questie, OpenMap, TomTom, Auctionator, Baganator, Scrap 등 사용 중인 일반 애드온 전체는 이 저장소의 관리 대상이 아닙니다. 특정 코드/자료를 가져오려면 라이선스와 출처를 검토하고 addon 단위로 기록합니다.

## 추가 규칙

addons/이름에 독립 TOC·버전·사용법·라이선스·기획·QA를 둡니다. 공통 생성기는 루트 npm workspace에서 인식할 package.json을 생성합니다. package-lock.json을 갱신하고 기능 시험을 추가합니다. 새 애드온의 설치가 다른 애드온의 파일·저장 변수를 바꾸는 구조는 만들지 않습니다.

원시 캐릭터 상태나 개인 설정을 함께 커밋하지 않습니다. 애드온 자체 소스와 애드온이 사용자의 PC에 생성한 기록은 별개입니다.
