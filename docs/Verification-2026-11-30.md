# 저장소 구축 검증 — 2026-11-30

## 소스 정리

TrailCanvas beta.13와 ForeverCharacterContext 0.1.1의 사용자 정의 소스만 가져왔습니다. 이전 폴더의 backups·원시 QA 로그·이미지·실제 캐릭터 기록·다운로드한 일반 애드온 전체는 가져오지 않았습니다. 설치된 게임 폴더는 수정하지 않았습니다.

SPF 원형은 고정 manifest·라이선스·입력 파일을 유지합니다. .gitattributes에서 Vendor를 -text로 지정해 Git이 CRLF를 바꾸어 SHA256을 깨뜨리지 않도록 했습니다. generated Main.lua는 Git에서 제외하고 빌드합니다.

## 검증 결과와 명령

- `npm ci --ignore-scripts`: 잠금 의존성 설치.
- `npm run verify`: 게임 없는 TrailCanvas 80개 동작 + 16개 실제 자료 엔진 + 1,500개 기하 사례. 설치된 TomTom 원본 파서 4개는 SKIP으로 명시.
- `WOW_ADDONS_PATH`와 `WOW_REQUIRE_INTEGRATION=1`을 지정한 추가 시험: 84개 동작 + 16개 엔진 + 1,500개 기하 사례. 원본 파서 포함.
- ForeverCharacterContext: 합성 API 수집기와 Node 리더 시험 통과.
- `npm run check`: Lua 5.1, TOC, 아이콘 3개, 바인딩 8개, 원형 73개 해시와 공개 소스 경로/식별자 검사 통과.
- 공통 package: TrailCanvas 실행 ZIP 98항목, ForeverCharacterContext 실행 ZIP 3항목, 대응 소스 ZIP 생성·최상위 폴더 확인.
- 새 애드온 생성기를 별도 로컬 시험 폴더에 실행하고 TOC·Lua·라이선스 검사를 통과.
- 개인 local.json·artifact·generated Main은 Git 추적에서 제외됨을 확인.
- 격리된 가상 AddOns에서 공통 설치기를 두 번 실행해 최초 설치·기존 폴더 백업·해시 검증과 다른 애드온/가상 SavedVariables 보존을 확인. 실제 게임 폴더에는 설치하지 않음.

개인 경로가 담길 수 있는 원시 출력은 .local에 보관하며 공개하지 않습니다. 이 요약은 실제 게임 렌더링·프레임 시간·모든 지형 통행성 검증을 뜻하지 않습니다. 원본 파서의 선택 로딩에는 Fengari가 제공하지 않는 io.open 대신 loadfile을 사용하도록 수정하고 엄격 모드 시험을 다시 통과했습니다. 깨끗한 Git 체크아웃에서도 벤더 원형 해시와 빌드가 통과했습니다.

GitHub 토큰에 workflow scope가 없어 Actions 파일 업로드가 거절되었습니다. 자동 CI는 활성화하지 않고 ci/verify.yml에 템플릿으로 보관했습니다. 로컬 검증 결과와 Actions 실행 결과를 혼동하지 않습니다.
