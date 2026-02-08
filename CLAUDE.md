# CLAUDE.md - Goodmorning: 전화 한 통으로 시작하는 하루

## Project Overview
- **제품**: 알람 → 전화벨 → AI 음성 브리핑 iOS 앱
- **스택**: Flutter 3.38 (iOS) + Riverpod + TTS/STT + Claude API
- **MVP 스펙**: `docs/plans/2026-02-06-goodmorning-mvp-design.md` 참조
- **한국어로 응답한다**
- **로그인 없음** — 모든 설정은 로컬 저장

---

## Architecture Principles (클린 아키텍처)

### 레이어 분리 원칙
```
lib/features/      → Presentation Layer (화면, 위젯, 상태)
lib/core/services/ → Application Layer (비즈니스 로직, 외부 서비스 통합)
lib/core/models/   → Domain Layer (데이터 모델)
ios/Runner/        → Platform Layer (iOS 네이티브 코드)
```

### 핵심 규칙
- **Feature-First 구조**: 기능별 폴더 (alarm, call, briefing, settings, onboarding)
- **의존성 방향**: UI → Service → Model. 역방향 의존 금지
- **단일 책임**: 하나의 파일은 하나의 명확한 역할만. 200줄 초과 시 분리 검토
- **Platform Channel 격리**: iOS 네이티브 코드는 `ios/Runner/`에만, Flutter에서는 서비스로 추상화

### 상태 관리
- **Riverpod 2.0**: 전역 상태 관리 (알람 설정, 사용자 설정, 브리핑 상태)
- **SharedPreferences**: 단순 설정값 영속화 (알람 시간, 토글 상태)
- **StateNotifier 패턴**: 복잡한 상태 변이 (통화 상태 머신)

### 디자인 시스템
- **다크 모드 기본**: 아침에 눈이 편하도록
- **큰 글씨 + 높은 대비**: 잠에서 덜 깬 상태에서도 인지 가능
- **최소 터치**: 핵심 인터랙션은 1 제스처
- **소리 우선**: 시각 정보는 보조, 음성이 메인

---

## Development Workflow (개발 워크플로우)

### 철칙: Plan → Task Master → Focus → Verify

1. **Plan First**: 코드 작성 전 반드시 설계/플랜 수립. 복잡한 기능은 `docs/plans/`에 문서화
2. **Task Master**: 플랜 확정 후 TaskCreate로 작업 항목 분해. 의존성(blockedBy) 명시 필수
3. **One Task Focus**: 한 번에 하나의 태스크에만 집중. 멀티태스킹 금지
4. **Test First (TDD)**: 구현 전 테스트 코드 작성 → 실패 확인 → 구현 → 통과 확인
5. **Self-Verify**: 완료 선언 전 반드시 테스트 실행 + 빌드 확인. "될 것 같다" 금지

### 의존성 관리 체크리스트
- [ ] 새 패키지 추가 전: 기존 의존성으로 해결 가능한지 먼저 확인
- [ ] pubspec.yaml 변경 시: `flutter pub get` 실행 확인
- [ ] iOS 네이티브 의존성: Podfile에 명시, `pod install` 확인
- [ ] 순환 의존성 금지: import 경로가 순환하지 않는지 확인
- [ ] 타입 안전성: `dynamic` 사용 최소화, 공유 타입은 `core/models/`에 정의

### 테스트 전략
- **단위 테스트**: core/services/ 내 모든 서비스 로직 (Flutter test)
- **위젯 테스트**: 각 화면의 UI 상태 (로딩/에러/빈/성공)
- **통합 테스트**: 알람 설정 → 트리거 → 브리핑 플로우
- **자체 검증**: `flutter analyze` 통과 + `flutter build ios` 성공을 커밋 전 필수 확인

---

## Token Optimization (토큰 최적화)

### Claude Code 세션 최적화
- 대용량 코드는 구조만 먼저 파악, 필요한 부분만 선택적 읽기
- 중간 결과물은 스크래치패드 디렉토리에 저장, 최종 결과만 응답에 포함
- 반복 분석 시 이전 결과를 재활용, 불필요한 재계산 회피

### 제품 내 LLM 토큰 최적화
- **브리핑 데이터는 구조화하여 전달** — 원본 데이터 대신 요약/구조체
- **프롬프트 캐싱** — Claude API prompt caching 활용 (시스템 프롬프트 고정)
- **비용 목표**: 브리핑 스크립트 생성 ~10원/요청, 추가 대화 ~7원/턴

---

## Current MVP Status (현재 진행 상태)

### 구현 완료 (Phase 1)
- [x] Flutter 프로젝트 초기화 (iOS 타겟, Flutter 3.38)
- [x] 직군별 스킬 파일 설정 (.claude/skills/ 11개)
- [x] MVP 설계 문서 작성 (PM 주도 전 직군 논의)
- [x] 앱 기본 구조 (Riverpod + GoRouter + 다크 테마)
- [x] 홈 화면 (알람 시간 표시, ON/OFF, 반복 요일, 시간 피커)
- [x] 설정 화면 (브리핑 소스 토글, 목소리 선택, 인사말 스타일)
- [x] 로컬 알림 + 알람 스케줄링 서비스 (flutter_local_notifications)
- [x] 전화 수신 UI (펄스 애니메이션 + 수락/거절) + 통화 중 화면 (실시간 자막)
- [x] TTS 서비스 (flutter_tts, 한국어, 남/여 음성, 속도 조절)
- [x] STT 서비스 (speech_to_text, 한국어 음성 인식)
- [x] 날씨 서비스 (Open-Meteo API, 위치 기반, 캐싱)
- [x] 캘린더 서비스 (device_calendar, 오늘 일정 조회)
- [x] 브리핑 스크립트 생성 서비스 (로컬 템플릿 + Claude API 옵션)
- [x] 전화 시뮬레이션 서비스 (CallService: 벨소리→수락→브리핑→듣기→종료 상태 머신)
- [x] 온보딩 플로우 (환영→권한 요청→완료, 3단계)
- [x] flutter analyze 0 이슈 + flutter build ios 성공 (26.9MB)

