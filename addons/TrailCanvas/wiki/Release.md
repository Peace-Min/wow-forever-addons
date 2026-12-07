# 빌드·설치·배포

2026-12-07 최신 후보는 beta.21이며 사용자 승인 원본 API fallback을 포함합니다. [새 정책 QA](qa-fallback/Report.md)와 독립 판정에 따라 검증한 뒤 설치합니다. 아래 beta.20 NO-GO는 이전 strict-only 후보를 가리킵니다.

**beta.20 후보는 현재 배포·설치 NO-GO**다. [전 지역 감사 보고](qa-audit/Report.md)의 실패를 해결하고 제품 승인을 받기 전에는 아래 설치 명령을 실행하지 않는다. 증거 품질의 독립 감사 통과는 제품 배포 승인이 아니다. 설치본 beta.19는 그대로 두었다.

## 로컬 빌드

```powershell
npm ci --ignore-scripts
npm test
npm run check
powershell -NoProfile -File tools/package.ps1
```

결과: `dist/TrailCanvas-0.1.0-beta.20.zip`와 대응 `-source.zip`. 실행 ZIP에는 TOC·Lua·내장 엔진·지형·라이선스·출처를 포함하고 개발 도구·스크린샷·SavedVariables는 제외합니다. source ZIP에는 원형 모듈·빌드 도구·테스트·위키를 포함하며 npm run build로 같은 Main.lua를 생성합니다. 일반 빌드에 SPF 설치는 필요 없습니다. TomTom 원본 파서 회귀 시험은 이 PC의 설치된 TomTom을 읽습니다.

## 로컬 설치

```powershell
powershell -NoProfile -File tools/install.ps1
```

대상은 `D:/World of Warcraft/_forever_/Interface/AddOns/TrailCanvas`만입니다. 기존 폴더가 있으면 프로젝트 `backups/`로 복사해 보관하고, 설치 후 원본과 SHA256을 비교합니다. 다른 애드온이나 WTF/SavedVariables는 수정하지 않습니다. 설치 파일 복사와 게임 활성화는 별개입니다. 실행 중인 게임은 새 애드온을 재접속/정상 재시작 전까지 발견하지 못할 수 있습니다. 도구가 게임을 종료하거나 UI를 조작하지 않습니다.

제거는 애드온 관리 화면에서 이 애드온만 비활성화하면 됩니다. 코드 폴더와 개인 SavedVariables는 별도이므로 사용자 경로를 무차별 삭제하지 않습니다.

## CurseForge 공개 전 남은 작업

실클라이언트/OpenMap 입력·렌더링 QA, 실제 3D 표식 동작 확인, 아이콘·실제 스크린샷·영문 우선 소개문·한국어 소개문 준비, 업로드 시점의 공식 정책과 WoW Forever 게임 버전 선택 재확인이 필요합니다. 이 문서는 업로드 완료나 정책 심사 통과를 의미하지 않습니다. 현재 외부 게시·업로드는 하지 않았습니다.

결합 배포는 GPL-3.0-or-later입니다. 자체 코드의 MIT 허용은 LICENSE-MIT로 유지합니다. SPF 원본 73개 파일의 해시·출처·원작 라이선스를 포함합니다. OpenMap·TomTom 전체와 지도 이미지는 함께 배포하지 않습니다. [내장형 범위와 재현](Embedded-Routing.md).










