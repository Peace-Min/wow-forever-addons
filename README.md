# WoW Forever Addons

개인 커스텀 애드온과 **기획 → 시안 → 개발 → QA → WIKI → 배포** 절차를 함께 관리하는 작업실입니다. 새로운 애드온을 만들 때 게임 환경과 검증 체계를 다시 준비하지 않도록 구성했습니다.

| 애드온 | 역할 | 현재 버전 | 라이선스 |
|---|---|---|---|
| [TrailCanvas](addons/TrailCanvas/README.md) | 지도 선 직접 편집, 내장 도보 추천, OpenMap·TomTom 연결, ETA | beta.21 설치 파일 검증 완료 · 게임에서 /reload | 결합 배포 GPL-3.0-or-later |
| [ForeverCharacterContext](addons/ForeverCharacterContext/README.md) | 캐릭터·위치·장비·가방·퀘스트를 로컬 스냅샷으로 기록 | 0.1.1 | MIT |

실제 계정·캐릭터 기록, SavedVariables, 게임 파일, 개인 설정, 스크린샷은 공개하지 않습니다. 저장소 코드로 게임 이동·전투를 자동화하지 않습니다.

## 처음 시작

Node.js 22 이상과 Git이 필요합니다. 설치·ZIP 생성은 PowerShell 7을 기준으로 제공합니다. 게임 없이도 기본 자동 QA가 가능합니다.

```powershell
git clone https://github.com/Peace-Min/wow-forever-addons.git
cd wow-forever-addons
npm ci --ignore-scripts
npm run doctor
npm run verify
```

게임과 연결하려면 다음 설정을 **로컬에서만** 작성합니다.

```powershell
Copy-Item config/local.example.json config/local.json
# local.json의 게임/AddOns/캐릭터 경로 수정
npm run doctor
pwsh -File tools/install.ps1 -Addon TrailCanvas
pwsh -File tools/install.ps1 -Addon ForeverCharacterContext
```

기존 TrailCanvas의 일반 코드 업데이트는 `/reload`로 적용합니다. 처음 설치하는 애드온 폴더나 새 TOC 파일의 발견은 클라이언트 재검색이 필요할 수 있습니다.

## 새 애드온 만들기

```powershell
npm run new:addon -- MyNewAddon
npm install --package-lock-only --ignore-scripts
# addons/MyNewAddon/wiki/Design.md에 목적·사용 동작·수용 기준 작성
# 기능 구현과 의미 있는 시험 추가 후:
npm run verify
pwsh -File tools/package.ps1 -Addon MyNewAddon
```

생성기는 독립 소스·TOC·라이선스·기획/QA 문서를 만듭니다. 생성 직후에는 기능 시험이 없는 빈 골격입니다. `addons/NAME` 하나를 관리 단위로 사용하며 개발 의존성과 CI는 공유합니다.

## 문서

- [환경·설치·로컬 설정](docs/Environment.md)
- [표준 작업 절차와 완료 기준](docs/Workflow.md)
- [설계 원칙·게임 API·좌표·보호 상태](docs/Architecture.md)
- [QA 실행·증거·한계](docs/QA.md)
- [지금까지의 결정과 실패에서 배운 점](docs/Decisions.md)
- [패키징·배포·CurseForge 준비](docs/Releases.md)
- [애드온 목록과 추가 규칙](docs/Catalog.md)
- [AI 작업 지침](AGENTS.md)
- [TrailCanvas 상세 위키](addons/TrailCanvas/wiki/Home.md)

## 검증 범위

**현재 GitHub 자동 CI는 미활성입니다.** 로그인 토큰의 workflow 권한 제한으로 [CI 템플릿](ci/README.md)을 보관했습니다. 아래 절차는 로컬에서 검증했으며 Actions 실행 성공을 뜻하지 않습니다.

기본 QA는 게임 없는 모의 UI·실제 내장 Nav 자료·정적 검사·ZIP 구조를 검증합니다. 설치된 TomTom 원본 파서 시험 4개는 기본적으로 명시적 SKIP입니다. `WOW_ADDONS_PATH`를 지정하면 추가 검증합니다. **자동 시험 통과를 실제 클라이언트 렌더링·통행성·프레임 성능 검증으로 간주하지 않습니다.** 컴퓨터 유즈는 사용하지 않습니다.

루트 문서·공통 도구는 MIT입니다. 각 애드온·외부 자료에는 해당 경로의 라이선스가 적용됩니다. 특히 루트 MIT는 TrailCanvas에 포함된 SPF/Polestar GPL 소스·자료를 재허가하지 않습니다. [라이선스 범위](docs/Licenses.md).
