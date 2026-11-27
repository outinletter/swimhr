# SwimHR 진행 상황

## 현재 상태
- iPhone + Watch 두 타깃 생성, 서명 없이 기기용 빌드 통과(경고 0).
- 팀 A7QB8PT33N, 번들 com.addvalue.swimhr로 서명 빌드 후 iPhone 16 Pro에 설치(2026-11-27). 화면·워치 설치 미확인. 앱 아이콘 적용(design/v5.png).
- git init만 했고 커밋 없음.

## 다음 할 일
- [ ] 실기기 설치 후 수영 세션·심박 범위 바 동작 확인 (SwimHRWatch/SessionView.swift)
- [ ] 인터벌·휴식 타이머, 페이스 알림 (SwimHRWatch/)
- [ ] 아이폰 설치 후 기간 선택·분석 화면 확인 (SwimHR/AnalysisView.swift)
- [ ] 영법별 집계 (SwimHR/SwimStore.swift)
- [ ] 워치 앱 번역, 언어 설정 워치 동기화 (SwimHRWatch/)
- [ ] 개인정보 처리방침 페이지 swimhr.html 작성

## 주의사항 / 결정된 사항
- App Store Connect 앱 등록됨(SKU swimhr, 기본 언어 en-US). 업로드: build/ExportOptions.plist로 xcodebuild -exportArchive. 다음 업로드 때 CURRENT_PROJECT_VERSION 올릴 것.
- 분석 지표(SwimHR/Analytics.swift): TRIMP=Banister(평균 심박, 계수 1.92), ACWR=7일/28일 주평균(0.8–1.3 최적), CSS=(T400−T200)/2, 디커플링=전·후반 m/심박 차이(5% 기준). 안정 심박·CSS 기록은 설정에서 입력.
- iPhone 앱 언어(시스템/영/일/중)는 앱 내 설정. 문자열은 tr()과 SwimHR/Localization.swift 사전으로 번역(새 문구 추가 시 ja·zh도 추가). 워치 앱은 아직 영어만.
- 아이콘 v5(흰 바탕+하트+물결)는 건강 앱과 비슷해 심사 5.2.5 반려 위험 있음. 반려 시 바탕색·하트 위치 변경. 원본 SVG는 design/.
- iPhone UI는 건강 앱 스타일: HealthCard·MetricTile(SwimHR/HealthCard.swift) 재사용.
- 이름 SwimHR: App Store 검색(us/kr)에서 동일 이름 없음(2026-11-27). 표시명 부제 "Swim Heart Rate" 권장.
- 심박 회복 = 세그먼트(세트) 종료 시점과 60초 뒤 심박 차이. 샘플이 ±20초 안에 없으면 생략.
- 랩 길이 25 yd는 22.86 m로 저장.

## 최근 세션 로그
- 2026-11-28 — 워치 표준 컨트롤(워터락·Split·일시정지·종료, 가로=컨트롤/세로=지표), 데모 모드·SwimHRWatchUITests(스크린샷용), 아이폰 광고 스크린샷(ko 한국어, en/ja/zh 영어) 업로드 / 푸시함(489237e), zh 포함 4개 언어 스크린샷 완료 / Xcode Cloud 워크플로(Default: Test watchOS SwimHRWatchScreenshots + Archive iOS) 생성, Build 1 실행 중 / 결과 첨부에서 워치 스크린샷 받아 업로드 후 제출
- 2026-11-28 — 심사 준비: 처리방침 swimhr.html 게시, 설정에 처리방침 링크·의료기기 아님 문구, PrivacyInfo, 암호화 키, 1.0(3) 업로드, ASC 메타·심사 메모 입력 / 무료·전체 지역, 빌드 3 연결 / 스크린샷 받으면 업로드 후 제출
- 2026-11-28 — 목록을 기본 List로 전환(swipeActions·contextMenu 삭제, 확인창 유지, 빈 상태 ContentUnavailableView, 오류 alert, 설정 Done 위치), SwipeToDelete.swift 삭제, 설치함 / 화면 확인 남음
- 2026-11-28 — 스와이프 끝에 상세 화면이 열리던 문제: NavigationLink를 탭 제스처+navigationDestination으로 교체, 설치함 / 화면 확인 남음
- 2026-11-28 — 스와이프 중 상세 화면으로 넘어가는 문제 수정(드래그 중·열린 상태에서 행 탭 차단), 빌드 통과 / 설치함 / 화면 확인 남음
- 2026-11-28 — 기록 스와이프 삭제(SwimHR/SwipeToDelete.swift, 확인창 후 HealthKit 삭제) 추가, 설치 / 화면 확인·커밋 남음
- 2026-11-28 — 원색을 파스텔 팔레트(Shared/Pastel.swift)로 교체, 아이폰 설치 / 화면 확인·커밋 남음
- 2026-11-28 — Bundle ID com.addvalue.swimhr로 수정, 새 ASC 앱(6840049935) 등록·tester 그룹·1.0(2) 업로드 / 예전 앱(6839938740) 정리·기기 확인 남음
- 2026-11-27 — 워치 가로 스와이프 컨트롤, 첫 커밋(3836dbb), 1.0(3) 업로드 / 원격 저장소 없음·기기 확인 남음
- 2026-11-27 — 상세 화면 디자인 개선(단위 소문자, 비교 카드 재배치, 심박 Min/Avg/Max), 1.0(2) TestFlight 업로드 / 화면 확인 남음
- 2026-11-27 — ASC 앱 등록, 1.0(1) TestFlight 업로드 / 처리 완료·수출 규정 답변 확인 남음
- 2026-11-27 — 기간 선택·이전 기간 비교, 분석 화면(ACWR·CSS·추세·PB), 상세 비교·디커플링 추가, 빌드 통과 / 설치 안 함
- 2026-11-27 — 설정에 언어 선택(영·일·중) 추가, 아이폰 재설치 / 워치 번역 남음
- 2026-11-27 — 아이콘 시안 v1~v5 제작, v5 적용 후 아이폰 재설치 / 워치 설치 확인 남음
- 2026-11-27 — iPhone 앱을 건강 앱 스타일 카드 UI로 개편(요약·하이라이트·상세 카드), 재설치 / 화면 확인 남음
- 2026-11-27 — 팀·번들 ID 설정, 아이폰 설치 / 워치 설치·화면 확인 남음
- 2026-11-27 — 프로젝트 생성, Watch 세션·심박 범위 바·iPhone 분석(랩/SWOLF/구간/회복) 구현, 빌드 통과 / 실기기 확인 남음
