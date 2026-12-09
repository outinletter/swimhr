# SwimHR 진행 상황

## 현재 상태
- 1.0.1(10) TestFlight 업로드(처리 대기): 워치 운동 화면에서 지표(시간·거리)와 심박 범위 바를 한 페이지로 통합. 미커밋.
- 워치: 시작·화면 일시정지 동작 확인. 크라운+측면 버튼은 기본 운동 앱도 안 됨(기기 문제). 방수 잠금·분석 화면 미확인.

## 다음 할 일
- [ ] 워치에서 방수 잠금·분석 화면 확인, alert의 state 번호 확보 (SwimHRWatch/WorkoutManager.swift)
- [ ] 실기기에서 시작 확인, 실패 시 alert 문구 확보 (SwimHRWatch/WorkoutManager.swift)
- [ ] 운동 앱의 목표(시간·거리·kcal), 자동 세트·휴식 표시 (SwimHRWatch/)
- [ ] 인터벌·휴식 타이머, 페이스 알림 (SwimHRWatch/)
- [ ] 아이폰 설치 후 기간 선택·분석 화면 확인 (SwimHR/AnalysisView.swift)
- [ ] 영법별 집계 (SwimHR/SwimStore.swift)
- [ ] 아이폰 언어 설정 워치 동기화 (SwimHRWatch/)
- [ ] 개인정보 처리방침 페이지 swimhr.html 작성

## 주의사항 / 결정된 사항
- 목록 삭제: swipe 버튼에 .destructive role을 쓰면 확인 전에 행이 사라져 확인창이 닫힘. tint(.red)+alert 유지.
- App Store Connect 앱 등록됨(SKU swimhr, 기본 언어 en-US). 업로드: build/ExportOptions.plist로 xcodebuild -exportArchive. 다음 업로드 때 CURRENT_PROJECT_VERSION 올릴 것.
- 분석 지표(SwimHR/Analytics.swift): TRIMP=Banister(평균 심박, 계수 1.92), ACWR=7일/28일 주평균(0.8–1.3 최적), CSS=(T400−T200)/2, 디커플링=전·후반 m/심박 차이(5% 기준). 안정 심박·CSS 기록은 설정에서 입력.
- iPhone 앱 언어(시스템/영/일/중)는 앱 내 설정. 문자열은 tr()과 SwimHR/Localization.swift 사전으로 번역(새 문구 추가 시 ja·zh도 추가). 워치 앱은 Localizable.xcstrings로 시스템 언어를 따름.
- 아이콘 v5(흰 바탕+하트+물결)는 건강 앱과 비슷해 심사 5.2.5 반려 위험 있음. 반려 시 바탕색·하트 위치 변경. 원본 SVG는 design/.
- iPhone UI는 건강 앱 스타일: HealthCard·MetricTile(SwimHR/HealthCard.swift) 재사용.
- 이름 SwimHR: App Store 검색(us/kr)에서 동일 이름 없음(2026-11-27). 표시명 부제 "Swim Heart Rate" 권장.
- 심박 회복 = 세그먼트(세트) 종료 시점과 60초 뒤 심박 차이. 샘플이 ±20초 안에 없으면 생략.
- 랩 길이 25 yd는 22.86 m로 저장.

## 최근 세션 로그
- 2026-12-09 — 워치 SessionView 지표+심박 페이지 통합, 1.0.1(10) 업로드 / 커밋·워치 화면 확인 남음
- 2026-12-04 — 삭제 확인창이 바로 닫히는 문제 수정, 1.0.1(9) 업로드, 커밋·푸시 / 화면 확인 남음
- 2026-12-04 — 삭제 확인창을 항목에 연결, 분석 칸 모서리 수정, 설치, 1.0.1(8) 업로드, 커밋·푸시 / 화면 확인 남음
- 2026-12-04 — 1.0.1(7) 업로드, 커밋·푸시 / 아이폰 화면·워치 확인 남음
- 2026-12-04 — 아이폰 요약 화면 간소화(거리+차트 카드, 시간·페이스·심박, 칼로리·부하는 분석으로), 설치 / 화면 확인 남음
- 2026-12-04 — 아이폰 비교 화살표를 위/아래로 변경, 설치. 크라운+측면 버튼은 기본 운동 앱도 안 됨(기기 문제) / 워치 확인 남음
- 2026-12-04 — 1.0.1(6) 업로드, 커밋·푸시 / 워치 확인 남음
- 2026-12-04 — 잠금·일시정지 수정, 오픈 워터 삭제, 워치 분석 화면, 빌드 통과 / 업로드·기기 확인 남음
- 2026-12-04 — 아이폰 설치, 1.0.1(5) TestFlight 업로드, 커밋·푸시 / 워치 실기기 확인 남음
- 2026-12-04 — 워치 시작 실패 대응·운동 앱 방식 UI·워치 번역, 빌드 통과 / 설치·실기기 확인 남음
- 2026-11-28 — 워치 표준 컨트롤(워터락·Split·일시정지·종료, 가로=컨트롤/세로=지표), 데모 모드·SwimHRWatchUITests(스크린샷용), 아이폰 광고 스크린샷(ko 한국어, en/ja/zh 영어) 업로드 / 푸시함(489237e), zh 포함 4개 언어 스크린샷 완료 / Xcode Cloud 워크플로(Default: Test watchOS SwimHRWatchScreenshots + Archive iOS) 생성, 워치 스크린샷 3장 업로드(모든 언어 공통), 1.0(4) 업로드 / 1.0(4) 심사 제출함(WAITING_FOR_REVIEW), 빌드 번호 4 미커밋
