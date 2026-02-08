# DayFriend MVP 설계 — PM 주도 전 직군 논의 결과

> 작성일: 2026-02-06
> 참여 직군: Product Owner, Product Designer, Flutter Dev, AI Agent Dev, Backend Dev, QA Engineer

---

## 1. PO: 문제 정의 & Wow Moment

### 결핍 고민

```
사용자는 아침에 일어나서:
- 알람을 끄고 → 캘린더 앱 → 날씨 앱 → 뉴스 앱을 순회하며 하루를 파악
- 귀찮고 시간이 걸리며, 아직 눈도 제대로 안 떠진 상태에서 화면을 봐야 함
- 누군가가 전화해서 "좋은 아침! 오늘 일정은~" 해주면 좋겠다는 니즈
```

### 문제 정의

```
아침에 일어난 사용자는
하루를 시작하기 위해 여러 정보를 확인하려고 할 때
눈이 안 떠진 상태에서 여러 앱을 돌아다녀야 하기 때문에
귀찮음과 정보 과부하를 경험한다.
```

### Wow Moment 정의

> "알람이 전화처럼 울려서 받았더니, 친구처럼 '좋은 아침이에요~ 오늘 11시에 미팅 있고, 비 올 수 있으니 우산 챙기세요~' 하고 말해주는 거야?!"

- **3초 가치**: 전화 받는 순간 → 바로 음성 브리핑 시작 → "이게 되네?!"
- **자랑 포인트**: "내 알람이 전화처럼 와서 오늘 일정을 알려줘"
- **10배 개선**: 앱 5개 돌아다니기 vs 전화 한 통으로 끝

### 핵심 가치 한 줄

```
DayFriend = "전화 한 통으로 시작하는 하루"
```

### GO/NO-GO 판단: GO ✅

| 기준 | 점수 | 이유 |
|------|------|------|
| Reach | 8/10 | 스마트폰 사용자 누구나 |
| Impact | 9/10 | 매일 아침 반복되는 니즈 |
| Wow Factor | 3x | 전화 받듯 알람 → 음성 브리핑 = 강력한 WOW |
| Effort | 7/10 | iOS 네이티브 연동 필요 |
| **Priority** | **30.8** | **(8 × 9 × 3) / 7** |

---

## 2. Product Designer: UX 플로우 & 디자인

### 사용자 여정 (User Journey)

```
[최초 설정] → [매일 아침] → [브리핑 후]

1. 최초 설정 (1회)
   ├─ 앱 실행 → 환영 화면
   ├─ 알람 시간 설정 (시/분 피커)
   ├─ 정보 소스 선택 (토글)
   │   ├─ 📅 오늘 일정 (캘린더)
   │   ├─ ☀️ 날씨
   │   ├─ 📰 뉴스 헤드라인
   │   └─ ✅ 리마인더/할 일
   ├─ 목소리 선택 (남성/여성 미리듣기)
   ├─ 권한 요청 (알림, 캘린더, 위치, 마이크)
   └─ "내일부터 깨워줄게요!" 확인

2. 매일 아침
   ├─ 설정 시간 → 전화벨 소리 + 전화 수신 UI
   ├─ 유저: 슬라이드로 "전화 받기"
   ├─ AI: "좋은 아침이에요! 잘 주무셨어요?"
   ├─ 유저: "응" / "어" / 아무 말
   ├─ AI: "오늘은 11시에 팀 미팅이 있고요,
   │        오후 3시부터 비가 올 수 있으니 우산 챙기세요.
   │        뉴스에서는..."
   ├─ 유저: 추가 질문 가능 ("몇 도야?")
   └─ AI: 답변 후 "좋은 하루 보내세요!" → 통화 종료

3. 브리핑 후
   └─ 브리핑 요약 카드 (텍스트로도 확인 가능)
```

### 핵심 화면 (4개)

#### Screen 1: 홈 (알람 대시보드)
```
┌─────────────────────────┐
│                         │
│     🌅 DayFriend        │
│                         │
│    ┌─────────────────┐  │
│    │   07 : 30       │  │
│    │   AM            │  │
│    │   [알람 ON/OFF]  │  │
│    └─────────────────┘  │
│                         │
│   다음 알람까지 7시간 23분  │
│                         │
│   ─────────────────     │
│   오늘 브리핑 요약        │
│   • 미팅 2건            │
│   • 맑음 → 오후 비       │
│   • 주요 뉴스 3건        │
│                         │
│   [⚙️ 설정]             │
└─────────────────────────┘
```

#### Screen 2: 전화 수신 UI (알람 트리거)
```
┌─────────────────────────┐
│                         │
│                         │
│      DayFriend          │
│      모닝콜             │
│                         │
│         🌅              │
│                         │
│                         │
│                         │
│                         │
│  ❌ 거절    📞 수락      │
│  (다시 알림)  (슬라이드)  │
│                         │
└─────────────────────────┘
```

