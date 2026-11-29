# GitHub Actions 템플릿

현재 **자동 CI는 활성화되지 않았습니다.** 초기 업로드에 사용한 GitHub OAuth 토큰에는 workflow scope가 없어 .github/workflows 파일 등록을 GitHub가 거절했습니다. 저장소 소스 공개와 로컬 검증에는 영향이 없습니다.

verify.yml은 검증 절차를 구성한 템플릿입니다. workflow 파일을 쓸 수 있는 인증으로 다음 위치에 복사해 커밋하면 실행됩니다.

```powershell
New-Item -ItemType Directory -Force .github/workflows
Copy-Item ci/verify.yml .github/workflows/verify.yml
git add .github/workflows/verify.yml
git commit -m "Enable addon CI"
git push
```

토큰을 소스·설정·대화에 붙여 넣지 않습니다. 토큰 scope 확장은 GitHub 인증 절차에서 별도로 처리합니다. 실제 Actions가 성공하기 전까지 템플릿을 CI 통과로 표시하지 않습니다.

수동 대체 명령은 npm ci --ignore-scripts, npm run verify와 루트 package 도구입니다. 로컬 오프라인 QA, 설치된 TomTom을 사용한 추가 QA, 깨끗한 Git 체크아웃의 벤더 해시/빌드는 확인했습니다. Linux Actions의 실제 실행 결과는 아직 없습니다.