### 다음 단계 (Phase 2)
- [ ] 실기기 테스트 (시뮬레이터→실 iPhone 전환)
- [ ] 전화벨 사운드 에셋 추가 (assets/sounds/ringtone.mp3)
- [ ] Claude API 키 관리 (서버 프록시 또는 환경 설정)
- [ ] 뉴스 API 연동
- [ ] 리마인더 연동
- [ ] 브리핑 히스토리 (로컬 저장)
- [ ] iOS Shortcuts 연동 (App Intents)
- [ ] 클라우드 TTS 전환 (더 자연스러운 음성)

### 알려진 이슈 / 기술 부채
- **iOS 백그라운드 알람**: Local Notification의 커스텀 사운드 30초 제한 → 대응 필요
- **CallKit 미사용**: VoIP 앱이 아니므로 커스텀 전체화면 UI로 대체
- **TTS 자연스러움**: MVP는 온디바이스, Phase 2에서 클라우드 TTS 전환

---

## Skill-Based Orchestration (스킬 기반 오케스트레이션)

이 프로젝트는 `.claude/skills/` 하위에 정의된 전문 직군별 스킬을 활용하여 작업한다.

### 핵심 스킬 (제품 리더십)

| 스킬 | 담당 영역 | 핵심 역할 |
|------|-----------|-----------|
| `product-owner` | 제품 전략, 우선순위, Wow Moment 결정 | **모든 기능의 GO/NO-GO 결정권자** |
| `product-designer` | UI/UX, 디자인 시스템, 사용자 경험 | **시각적 품질 & 인터랙션 설계** |

### 전문 직군 스킬

| 스킬 | 담당 영역 | 주요 파일 |
|------|-----------|-----------|
| `frontend-dev` | Flutter 위젯, 상태 관리, 화면 | lib/features/, lib/core/theme/ |
| `backend-dev` | API 설계, 서버 로직, 보안 | 서버 프록시 API |
| `ai-agent-dev` | TTS/STT, Claude 통합, 브리핑 생성 | lib/core/services/tts,stt,briefing |
| `data-analyst` | 사용 패턴 분석, 개인화 | 브리핑 최적화 |
| `marketer` | 제품 포지셔닝, 사용자 시나리오, 카피 | UI 텍스트, 온보딩 |
| `qa-engineer` | 테스트 전략, 품질 보증, 빌드 검증 | test/, 빌드 파이프라인 |

### 오케스트레이션 규칙
1. 작업 시작 시 해당 직군 스킬을 먼저 로드하여 기준 확인
2. 복합 작업은 관련 스킬을 순차 참조 (예: UI 개발 = product-designer → frontend-dev → qa-engineer)
3. 스킬 간 충돌 시 클린 아키텍처 원칙이 우선
4. **UI/UX 관련 작업은 반드시 `product-designer` 스킬 참조**
5. **새 기능 기획/우선순위 결정은 `product-owner` 스킬 기준 적용**

---

## Innovation Workflow (혁신 개발 사이클)

모든 요구사항과 아이디어는 아래 사이클을 따른다. **문제 최우선, Wow Moment 추구**가 핵심 원칙이다.

```
┌─────────────────────────────────────────────────────────────────┐
│ 1. 결핍 고민 → 2. 문제 발굴 → 3. 솔루션 아이디에이션            │
│ → 4. Wow & Impact 판단 → 5. 전문 직군 논의                      │
│ → 6. 혁신적 방법 강구 → 7. 구현 & 테스트                        │
│ → 8. 개선안 도출 → 9. 회고 → 10. 다시 플랜!                     │
└─────────────────────────────────────────────────────────────────┘
```

### Wow Moment 기준
- 사용자가 "이게 되네?!" 하고 감탄하는 순간
- 경쟁 제품에서 볼 수 없는 차별화된 경험
- 입소문이 날 만한 "한 장면"

---

## File Conventions (파일 규칙)

| 경로 | 용도 |
|------|------|
| `docs/plans/` | 설계 문서, 플랜 |
| `lib/features/` | Feature별 화면, 위젯, 모델, 서비스 |
| `lib/core/services/` | 공유 서비스 (TTS, STT, API, 알림) |
| `lib/core/models/` | 공유 데이터 모델 |
| `lib/core/theme/` | 앱 테마 (다크 모드) |
| `lib/core/constants/` | 상수 정의 |
| `ios/Runner/` | iOS 네이티브 코드 |
| `test/` | 테스트 코드 (unit, widget, integration) |
| `assets/` | 에셋 (소리, 이미지) |
| `.claude/skills/` | 스킬 기반 오케스트레이션 정의 |

---

## Commands (자주 쓰는 명령어)

```bash
flutter run                  # iOS 시뮬레이터에서 실행
flutter build ios            # iOS 빌드
flutter analyze              # 정적 분석 (lint)
flutter test                 # 전체 테스트 실행
flutter pub get              # 의존성 설치
flutter pub add <package>    # 패키지 추가
cd ios && pod install && cd ..  # CocoaPods 의존성 설치
```