#### Screen 3: 통화 중 (브리핑)
```
┌─────────────────────────┐
│                         │
│    DayFriend            │
│    통화 중 02:34        │
│                         │
│    ┌─────────────────┐  │
│    │ 🔊 실시간 자막   │  │
│    │                 │  │
│    │ "오늘 11시에     │  │
│    │  팀 미팅이       │  │
│    │  있어요..."      │  │
│    └─────────────────┘  │
│                         │
│    🎤 듣는 중...        │
│                         │
│    [📞 통화 종료]       │
│                         │
└─────────────────────────┘
```

#### Screen 4: 설정
```
┌─────────────────────────┐
│  ← 설정                 │
│                         │
│  알람 시간              │
│  [07:30 AM     ▼]      │
│                         │
│  반복                   │
│  월 화 수 목 금 토 일    │
│  ●  ●  ●  ●  ●  ○  ○   │
│                         │
│  ─── 브리핑 내용 ───     │
│  📅 캘린더 일정    [ON]  │
│  ☀️ 날씨 정보     [ON]  │
│  📰 뉴스 헤드라인  [ON]  │
│  ✅ 리마인더       [ON]  │
│                         │
│  ─── 목소리 ───         │
│  ○ 여성 목소리  [▶ 미리듣기]│
│  ● 남성 목소리  [▶ 미리듣기]│
│                         │
│  ─── 인사말 스타일 ───   │
│  ● 친근한 (반말)         │
│  ○ 정중한 (존댓말)       │
│                         │
└─────────────────────────┘
```

### 디자인 원칙

- **다크 모드 기본**: 아침에 눈이 편하도록
- **최소 터치**: 전화 받기 = 1 제스처, 설정 = 토글
- **큰 글씨**: 눈이 안 떠진 상태에서도 읽을 수 있도록
- **촉각 피드백**: 전화 받기 시 햅틱
- **소리 우선**: 시각 정보는 보조, 음성이 메인

---

## 3. Flutter Dev: 앱 아키텍처

### 프로젝트 구조

```
lib/
├── main.dart                    # 앱 엔트리포인트
├── app.dart                     # MaterialApp + 라우팅
│
├── features/                    # Feature-first 구조
│   ├── alarm/
│   │   ├── models/              # AlarmSettings 모델
│   │   ├── services/            # 알람 스케줄링 서비스
│   │   ├── screens/             # 알람 설정 화면
│   │   └── widgets/             # 시간 피커 등
│   │
│   ├── call/
│   │   ├── screens/             # 전화 수신 UI, 통화 중 UI
│   │   ├── services/            # 전화 시뮬레이션 서비스
│   │   └── widgets/             # 슬라이드 버튼, 통화 타이머
│   │
│   ├── briefing/
│   │   ├── models/              # BriefingContent 모델
│   │   ├── services/            # 브리핑 내용 조합 서비스
│   │   ├── screens/             # 브리핑 요약 화면
│   │   └── widgets/             # 요약 카드
│   │
│   ├── settings/
│   │   ├── models/              # UserPreferences 모델
│   │   ├── screens/             # 설정 화면
│   │   └── widgets/             # 토글, 목소리 선택
│   │
│   └── onboarding/
│       ├── screens/             # 온보딩 플로우
│       └── widgets/             # 권한 요청 UI
│
├── core/
│   ├── services/
│   │   ├── tts_service.dart     # Text-to-Speech 엔진
│   │   ├── stt_service.dart     # Speech-to-Text 엔진
│   │   ├── weather_service.dart # 날씨 API
│   │   ├── news_service.dart    # 뉴스 API
│   │   ├── calendar_service.dart# 디바이스 캘린더 접근
│   │   ├── reminder_service.dart# 디바이스 리마인더 접근
│   │   └── notification_service.dart # 로컬 알림
│   │
│   ├── models/
│   │   └── app_models.dart      # 공유 데이터 모델
│   │
│   ├── theme/
│   │   └── app_theme.dart       # 다크 테마 정의
│   │
│   ├── constants/
│   │   └── app_constants.dart   # 상수 정의
│   │
│   └── utils/
│       └── platform_channel.dart # iOS 네이티브 통신
│
├── ios/                         # iOS 네이티브 코드
│   └── Runner/
│       ├── AppIntents/          # App Intents (Shortcuts 연동)
│       ├── CallManager/         # 전화 시뮬레이션 (CallKit 대안)
│       └── AudioManager/        # 전화벨 소리 관리
│
test/
├── unit/                        # 단위 테스트
├── widget/                      # 위젯 테스트
└── integration/                 # 통합 테스트
```

