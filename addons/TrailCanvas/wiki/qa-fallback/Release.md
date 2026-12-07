# beta.21 검토·설치 기록

2026-12-07. [독립 판정 최신 절](../qa-audit/Review.md)이 canonical runtime에 대해 **오프라인 동작 PASS / 증거 품질 APPROVED / 로컬 설치 기술 게이트 PASS**로 LF HOLD를 해제했다. 실클라이언트·전 좌표쌍 물리 통행성은 미검증이다.

| 항목 | 확인 |
|---|---|
| 제품 소스 커밋 | `3c8d5f25f958f69ee853e576545577f4fbfa49d3` |
| 승인·설치된 Core/Main.lua SHA256 | `d1b5e8baa56a00a2c0c0521f5565109b964dc5308df1357fe7d4305fa0fd8ced` |
| 자동 시험 | 308/308, 기하 fuzz1,500회, 성능8/8·취소20/20 |
| 지역 표본300 | checked247 / original-fallback41 / 양쪽 no-route12 |
| 원본 Fallback 비교 | 41/41의 원본 점열·비용 일치. 검증 경로로 오분류하지 않음 |
| 전체 npm run verify | native suite 및 별도 Fengari 기반 root verify 모두 종료0 |
| 이전 설치본 | beta.19를 로컬 비공개 백업 폴더에 복사 |
| 설치 범위 | AddOns/TrailCanvas만 갱신, 105개 파일 복사 후 전부 SHA 대조 |
| 설치 버전 | TOC beta.21, 설치된 runtime SHA와 승인 runtime 일치 |
| 설정·다른 애드온 | SavedVariables·다른 애드온은 변경하지 않음 |
| 게임 적용 | 사용자 `/reload` 필요. 실제 활성화·게임 QA는 확인하지 않음 |

검토용 snapshot의 manifest에 남은 `unreleased/review pending` 문자열은 **증거 생성 당시 단계**다. 최종 판정과 설치 상태는 이 기록 및 독립 Review의 최신 절을 따른다. 승인 뒤 제품 소스는 바꾸지 않았다. 문서·판정 기록을 포함해 ZIP을 다시 만들 때에도 내부 Core/Main.lua 해시를 다시 대조한다. ZIP 및 대응 source ZIP의 최종 체크섬은 로컬 artifacts의 `.sha256` 파일로 제공한다.

과거 beta.20의 strict-only 실패 보고서는 별도 보존한다. 원본 결과 사용은 오늘 사용자 승인 정책에 따른 동작이며 실제 충돌·층 식별·게임 FPS의 보증이 아니다. 경로와 출처가 반환되는 계약, 취소·수동 편집, 지형 자료가 없는 no-route 응답을 함께 유지한다.
