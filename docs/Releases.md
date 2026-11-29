# 빌드·패키징·설치·공개

루트에서 공통 도구를 사용합니다. 기존 addons/TrailCanvas/tools의 스크립트는 이전 단독 프로젝트용으로 남겨 두었으며 이 저장소 배포는 루트 명령을 기준으로 합니다.

```powershell
npm run verify
pwsh -File tools/package.ps1 -Addon TrailCanvas
pwsh -File tools/package.ps1 -Addon ForeverCharacterContext
pwsh -File tools/install.ps1 -Addon TrailCanvas
```

artifacts에 `NAME-VERSION.zip`과 `NAME-VERSION-source.zip`이 생깁니다. 실행 ZIP 최상위는 애드온 폴더 하나입니다. source ZIP은 선호하는 모듈 원형·루트 의존성 잠금·빌드 도구·문서·라이선스를 포함한 공개 작업실 소스입니다. node_modules, 개인 설정, WTF, SavedVariables, 로컬 캐시, generated Main은 제외하고 빌드로 재현합니다.

설치는 지정한 AddOns/NAME만 백업·복사·해시 검증합니다. 백업은 비공개 .local/backups에 둡니다. 다른 애드온이나 개인 저장 변수는 수정하지 않습니다. 파일 설치와 게임 활성화 검증을 구분합니다. 새 애드온 폴더를 처음 발견하는 절차는 기존 코드 리로드와 다를 수 있습니다.

## 공개 저장소

소스 커밋에는 원본 모듈·허용된 벤더·문서·합성 시험만 포함합니다. generated Main.lua는 30MiB 이상이며 매번 벤더를 중복하므로 추적하지 않습니다. 현재 Actions는 미활성이며 ci/verify.yml에 빌드·검증·ZIP artifact 생성 템플릿이 있습니다. 추후 Actions artifact가 생겨도 GitHub Release나 CurseForge 게시를 뜻하지 않습니다.

## CurseForge 후속 절차

이 저장소 업로드는 CurseForge 공개 요청이 아닙니다. 실제 게시 시점에 공식 정책·Forever 게임 버전 선택·의존성·파일 형식·소스/라이선스 고지를 다시 확인합니다. 실제 게임 캡처·소개·알려진 한계를 준비하고, 사용자에게 승인된 범위에서 게시합니다. 현재 CurseForge 정책 심사 통과나 게시 완료를 주장하지 않습니다.

## 라이선스

TrailCanvas는 SPF 1.50.4/Polestar 입력을 포함한 GPL-3.0-or-later 결합 배포입니다. 원작 전체 고지와 SHA256 manifest를 보존하고 해당 배포의 대응 소스를 함께 제공합니다. 단순히 root MIT를 붙여 재허가하지 않습니다. ForeverCharacterContext와 공통 도구는 MIT입니다.