### 상태 관리

- **Riverpod 2.0**: 전역 상태 관리 (알람 설정, 사용자 설정)
- **SharedPreferences**: 단순 설정값 영속화 (알람 시간, 토글 상태)
- **로컬 저장**: 브리핑 히스토리 (SQLite via drift 또는 Hive)

### 핵심 Flutter 패키지

| 패키지 | 용도 |
|--------|------|
| `flutter_riverpod` | 상태 관리 |
| `flutter_local_notifications` | 알람 알림 |
| `flutter_tts` | TTS 엔진 (온디바이스) |
| `speech_to_text` | STT 엔진 |
| `device_calendar` | 캘린더 접근 |
| `geolocator` + `geocoding` | 위치 서비스 |
| `shared_preferences` | 로컬 설정 저장 |
| `go_router` | 화면 전환 라우팅 |
| `audioplayers` | 전화벨 소리 재생 |
| `vibration` | 햅틱 피드백 |

### iOS 네이티브 연동 (Platform Channel)

```dart
// Flutter → iOS 네이티브 통신
class DayFriendPlatform {
  static const channel = MethodChannel('com.dayfriend/native');

  // Shortcuts 등록
  Future<void> registerShortcut() => channel.invokeMethod('registerShortcut');

  // 전화벨 소리 재생 (시스템 볼륨)
  Future<void> playRingtone() => channel.invokeMethod('playRingtone');

  // 전화벨 중지
  Future<void> stopRingtone() => channel.invokeMethod('stopRingtone');
}
```

---

## 4. AI Agent Dev: TTS/STT & 브리핑 생성

### 브리핑 생성 파이프라인

```
알람 트리거 (5초 전)
  → 디바이스 데이터 수집 (캘린더, 리마인더)
  → 외부 API 호출 (날씨, 뉴스)
  → Claude API로 자연스러운 브리핑 스크립트 생성
  → TTS 엔진으로 음성 합성
  → 유저가 전화 받으면 재생 시작
```

### Claude API 활용 (브리핑 스크립트 생성)

```
시스템 프롬프트:
"당신은 DayFriend의 모닝콜 AI입니다.
사용자에게 아침 인사를 하고, 오늘의 정보를 자연스럽고 따뜻한 말투로 전달합니다.
- 인사말로 시작 (시간대에 맞는 적절한 인사)
- 중요도 순으로 정보 전달
- 짧고 핵심만 (전체 2분 이내)
- {tone} 말투 사용"

사용자 데이터 → Claude → 스크립트:
"좋은 아침이에요! 잘 주무셨어요?
오늘 일정을 알려드릴게요. 11시에 팀 미팅이 있고, 3시에 디자인 리뷰가 있어요.
날씨는 오전엔 맑지만, 오후 3시부터 비 소식이 있으니 우산 챙기시는 게 좋겠어요.
뉴스에서는 AI 관련 새로운 정책이 발표됐다고 하네요.
좋은 하루 보내세요!"
```

### TTS 전략

**Phase 1 (MVP)**: 온디바이스 TTS
- `flutter_tts` (iOS AVSpeechSynthesizer)
- 한국어 지원, 남/여 음성 선택
- 무료, 오프라인 가능, 지연 없음
- 단점: 자연스러움 제한적

**Phase 2 (개선)**: 클라우드 TTS
- OpenAI TTS API 또는 Clova Voice
- 훨씬 자연스러운 음성
- 비용 발생, 네트워크 필요

### STT 전략 (사용자 응답 인식)

- `speech_to_text` 패키지 (iOS Speech Framework)
- 간단한 응답 인식: "응", "어", "알겠어", "더 알려줘"
- 복잡한 질문은 Claude API로 전달하여 답변 생성

### 대화 플로우

```
STATE MACHINE:

[RINGING] → 유저 수락 → [GREETING]
[GREETING] → AI 인사 → STT 대기 → 유저 응답 → [BRIEFING]
[BRIEFING] → 정보 전달 (TTS) → [LISTENING]
[LISTENING] → 유저 추가 질문? → Yes → Claude API → TTS → [LISTENING]
                                → No (침묵 3초) → [CLOSING]
[CLOSING] → "좋은 하루 보내세요!" → [END]
[END] → 요약 카드 저장 → 홈 화면
```

---

## 5. Backend Dev: 서버 & API

### MVP 아키텍처: 서버리스 / 최소 백엔드

로그인 없음 → 서버 부담 최소화. 대부분의 로직은 클라이언트에서 처리.

**서버가 필요한 부분:**
1. **날씨 API 프록시** — API 키 보호
2. **뉴스 API 프록시** — API 키 보호
3. **Claude API 프록시** — API 키 보호 + 프롬프트 관리

