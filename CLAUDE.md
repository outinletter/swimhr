# SwimHR

## 개요·기술 스택
- 수영 전용 Apple Watch 앱과 iPhone 분석 앱. 핵심은 운동 중 최소~최대 심박 범위 바에 현재 심박을 점으로 표시하는 화면.
- SwiftUI, iOS 17+ / watchOS 10+, HealthKit(HKWorkoutSession·HKLiveWorkoutBuilder, swimming).
- 상태: ObservableObject(WorkoutManager, SwimStore). 로컬 DB 없음, 데이터는 HealthKit에만 저장.
- 프로젝트는 폴더 동기화 그룹(objectVersion 77)으로 손으로 작성함. 새 파일은 폴더에 만들기만 하면 됨.

## 폴더 구조
```
SwimHR/        iPhone 앱: SwimStore(HealthKit 조회·분석), 목록·상세 화면
SwimHRWatch/   Watch 앱: WorkoutManager(운동 세션), Start/Session/Summary 화면
Shared/        두 타깃 공용: HRRangeBar, HRZone, SwimFormat
SwimHR.entitlements, SwimHRWatch.entitlements, SwimHRWatch-Info.plist(workout-processing)
```

## 규칙
- 오프라인 전용. 외부 API·서버·광고·분석 SDK 없음.
- 물속 심박 노이즈는 SwimFormat.plausibleHR 범위로 거른다.
- 번들 ID: com.addvalue.swimhr, Watch는 com.addvalue.swimhr.watchkitapp. 팀 A7QB8PT33N.

## 명령어
- 스킴: SwimHR (Watch 타깃 SwimHRWatch가 의존성으로 함께 빌드·임베드됨)
- 빌드: `xcodebuild -project SwimHR.xcodeproj -scheme SwimHR -destination 'generic/platform=iOS' -quiet CODE_SIGNING_ALLOWED=NO build`

## App Store
- ASC 앱 6840049935 (기본 언어 한국어), 카테고리 건강 및 피트니스 / 스포츠, 연령 4+, 저작권 "2026 BS Jeon", 앱 프라이버시: 수집 없음
