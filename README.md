# Goodmorning

**전화 한 통으로 시작하는 하루** - AI 모닝콜 브리핑 iOS 앱

매일 아침, 설정한 알람 시간에 진짜 전화처럼 울리는 AI 모닝콜.
캘린더 일정, 리마인더, 날씨, 뉴스를 자연스러운 음성으로 브리핑해주는 나만의 AI 비서.

---

## Features

- **AI 모닝콜**: 알람 시간에 네이티브 전화 수신 UI(CallKit)로 모닝콜
- **실시간 AI 대화**: Gemini Live API를 통한 양방향 실시간 음성 대화
- **브리핑 데이터**: 캘린더 일정 + 리마인더 + 날씨 + 뉴스를 통합 브리핑
- **개인화 학습**: 사용 패턴 분석 → 브리핑 속도/상세도/톤 자동 조절
- **다크 모드 UI**: 아침 눈에 편한 B&W 미니멀 디자인
- **음성 선택**: 남성/여성 음성 선택

## Tech Stack

| 영역 | 기술 |
|------|------|
| **프레임워크** | Flutter 3.38 (iOS) |
| **상태관리** | Riverpod 2.0 |
| **라우팅** | GoRouter |
| **AI 음성** | Gemini Live API (양방향 실시간) |
| **TTS 폴백** | Edge TTS → OpenAI TTS → flutter_tts |
| **STT** | speech_to_text |
| **알람** | alarm package (DND 무시) |
| **전화 UI** | flutter_callkit_incoming (네이티브 CallKit) |
| **날씨** | Open-Meteo API (무료) |
| **뉴스** | Google News RSS (무료) |
| **캘린더** | device_calendar |
| **리마인더** | EventKit (네이티브 MethodChannel) |
| **DB** | SQLite (sqflite) + SharedPreferences |
| **LLM** | Gemini Flash → GPT-4o-mini → 로컬 템플릿 |

## Architecture

```
lib/
├── core/
│   ├── constants/      # 상수 정의
│   ├── models/         # 데이터 모델 (AlarmSettings, UserPreferences, etc.)
│   ├── providers/      # Riverpod 프로바이더
│   ├── router/         # GoRouter 설정
│   ├── services/       # 비즈니스 로직 서비스
│   │   ├── call_service.dart         # 통화 상태 머신 (Gemini Live + TTS 폴백)
│   │   ├── gemini_live_service.dart   # Gemini Live WebSocket 양방향 오디오
│   │   ├── briefing_service.dart      # 브리핑 스크립트 생성
│   │   ├── callkit_service.dart       # 네이티브 CallKit 전화 UI
│   │   ├── notification_service.dart  # 알람 스케줄링
│   │   ├── weather_service.dart       # 날씨 데이터
│   │   ├── news_service.dart          # 뉴스 RSS
│   │   ├── reminder_service.dart      # iOS 리마인더
│   │   ├── llm_router_service.dart    # 멀티 LLM 프로바이더 라우터
│   │   ├── user_profile_service.dart  # 사용자 행동 프로파일
│   │   └── ...
│   └── theme/          # 앱 테마 (다크 모드)
├── features/
│   ├── alarm/          # 홈 화면 (알람 설정)
│   ├── call/           # 통화 화면 + 위젯
│   ├── onboarding/     # 온보딩 플로우
│   └── settings/       # 설정 화면
└── main.dart
ios/Runner/
├── AppDelegate.swift   # 네이티브 벨소리 + 리마인더 MethodChannel
└── Info.plist
```

## Getting Started

### Prerequisites

- Flutter 3.38+
- Xcode 16+
- iOS 16+ 실기기 (CallKit/마이크는 시뮬레이터 미지원)

### Setup

```bash
# 의존성 설치
flutter pub get
cd ios && pod install && cd ..

# 실행
flutter run
```

### API Keys (선택)

설정 화면에서 API 키를 입력하면 AI 기능이 활성화됩니다:

- **Gemini API Key** (권장): [Google AI Studio](https://aistudio.google.com/)에서 무료 발급
  - Gemini Live 실시간 음성 대화
  - LLM 브리핑 스크립트 생성
- **OpenAI API Key** (폴백): Gemini 실패 시 대체

API 키 없이도 로컬 템플릿 기반 브리핑이 작동합니다.

## Development History

### Phase 1: MVP 기반
- Flutter 프로젝트 초기화 + 클린 아키텍처 구조
- 홈 화면 (알람 설정 UI) + 설정 화면 + 온보딩
- TTS/STT 서비스 + 날씨/캘린더 통합
- 커스텀 전화 수신 UI + 통화 상태 머신

### Phase 1.5: B&W 미니멀 UI 리디자인
- 전체 화면 B&W 미니멀 디자인 (Superhero.io 영감)
- 날씨 서비스 개선 (Seoul 폴백 좌표)

### Phase 2: 페르소나 → 음성 성별 시스템
- 7개 페르소나 → 남/여 2개 음성 간소화
- 온보딩/설정 UI 업데이트

### Phase 2.5~2.8: TTS 고도화
- Edge TTS (Microsoft 무료 신경망 음성)
- ElevenLabs TTS 통합
- Gemini 2.5 Flash TTS (PCM → WAV)
- iOS 네이티브 벨소리 (AVAudioPlayer MethodChannel)

### Phase 3: Premium Call Experience
- 수신 화면: AnimatedBackground + RippleRings + SlideToAnswer
- 통화 화면: AudioVisualizer + AnimatedSwitcher 자막
- 벨소리 fade-out + 세션 해제

### Phase 4: Multi-Provider LLM + 개인화
- LLM 라우터: Gemini → OpenAI → 로컬 템플릿 자동 폴백
- 사용자 프로파일 + 행동 로그 (SQLite)
- 세션 분석기: 5세션마다 프로파일 자동 업데이트

### Phase 5 (v2): 대규모 리팩터링
- **Gemini Live API**: WebSocket 양방향 실시간 AI 음성 대화
- **CallKit**: 네이티브 전화 수신 UI (커스텀 UI 대체)
- **alarm 패키지**: DND 무시 알람
- **리마인더 서비스**: iOS EventKit 네이티브 연동
- **뉴스 서비스**: Google News RSS 파싱
- 불필요 TTS 서비스 삭제 (Gemini TTS, ElevenLabs)
- 프로젝트 리네이밍: DayFriend → Goodmorning

## Cost

| 항목 | 비용 |
|------|------|
| Gemini Live 2분 통화 | ~9원 |
| 뉴스/날씨/캘린더/리마인더 | 무료 |
| 월간 (1일 1회) | ~270원 |

## License

Private - All rights reserved.