### API 설계

```
# 날씨 조회
GET /api/weather?lat={lat}&lon={lon}
→ { temperature, condition, hourly_forecast, rain_probability }

# 뉴스 헤드라인
GET /api/news?category={general|tech|business}
→ { headlines: [{ title, source, summary }] }

# 브리핑 스크립트 생성
POST /api/briefing
Body: {
  calendar_events: [...],
  reminders: [...],
  weather: {...},
  news: [...],
  preferences: { tone, voice_gender }
}
→ { script: "좋은 아침이에요!...", sections: [...] }

# 대화 응답 (추가 질문)
POST /api/chat
Body: { user_message, context }
→ { reply: "..." }
```

### 서버 옵션 (MVP)

**추천: Supabase Edge Functions 또는 Cloudflare Workers**
- 서버리스, 무료 티어 충분
- API 키 안전하게 보관
- 콜드 스타트 최소화

**대안: Firebase Cloud Functions**
- Google 생태계 친화적

### 보안

- API 키는 서버 사이드에서만
- 앱 → 서버 통신: HTTPS 필수
- Rate limiting: IP 기반 (분당 10회)
- 위치 정보: 서버에 저장하지 않음 (요청 시만 사용)

---

## 6. QA Engineer: 테스트 전략

### 테스트 피라미드

```
        /  수동 테스트  \         ← 실기기 테스트 (알람, 소리)
       / 위젯 테스트    \        ← UI 컴포넌트
      /  단위 테스트     \       ← 서비스 로직
```

### 핵심 테스트 시나리오

| 시나리오 | 우선순위 | 자동화 |
|---------|---------|--------|
| 알람 설정 → 시간 도달 → 알림 트리거 | P0 | 수동 |
| 전화 수신 UI → 수락 → 브리핑 시작 | P0 | 위젯 |
| TTS 재생 → 완료 → STT 활성화 | P0 | 수동 |
| 캘린더 권한 없을 때 graceful 처리 | P1 | 단위 |
| 네트워크 없을 때 오프라인 브리핑 | P1 | 단위 |
| 설정 변경 → 영속화 → 앱 재시작 후 유지 | P1 | 위젯 |
| 브리핑 스크립트 생성 (mock API) | P1 | 단위 |
| 반복 알람 (평일만) 정확히 동작 | P2 | 단위 |

### 품질 게이트

```bash
flutter analyze        # 정적 분석 통과
flutter test           # 전체 테스트 통과
flutter build ios      # iOS 빌드 성공
```

### 성능 기준

| 항목 | 목표 | 허용 한계 |
|------|------|----------|
| 앱 콜드 스타트 | < 2초 | < 4초 |
| 브리핑 생성 (API) | < 3초 | < 8초 |
| TTS 첫 음성 출력 | < 1초 | < 3초 |
| 알람 정확도 | ±5초 | ±30초 |

---

## 7. MVP 스코프 정의

### Phase 1: 핵심 루프 (Must Have)

1. ✅ 알람 시간 설정 (시/분 피커 + ON/OFF)
2. ✅ 알람 트리거 → 전화벨 소리 + 전화 수신 UI
3. ✅ 전화 받기 → AI 인사 → 브리핑 (TTS)
4. ✅ 브리핑 내용: 날씨 + 오늘 일정
5. ✅ 목소리 선택 (남/여)
6. ✅ 설정 화면 (알람, 소스 토글, 목소리)

### Phase 2: 확장 (Nice to Have)

7. 뉴스 헤드라인 포함
8. 리마인더 연동
9. 사용자 음성 응답 → 추가 질문
10. 브리핑 히스토리
11. iOS Shortcuts 자동화 연동
12. 인사말 스타일 (친근/정중)

### Phase 3: 고도화

13. 클라우드 TTS (자연스러운 음성)
14. 개인화 학습 (자주 묻는 질문 파악)
15. 위젯 (잠금 화면 브리핑 요약)

---

## 8. 기술 리스크 & 대응

| 리스크 | 심각도 | 대응 |
|--------|--------|------|
| iOS 백그라운드 알람 제한 | 높음 | Local Notification + 커스텀 사운드(30초) 활용 |
| CallKit 사용 제한 (VoIP 아닌 앱) | 높음 | CallKit 대신 커스텀 전체화면 알림 UI 구현 |
| TTS 한국어 자연스러움 | 중간 | MVP는 온디바이스, Phase 2에서 클라우드 TTS |
| API 키 노출 | 높음 | 반드시 서버 프록시 경유 |
| Shortcuts 연동 복잡도 | 중간 | Phase 2로 이동, MVP는 앱 자체 알람 |
