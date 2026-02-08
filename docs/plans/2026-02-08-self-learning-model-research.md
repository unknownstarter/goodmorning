# DayFriend 자체 학습 모델 조사 보고서

> **목표**: Claude API 종속 탈피 + 사용자별 진화하는 AI 모닝콜 시스템 구축
> **조사 범위**: 논문 30편+, 소형 LLM / 메모리 시스템 / 개인화 정렬 / 온디바이스 학습
> **작성일**: 2026-02-08

---

## 핵심 결론

> **자체 "LLM을 처음부터 만드는 것"은 비현실적이지만, 오픈소스 소형 모델을 파인튜닝하고 학습형 메모리 시스템을 결합하면 클로드 종속 없이 "진화하는 AI"를 만들 수 있다.**

"자체 LLM 학습"이 아니라, **"좋은 오픈소스 모델 + 학습하는 메모리 시스템 + 사용자 피드백 루프"**의 조합이 답이다. 이게 2025-2026년의 SOTA다.

---

## 1. 베이스 모델 후보군

"처음부터 학습"하려면 SmolLM2 1.7B 기준 **H100 GPU 384대 x 24일** 필요. 비현실적.
하지만 오픈소스 소형 모델을 **파인튜닝**하면 비용이 수백~수천 배 줄어든다.

### 1-1. 후보 모델 비교표

| 모델 | 파라미터 | 크기 | 라이선스 | 한국어 | 모바일 추론 | 비고 |
|------|---------|------|---------|--------|-----------|------|
| **Gemma 3 1B** | 1B | 529MB | 오픈 | 다국어 토크나이저 | 2585 tok/s, 4GB RAM | Google AI Edge 최적화 |
| **Gemma 3n** | 가변 | 모바일 최적 | 오픈 | 다국어 | Google AI Edge 네이티브 | 2025.06 모바일 퍼스트 |
| **Qwen3 0.6B** | 0.6B | <1GB | Apache 2.0 | 다국어 | 엣지 최적화, MMLU 52.8 | 가장 경량 |
| **Qwen3 1.7B** | 1.7B | ~1.5GB | Apache 2.0 | 다국어 | MMLU 높음 | **추천 베이스** |
| **SmolLM2 1.7B** | 1.7B | - | 오픈 | 영어 중심 | HellaSwag 68.7% | 11T 토큰 학습 |
| **Kakao Kanana 1.5** | 소형 | - | 오픈소스 | **한영 이중언어 특화** | - | 한국어 최강 |
| **Polyglot-Ko 1.3B** | 1.3B | - | 오픈소스 | **한국어 전용** 1.2TB | 모바일 가능 | 구어체/신조어 강점 |
| **SmolLM3 3B** | 3B | - | Apache 2.0 | 영어 중심 | Llama-3.2-3B 능가 | 최신 (2025) |
| **Phi-4-mini** | 3.8B | - | MIT | 다국어 | 128K 컨텍스트 | 7-9B급 성능, 수학/코딩 특화 |
| **Apple AFM ~3B** | ~3B | - | 비공개 | 다국어 | **30 tok/s iPhone 15 Pro** | 2-bit QAT, KV-cache 37.5% 절감 |
| **Llama 3.2 1B** | 1B | - | Llama License | 다국어 | ARM 최적화 | 128K 컨텍스트 |

### 1-2. 한국어 파인튜닝 리소스

- **KIT-19**: 한국어 LLM 파인튜닝용 19개 오픈소스 데이터셋 통합 ([논문](https://arxiv.org/html/2403.16444v1))
- **KORani**: ShareGPT + KoVicuna 데이터셋 기반 ([HuggingFace](https://huggingface.co/KRAFTON/KORani-v3-13B))
- **일반 파인튜닝 파라미터**: batch_size=32, lr=3e-5, epoch=5~15

### 1-3. 추천 파인튜닝 파이프라인

```
Base Model: Qwen3 1.7B (Apache 2.0, 다국어, 엣지 최적화)
    ↓
Korean Fine-tuning: KIT-19 데이터셋 + 모닝콜 대화 합성 데이터
    ↓
Domain Fine-tuning: 브리핑 스크립트 생성 특화 (LoRA)
    ↓
Quantization: 4-bit GGUF → ~500MB
    ↓
On-device: CoreML 변환 → iPhone에서 실행
```

**비용 추정**: Qwen3 1.7B LoRA 파인튜닝 = A100 1대 기준 수 시간, **클라우드 비용 $10~50**

### 1-4. Knowledge Distillation 전략

- 큰 모델(Claude/GPT-4)로 합성 학습 데이터 생성 → 소형 모델 학습
- **30x 비용 절감**, 품질 저하 ~7% 수준 (2025 기준)
- 합성 데이터 생성 시 다양한 페르소나 x 다양한 상황 조합 필요

### 1-5. 온디바이스 추론 프레임워크

| 프레임워크 | 플랫폼 | GPU 활용 | iOS 지원 | 핵심 강점 |
|-----------|--------|---------|---------|----------|
| **llama.cpp** | 크로스플랫폼 | Metal | Swift 바인딩 | GGUF 포맷, 가장 넓은 생태계, CPU 최적 |
| **MLC-LLM** | 크로스플랫폼 | Metal/Vulkan | Swift SDK | 긴 컨텍스트 최강(64K-128K), App Store 배포 실적 |
| **Core ML** | Apple Only | Neural Engine | 네이티브 | NE 활용 시 CPU 대비 3-5x 속도, 배터리 효율 |
| **MLX** | Apple Only | Metal | Swift | **WWDC 2025 공식 발표**, Apple Silicon 최적화 |
| **Google AI Edge** | 크로스플랫폼 | GPU delegate | 제한적 | Gemma 3 1B 최적화, 2585 tok/s prefill |

#### iOS 성능 벤치마크

- **Core ML + Apple AFM ~3B (2-bit QAT)**: 30 tok/s on iPhone 15 Pro, TTFT 0.6ms/token
- **Core ML + Llama 3.1 8B (Int4)**: ~33 tok/s on M1 Max
- **MLC-LLM**: 평균 토큰 간 지연 12-13ms, OpenAI 호환 API 제공
- **llama.cpp**: 소형 모델(1-3B)은 iPhone 12+에서 실시간 대화 가능, 최소 기준 3 tok/s

#### 최신 도구

- **AnyLanguageModel (HuggingFace)**: Apple 플랫폼용 통합 API — CoreML, MLX, llama.cpp를 하나의 Swift 인터페이스로 접근. iOS 앱 즉시 통합 가능.
- **WWDC 2025 MLX**: Apple이 Apple Silicon LLM 실행 공식 프레임워크로 MLX 발표. Swift + Python 지원.

#### DayFriend 추천 조합

**llama.cpp (GGUF) + Core ML fallback**: llama.cpp는 가장 넓은 모델 호환성과 GGUF 양자화 생태계를 보유하며, Core ML은 Neural Engine 활용으로 배터리 효율 극대화. Flutter에서는 MethodChannel → Swift → llama.cpp로 접근.

### 1-6. 효율적 파인튜닝 (PEFT) 기법 비교

| 기법 | 논문 | 핵심 원리 | 메모리 절감 | 품질 |
|------|------|----------|-----------|------|
| **LoRA** | 2021 | 저랭크 행렬 분해 | 10-20x | ~95% |
| **QLoRA** | 2023 | 4-bit 양자화 + LoRA | 20-40x | ~93% |
| **DoRA** | ICML 2024 Oral | 가중치를 크기+방향 분해, 방향에 LoRA | 10-20x | **>95%** |
| **QDoRA** | 2024.04 | DoRA + QLoRA 결합 | 20-40x | ~94% |
| **AdaLoRA** | 2023-2024 | 레이어별 적응적 랭크 할당 | 가변 | LoRA 초과 |

**DoRA 주목** (ICML 2024 Oral, NVIDIA): 사전학습 가중치를 크기(magnitude)+방향(direction)으로 분해, 방향에만 LoRA 적용. LLaMA/LLaVA 벤치마크에서 LoRA를 일관적으로 능가. 추론 오버헤드 없음. HuggingFace PEFT 공식 지원. ([논문](https://arxiv.org/abs/2402.09353))

**실용적 비용** (2025년 기준):
- QLoRA 1.7B: **Colab Pro T4/A100으로 충분 ($12/월)**
- QLoRA 7B: 단일 RTX 4090 (24GB)
- 7개 페르소나 LoRA 어댑터: 기본 모델 1개 (~1GB) + 7개 어댑터 (각 ~50MB) = 총 ~1.35GB

### 1-7. 양자화 기법 비교

| 방법 | 타입 | 비트 | 모바일 적합도 | 핵심 특징 |
|------|------|------|-------------|----------|
| **GGUF (K-quant)** | PTQ | 2-8bit | **최고** | llama.cpp 네이티브, CPU 최적, 크로스플랫폼 |
| **AWQ** | PTQ | 4bit | 높음 | 활성화 인식, 중요 가중치 보호 (메모리 42%↓, 정확도 1.2%↓) |
| **GPTQ** | PTQ | 3-4bit | 중간 | Hessian 기반, GPU 추론 최적 |
| **Apple QAT** | Training | 2bit | **최고** (Apple) | 학습 시 양자화, 스케일링 팩터 학습 |

**모바일 추천**: GGUF Q4_K_M 포맷 — 1.7B 모델 기준 약 1GB. 품질/크기 최적 균형.

### 1-8. 도메인 특화 학습 논문

- **"Building Domain-Specific SLMs via Guided Data Generation"** (2025.11, [arxiv](https://arxiv.org/abs/2511.21748))
  - 소규모 시드 코퍼스 → 합성 데이터 생성 → 4억 토큰 수집 → 72,000 instruction 쌍 큐레이션
  - 3단계: DAPT → DSFT → DPO
- **"Rethinking Data"** (2025.03, [arxiv](https://arxiv.org/html/2503.01464)): 데이터 품질이 양보다 중요함을 실증

DayFriend 학습 파이프라인:
```
Phase 1: DAPT — 한국어 모닝 브리핑/날씨/일정 텍스트 100M-1B 토큰
Phase 2: DSFT — Claude로 생성한 모닝 브리핑 20K개 (7 페르소나 x ~3K)
Phase 3: DPO  — 자연스러운 vs 딱딱한 브리핑 2K 선호도 쌍
```

### 1-9. Speculative Decoding (추가 속도 최적화)

- 작은 draft 모델이 토큰을 제안 → 큰 모델이 병렬 검증
- **2-3x 속도 향상**, 출력 품질 동일
- Apple Mirror-SD: GPU + NPU 크로스 디바이스 병렬 처리
- 참고: [NVIDIA 블로그](https://developer.nvidia.com/blog/an-introduction-to-speculative-decoding-for-reducing-latency-in-ai-inference/)

---

## 2. 메모리 시스템 — "AI가 나를 기억하는 것"

### 2-1. 핵심 논문 비교

| 논문 | 발표 | 핵심 아이디어 | DayFriend 적용 | 우선순위 |
|------|------|-------------|---------------|---------|
| **MemGPT** | NeurIPS 2023 | OS 가상메모리처럼 LLM이 자기 메모리를 관리 | 브리핑 반응을 archival memory에 저장 | 중 |
| **MemoryBank** | AAAI 2024 | **에빙하우스 망각 곡선** 기반 기억 강화/망각 | 자주 듣는 항목 강화, 안 듣는 항목 자연 망각 | 높음 |
| **Mem0** | 2025 | 그래프 기반 메모리, 토큰 90% 절감, 3줄 코드 통합 | 프로덕션 레디, 41K GitHub 스타 | **최고** |
| **A-MEM** | NeurIPS 2025 | 제텔카스텐 방식 자기조직화 메모리 | 복합 패턴 발견 ("비오는 날+월요일→긴 브리핑") | 중 |
| **Memoria** | 2025.12 | 세션 요약 + 가중 지식그래프 하이브리드 | **모닝콜에 가장 적합**: 통화 중 실시간 요약 + KG 장기 학습 | **최고** |
| **MemOS** | 2025 | 메모리를 일급 운영 자원으로 격상 | 장기적 메모리 OS 비전 | 낮음 |
| **HippoRAG** | NeurIPS 2024 | 해마 이론 기반 LLM + KG + PageRank | 멀티홉 QA 20% 향상, 10-30x 저렴 | 중 |

### 2-2. MemGPT → Letta (NeurIPS 2023, 2024 업데이트)

- **저자**: Charles Packer, Sarah Wooders, Kevin Lin et al.
- **핵심**: OS 가상 메모리 관리에서 영감. LLM 컨텍스트 윈도우를 계층적 메모리 시스템으로 확장
  - Main Context → Working Context → Archival Storage
- **현재**: Letta 오픈소스 프레임워크로 발전
- [논문](https://arxiv.org/abs/2310.08560) | [Letta](https://docs.letta.com/concepts/memgpt/)

### 2-3. MemoryBank — 에빙하우스 망각 곡선 (AAAI 2024)

- **핵심**: 시간 경과와 기억의 상대적 중요도에 따라 AI가 기억을 **잊거나 강화**
- **실용 적용**: SiliconFriend (장기 AI 동반자 챗봇)
- **DayFriend 적용**: 자주 듣는 항목(날씨) 강화, 반복 스킵 항목(뉴스 정치면) 자연 망각
- [논문](https://arxiv.org/abs/2305.10250) | [AAAI](https://ojs.aaai.org/index.php/AAAI/article/view/29946)

### 2-4. Mem0 — 프로덕션급 메모리 레이어 (2024-2025)

- **성능**: 정확도 26%↑, 지연시간 91%↓, 토큰 90%↓
- **규모**: 41K GitHub 스타, 1,400만 다운로드, 1.86억 API 호출/분기
- **생태계**: CrewAI, Flowise, AWS Agent SDK 통합
- **DayFriend 적용**: 3줄 코드 통합 가능. 그래프 기반 관계 추출이 패턴 학습에 유리
- [논문](https://arxiv.org/abs/2504.19413) | [GitHub](https://github.com/mem0ai/mem0) | [mem0.ai](https://mem0.ai/)

### 2-5. A-MEM — 제텔카스텐 에이전틱 메모리 (NeurIPS 2025)

- **핵심**: 메모리를 동적으로 자기 조직화. 코사인 유사도 기반 노트 링크 + Memory Evolution Module
- **차별점**: 새 컨텍스트 축적 시 기존 메모리도 업데이트
- [논문](https://arxiv.org/abs/2502.12110) | [GitHub](https://github.com/agiresearch/A-mem)

### 2-6. Memoria — 세션 요약 + KG 하이브리드 (2025.12) ★가장 주목

- **아키텍처**: 동적 세션 레벨 요약 + 가중 지식 그래프
- **성능**: 정확도 87.1%, 추론 지연 38.7%↓, 프롬프트 115,000 → 400 토큰 (99.6%↓)
- **DayFriend 적용**: 통화 중 실시간 요약 + 통화 후 KG 업데이트 = 모닝콜에 가장 적합

```
통화 중 → Session Memory (실시간 요약, 단기)
통화 후 → Knowledge Graph (패턴 축적, 장기)

예시 KG:
[월요일] --원함--> [상세 일정 브리핑]
[비오는날] --원함--> [우산 리마인드]
[주말]   --원함--> [짧은 브리핑]
[뉴스]   --스킵--> [정치면]
[뉴스]   --청취--> [AI/테크]
```

- [논문](https://arxiv.org/abs/2512.12686)

### 2-7. HippoRAG / HippoRAG 2 (NeurIPS 2024, 2025)

- **핵심**: 해마(hippocampus) 인덱싱 이론 + LLM + KG + Personalized PageRank
- **성능**: 멀티홉 QA 20%↑, IRCoT 대비 10-30x 저렴, 6-13x 빠름
- **HippoRAG 2**: 비모수적 지속학습 — 모델 파라미터 변경 없이 KG로 지속 학습 (파국적 망각 없음)
- [논문](https://arxiv.org/abs/2405.14831) | [v2](https://arxiv.org/abs/2502.14802) | [GitHub](https://github.com/OSU-NLP-Group/HippoRAG)

---

## 3. 개인화 정렬 — "사용자 취향에 맞추기"

### 3-1. AI PERSONA — 평생 개인화 (2024.12) ★핵심 논문

- **저자**: Tiannan Wang et al.
- **핵심**: 사용자 프로파일을 **동적 학습 가능한 딕셔너리**로 재정의
  - 인구통계, 성격(MBTI), 사용 패턴, 선호를 캡처
  - 매 k 세션마다 **재귀적 페르소나 옵티마이저**가 프로파일 업데이트
- **DayFriend 적용**: 현재 정적 7 페르소나 → 사용자 반응에 따라 점진적 진화
  - 예: "비서" 페르소나가 특정 사용자에게는 좀 더 친근한 톤으로 수렴
- [논문](https://arxiv.org/abs/2412.13103)

### 3-2. PAD — 디코딩 시점 개인화 (ICLR 2025)

- **핵심**: 추가 훈련 없이 디코딩 단계에서 개인화. PersRM이 top-K 토큰을 점수화
- **장점**: Training-free, Single Reward Model, 보지 못한 선호에도 일반화
- **DayFriend 적용**: 사용자별 선호 프로파일로 브리핑 톤/스타일/길이 조절 (추가 파인튜닝 불필요)
- [논문](https://arxiv.org/abs/2410.04070) | [GitHub](https://github.com/zjuruizhechen/PAD)

### 3-3. PrefEval — 선호 추종 평가 (ICLR 2025 Oral) ★중요 발견

- **충격적 발견**: 암묵적 선호 추종 정밀도 = **10% 미만** (10턴 대화, 3k 토큰)
- **교훈**: 단순히 이전 대화를 컨텍스트에 넣는다고 개인화되지 않음
  - → **사용자 선호를 명시적으로 구조화**해서 프롬프트에 주입해야 함
- [ICLR 2025](https://iclr.cc/virtual/2025/oral/31848)

### 3-4. PersonalLLM — 개인화 벤치마크 (ICLR 2025)

- **핵심**: 10개 보상 모델의 이질적 선호로 다양한 "사용자" 시뮬레이션
- **발견**: 페르소나 프롬프팅의 다양성은 실제 사용자 대비 **절반**에 불과
- **데이터셋**: 9,402 훈련 + 1,000 테스트
- [논문](https://proceedings.iclr.cc/paper_files/paper/2025/file/a730abbcd6cf4a371ca9545db5922442-Paper-Conference.pdf)

---

## 4. 암묵적 피드백 학습 — "말 안 해도 아는 것"

### 4-1. CoRLL — Coactive Learning (ICML 2024) ★핵심 논문

- **저자**: Tucker, Brantley, Cahall, Joachims (Cornell)
- **핵심**: 사용자가 텍스트를 **편집/스킵**할 때 발생하는 암묵적 피드백으로 LLM 개인화
- **장점**: RLHF처럼 명시적 레이블 불필요. 약하고 노이즈 있는 피드백에서도 효과적
- **DayFriend 적용**: 스킵/추가질문/조기종료 행동 자체가 학습 데이터

```
암묵적 피드백 신호:
- 브리핑 섹션별 청취 시간 비율
- "다음으로" 스킵 빈도
- "더 자세히" 요청 빈도
- 통화 총 시간
- 추가 질문 내용
- 알람 재설정/해제 패턴
```

- [논문](https://proceedings.mlr.press/v235/tucker24a.html)

### 4-2. KTO — 이진 피드백 최적화 (2024)

- **핵심**: "좋다/나쁘다" 이진 피드백만으로 DPO 수준의 선호 정렬 달성
- **DayFriend 적용**: "오늘 브리핑 좋았어" / "오늘은 별로" 한 마디로 학습 가능
- 원본 DPO: [논문](https://arxiv.org/abs/2305.18290) | [서베이](https://github.com/Mr-Loevan/DPO-Survey)

### 4-3. UGC 기반 암묵적 선호 정렬 (ACL 2025)

- **핵심**: 사용자 생성 콘텐츠를 암묵적 선호 신호로 활용
- **장점**: 확장성 뛰어남, 사용자 경험에 마찰 없음
- [논문](https://aclanthology.org/2025.acl-long.384.pdf)

---

## 5. 지속적 학습 — "파국적 망각 없이 진화"

### 5-1. Continual Learning of LLMs 서베이 (ACM Computing Surveys 2025)

- **프레임워크**: 수직적(일반→특화) + 수평적(시간/도메인 적응) 연속성
- **3단계**: Continual Pre-Training → Domain-Adaptive → Continual Fine-Tuning
- **핵심 과제**: 파국적 망각(catastrophic forgetting) — 새 학습 시 기존 지식 손실
- [논문](https://arxiv.org/abs/2404.16789) | [GitHub](https://github.com/Wang-ML-Lab/llm-continual-learning-survey)

### 5-2. 파국적 망각 완화 LoRA 기법들 (2024-2025)

| 기법 | 발표 | 접근 |
|------|------|------|
| **CURLoRA** | 2024 | CUR 행렬 분해로 망각 완화 + 파라미터 수 감소 |
| **SMoLoRA** | ICCV 2025 | 입력에 맞는 LoRA 블록 선택으로 태스크 간 간섭 방지 |
| **MoLoRA** | EMNLP 2025 | LoRA 전문가 혼합(Mixture of Experts) |

**실용적 권고**: (1) LoRA/adapters로 시작, (2) O-LoRA 또는 gradient projection 검토, (3) 리플레이 추가

- **DayFriend 적용**: 사용자별 경량 LoRA 어댑터 유지 → 기본 모델 능력 보존 + 개인화 학습
- [CURLoRA](https://arxiv.org/abs/2408.14572)

---

## 6. 온디바이스 학습 — "스마트폰에서 직접 진화"

### 6-1. PocketLLM (PrivateNLP 2024)

- **핵심**: **미분 불필요 최적화(MeZo)**로 모바일에서 LLM 파인튜닝
- **실증**: OPPO Reno 6에서 OPT-1.3B를 6.5GB 메모리로 파인튜닝 성공
- [논문](https://arxiv.org/abs/2407.01031)

### 6-2. MobileFineTuner (2025.12) ★최초의 통합 프레임워크

- **핵심**: C++ 네이티브 구현, 자동 미분 + 역전파를 모바일 하드웨어에서 직접 실행
- **최적화**: 파라미터 샤딩, 그래디언트 축적, 에너지 인식 스케줄링
- **검증**: GPT-2, **Gemma 3**, **Qwen 2.5** 실기기 파인튜닝 성공
- [논문](https://arxiv.org/abs/2512.08211)

### 6-3. Google Gboard — 연합학습 + 차분 프라이버시 (2023-2025) ★프로덕션 검증

- **핵심**: 모든 Gboard LM을 FL + DP 보장 하에 훈련/배포
- **알고리즘**: BLT-DP-FTRL — tree aggregation 편의성 + matrix factorization 품질
- **성과**: 20개+ 모델 프로덕션 배포, ρ-zCDP 프라이버시 보장
- **DayFriend 적용**: "로그인 없음, 모든 설정 로컬" 원칙과 완벽 부합
- [블로그](https://research.google/blog/advances-in-private-training-for-production-on-device-language-models/) | [논문](https://arxiv.org/abs/2305.18465)

### 6-4. Apple Intelligence — 온디바이스 LoRA (2024-2025)

- **핵심**: Swift Foundation Models 프레임워크에서 LoRA 어댑터 파인튜닝 제공
- **DayFriend 적용**: iOS 네이티브 사용자별 개인화 어댑터 관리 가능성
- [Apple ML](https://machinelearning.apple.com/research/introducing-apple-foundation-models) | [2025 업데이트](https://machinelearning.apple.com/research/apple-foundation-models-tech-report-2025)

---

## 7. 개인화 텍스트 생성 서베이

### 7-1. PLLM 서베이 — 3단계 프레임워크 (2025.02)

세 가지 기술적 관점에서 개인화 LLM 발전을 정리:
1. **입력 수준**: 개인화된 컨텍스트 프롬프팅
2. **모델 수준**: 개인화된 어댑터 파인튜닝
3. **목적 수준**: 개인화된 선호 정렬

→ DayFriend 단계적 전략과 1:1 대응

- [논문](https://arxiv.org/abs/2502.11528)

### 7-2. Personalized Generation 서베이 (ACL 2025)

- 대형 모델 시대의 개인화 생성 최초 종합 서베이
- [논문](https://aclanthology.org/2025.acl-long.1201/)

### 7-3. RAG → Agent 개인화 서베이 (2025)

- RAG 파이프라인 3단계(Pre-retrieval, Retrieval, Generation)의 개인화 분류
- [GitHub](https://github.com/Applied-Machine-Learning-Lab/Awesome-Personalized-RAG-Agent)

---

## 8. DayFriend 적용 아키텍처 — 3단계 진화 전략

### Phase A: 하이브리드 (3개월) — 클로드 탈피 시작

```
┌──────────────── iPhone ────────────────┐
│                                         │
│  [Qwen3 1.7B Q4] ← 로컬 추론 (500MB)  │
│       │                                 │
│       ├── 간단한 인사/마무리 → 로컬 생성 │
│       └── 복잡한 브리핑 → 서버 요청      │
│                                         │
│  [User Memory Store] ← SQLite 로컬     │
│       ├── 행동 패턴 (자동 수집)          │
│       ├── 선호 프로파일 (구조화)         │
│       └── Memoria KG (장기 학습)        │
│                                         │
└────────────┬────────────────────────────┘
             │ 복잡한 요청만
             ▼
    [자체 서버: Qwen3 14B + LoRA]
    ← 클로드 API 완전 제거
    ← 월 서버 비용 ~$50-100
```

**핵심 기술**:
- 참고 논문: AI PERSONA, PrefEval, Memoria
- 사용자 프로파일을 명시적 구조화 (PrefEval 교훈: 암묵적으로는 정밀도 10% 미만)
- 매 5세션마다 재귀적 프로파일 업데이트 (AI PERSONA 방식)

```
사용자 프로파일 딕셔너리:
├── persona_type: "비서"
├── preferred_briefing_length: "중간" (3분)
├── weather_detail_level: "간략"
├── calendar_detail_level: "상세"
├── skip_patterns: ["뉴스 자주 스킵", "날씨는 끝까지 청취"]
├── greeting_preference: "밝고 에너지 넘치는"
├── interaction_history_summary: "최근 5일 요약..."
└── last_updated: "2026-02-08"
```

### Phase B: 풀 온디바이스 (6개월) — 완전 독립

```
┌──────────────── iPhone ────────────────┐
│                                         │
│  [DayFriend-Ko 1.7B] ← 자체 파인튜닝   │
│       │   한국어 모닝콜 특화 모델         │
│       │   CoreML 변환, ANE 가속         │
│       │                                 │
│       ├── 브리핑 스크립트 100% 로컬 생성 │
│       ├── MobileFineTuner 기반          │
│       └── 사용자 피드백으로 LoRA 업데이트 │
│                                         │
│  [Memoria 메모리 시스템]                 │
│       ├── 세션: 통화 중 실시간 요약      │
│       ├── 단기: 최근 7일 반응           │
│       ├── 장기: 망각곡선 기반 선호       │
│       └── KG: 복합 패턴 그래프          │
│                                         │
│  [KTO 피드백 루프]                      │
│       "좋았어" → 선호 강화              │
│       "별로"  → 스타일 조정              │
│       스킵    → 해당 섹션 축소           │
│                                         │
│  네트워크 = 0 (완전 오프라인 동작)       │
└─────────────────────────────────────────┘
```

**핵심 기술**:
- MobileFineTuner C++ 네이티브 역전파
- MemoryBank 망각 곡선 + Memoria KG 하이브리드
- KTO 이진 피드백 정렬
- CURLoRA/SMoLoRA 파국적 망각 방지

### Phase C: 집단 지성 (12개월) — 다른 사용자에게서도 배우기

```
사용자A의 iPhone ──┐
사용자B의 iPhone ──┼── 연합학습 서버 ──→ 글로벌 모델 업데이트
사용자C의 iPhone ──┘    (차분 프라이버시)
                              │
                              ▼
                     개인 데이터는 기기에만,
                     학습된 패턴만 공유
```

**핵심 기술**:
- Google Gboard BLT-DP-FTRL 알고리즘
- Federated Learning + Differential Privacy
- 사용자 프라이버시 100% 보장

---

## 9. 비용 비교

| 전략 | 초기 투자 | 월 운영비 (1만 유저) | API 종속 |
|------|----------|-------------------|---------|
| 현재 (Claude API) | $0 | ~$2,000-4,000 | **완전 종속** |
| Phase A (하이브리드) | ~$50 | ~$100 | 없음 |
| Phase B (온디바이스) | ~$100 | **$0** | **없음** |
| Phase C (연합학습) | ~$500 | ~$50 | 없음 |

---

## 10. 솔직한 리스크 평가

### 가능한 것 (지금 당장)
- Qwen3 1.7B를 한국어 모닝콜 도메인에 LoRA 파인튜닝 → **$50 이내**
- Memoria/Mem0 기반 메모리 시스템으로 "진화하는 브리핑" 구현
- CoreML 변환으로 iPhone에서 로컬 추론 (Gemma 3 1B = 529MB, 2585 tok/s)

### 어려운 것 (솔직히)
- **음성 품질**: 자체 소형 모델은 텍스트만 생성. TTS는 여전히 Gemini/ElevenLabs 필요
- **한국어 품질**: 1.7B 모델의 한국어 자연어 생성은 Claude에 비해 확실히 떨어짐
  - 브리핑이 "어색한 한국어"가 될 위험
- **파인튜닝 데이터**: 좋은 모닝콜 대화 데이터셋이 없음
  - → **Claude로 합성 데이터를 만들어서** 소형 모델을 가르치는 Knowledge Distillation이 현실적

### 추천 실행 순서
1. **지금**: Claude로 합성 학습 데이터 수천 건 생성 (다양한 페르소나 x 상황)
2. **다음**: Qwen3 1.7B를 이 데이터로 LoRA 파인튜닝
3. **그 다음**: Memoria 메모리 시스템 + KTO 피드백 루프 구축
4. **최종**: CoreML 변환 → 완전 온디바이스 + 연합학습

---

## 부록: 전체 참고 논문 목록 (우선순위순)

| # | 논문 | 적용 영역 | 링크 |
|---|------|-----------|------|
| 1 | AI PERSONA (2024.12) | 재귀적 프로파일 업데이트 | [arxiv](https://arxiv.org/abs/2412.13103) |
| 2 | Mem0 (2024-2025) | 프로덕션 메모리 레이어 | [arxiv](https://arxiv.org/abs/2504.19413) |
| 3 | Memoria (2025.12) | 세션 요약 + KG 하이브리드 | [arxiv](https://arxiv.org/abs/2512.12686) |
| 4 | PrefEval (ICLR 2025 Oral) | 선호 추종의 한계와 해결 | [iclr](https://iclr.cc/virtual/2025/oral/31848) |
| 5 | CoRLL (ICML 2024) | 암묵적 피드백 학습 | [icml](https://proceedings.mlr.press/v235/tucker24a.html) |
| 6 | PAD (ICLR 2025) | 훈련 없는 디코딩 시점 개인화 | [arxiv](https://arxiv.org/abs/2410.04070) |
| 7 | MemoryBank (AAAI 2024) | 망각 곡선 기반 메모리 | [aaai](https://ojs.aaai.org/index.php/AAAI/article/view/29946) |
| 8 | PersonalLLM (ICLR 2025) | 개인화 벤치마크/평가 | [iclr](https://proceedings.iclr.cc/paper_files/paper/2025/file/a730abbcd6cf4a371ca9545db5922442-Paper-Conference.pdf) |
| 9 | PLLM Survey (2025.02) | 종합 기술 프레임워크 | [arxiv](https://arxiv.org/abs/2502.11528) |
| 10 | PocketLLM (2024) | 온디바이스 파인튜닝 | [arxiv](https://arxiv.org/abs/2407.01031) |
| 11 | MobileFineTuner (2025.12) | 모바일 LLM 파인튜닝 프레임워크 | [arxiv](https://arxiv.org/abs/2512.08211) |
| 12 | MemGPT / Letta (NeurIPS 2023) | 계층적 메모리 관리 | [arxiv](https://arxiv.org/abs/2310.08560) |
| 13 | A-MEM (NeurIPS 2025) | 에이전틱 자기조직화 메모리 | [arxiv](https://arxiv.org/abs/2502.12110) |
| 14 | HippoRAG (NeurIPS 2024) | 신경생물학 기반 장기 기억 | [arxiv](https://arxiv.org/abs/2405.14831) |
| 15 | HippoRAG 2 (2025) | 비모수적 지속학습 | [arxiv](https://arxiv.org/abs/2502.14802) |
| 16 | Continual Learning Survey (2025) | 지속 학습 종합 | [arxiv](https://arxiv.org/abs/2404.16789) |
| 17 | CURLoRA (2024) | 파국적 망각 완화 | [arxiv](https://arxiv.org/abs/2408.14572) |
| 18 | Google Gboard FL+DP (2023-2025) | 연합학습 프로덕션 | [google](https://research.google/blog/advances-in-private-training-for-production-on-device-language-models/) |
| 19 | Apple Intelligence (2024-2025) | 온디바이스 LoRA | [apple](https://machinelearning.apple.com/research/introducing-apple-foundation-models) |
| 20 | DPO / KTO (NeurIPS 2023+) | 선호 최적화 | [arxiv](https://arxiv.org/abs/2305.18290) |
| 21 | SmolLM2 (2024) | 소형 모델 학습 방법론 | [huggingface](https://huggingface.co/papers/2502.02737) |
| 22 | Qwen3 (2025) | 오픈소스 소형 모델 | [qwen](https://qwenlm.github.io/blog/qwen3/) |
| 23 | Gemma 3 1B (2025) | 온디바이스 모델 | [google](https://developers.googleblog.com/en/gemma-3-on-mobile-and-web-with-google-ai-edge/) |
| 24 | KIT-19 (2024) | 한국어 파인튜닝 데이터셋 | [arxiv](https://arxiv.org/html/2403.16444v1) |
| 25 | MemOS (2025) | 메모리 운영체제 | [arxiv](https://arxiv.org/abs/2505.22101) |
| 26 | DoRA (ICML 2024 Oral) | LoRA 개선 PEFT | [arxiv](https://arxiv.org/abs/2402.09353) |
| 27 | Domain-Specific SLM (2025.11) | 도메인 특화 소형 모델 학습 | [arxiv](https://arxiv.org/abs/2511.21748) |
| 28 | MiniLLM (2023) | Reverse KLD 지식 증류 | [arxiv](https://arxiv.org/abs/2306.08543) |
| 29 | Phi-4-mini (2025) | 3.8B 수학/코딩 특화 | [microsoft](https://huggingface.co/microsoft/phi-4-mini) |
| 30 | SmolLM3 3B (2025) | Apache 2.0 소형 모델 | [huggingface](https://huggingface.co/HuggingFaceTB/SmolLM3-3B) |

---

## 관련 GitHub 리포지토리

- [mem0ai/mem0](https://github.com/mem0ai/mem0) — 프로덕션 메모리 레이어
- [agiresearch/A-mem](https://github.com/agiresearch/A-mem) — 에이전틱 메모리
- [OSU-NLP-Group/HippoRAG](https://github.com/OSU-NLP-Group/HippoRAG) — 신경생물학 기반 RAG
- [MemTensor/MemOS](https://github.com/MemTensor/MemOS) — 메모리 OS
- [zjuruizhechen/PAD](https://github.com/zjuruizhechen/PAD) — 디코딩 시점 개인화
- [Wang-ML-Lab/llm-continual-learning-survey](https://github.com/Wang-ML-Lab/llm-continual-learning-survey) — 지속 학습 서베이
- [Mr-Loevan/DPO-Survey](https://github.com/Mr-Loevan/DPO-Survey) — DPO 서베이
- [NomaDamas/awesome-korean-llm](https://github.com/NomaDamas/awesome-korean-llm) — 한국어 LLM 목록
- [Applied-Machine-Learning-Lab/Awesome-Personalized-RAG-Agent](https://github.com/Applied-Machine-Learning-Lab/Awesome-Personalized-RAG-Agent) — 개인화 RAG 서베이
- [Shichun-Liu/Agent-Memory-Paper-List](https://github.com/Shichun-Liu/Agent-Memory-Paper-List) — 에이전트 메모리 논문 목록
- [huggingface/AnyLanguageModel](https://huggingface.co/blog/anylanguagemodel) — iOS 통합 Swift 패키지
- [llama.cpp](https://github.com/ggml-org/llama.cpp) — 크로스플랫폼 LLM 추론
- [MLC-LLM iOS SDK](https://llm.mlc.ai/docs/deploy/ios.html) — 모바일 LLM 배포

---
---

# 정리 요약본: 냉철한 재분석과 실전 전략

> **위 조사를 전부 읽은 뒤 다시 본질에서 출발한 분석. 논문의 환상을 걷어내고 DayFriend에 실제로 필요한 것만 남겼다.**

---

## 기존 플랜의 3가지 심각한 문제

### 문제 1: 잘못된 문제 정의

문서가 프레이밍하는 문제: "Claude API 종속 탈피 → 자체 LLM 구축"
사용자가 진짜 원하는 것: **"매일 나를 더 잘 아는 AI로 진화하는 모닝콜"**

이 두 개는 전혀 다른 문제다. "학습하고 진화하는 AI"를 만드는 데 자체 LLM이 필요하지 않다.

### 문제 2: 1.7B 모델의 한국어는 끔찍하다

```
Claude/GPT-4급: "오늘 좀 쌀쌀하니까 겉옷 하나 걸치고 나가세요~"
1.7B 모델:      "오늘 기온이 낮습니다. 외투를 착용하시기 바랍니다."
```

DayFriend의 Wow Moment는 **"진짜 사람이 전화한 것 같은 경험"**인데, 자체 소형 모델은 이걸 파괴한다.

### 문제 3: 모닝 브리핑은 자유 생성이 아니라 구조화된 조립이다

```
모닝 브리핑 구조 (고정):
1. 인사 (5초)        ← 템플릿 + 변형
2. 날씨 (15-30초)    ← 데이터 + 한 줄 요약
3. 일정 (30-60초)    ← 캘린더 데이터 구조화
4. 뉴스 (30-60초)    ← API 데이터 요약
5. 마무리 (10초)     ← 템플릿 + 변형
```

이건 범용 언어 생성 문제가 아니라 **구조화된 콘텐츠 조립** 문제다. 1.7B LLM 전체를 투입하는 건 대포로 파리를 잡는 격.

---

## 수정된 전략: 4가지 발상 전환

### 전략 1: LLM 교체가 아니라 LLM 독립 (Multi-Provider)

자체 모델 대신, **어떤 LLM이든 갈아끼울 수 있는 구조**:

```
┌─────────────────────────────────────┐
│         DayFriend 브리핑 엔진        │
│                                     │
│  [사용자 메모리] + [오늘 데이터]      │
│         ↓                           │
│  [프롬프트 빌더] ← 핵심 지적재산      │
│         ↓                           │
│  [LLM 라우터] ← 자동 선택/전환       │
│    ├── Gemini Flash  (~무료)        │
│    ├── GPT-4o-mini   (~1원/요청)    │
│    ├── DeepSeek      (~0.5원/요청)  │
│    ├── Qwen API      (~0.3원/요청)  │
│    └── Claude        (비상용)       │
│                                     │
│  어느 하나가 죽어도 → 자동 전환       │
│  가격이 올라도 → 자동 전환           │
│  새 모델 나와도 → 즉시 추가          │
└─────────────────────────────────────┘
```

| 비교 | 자체 1.7B 모델 | Multi-Provider |
|------|--------------|----------------|
| 한국어 품질 | 번역기 수준 | Claude/GPT급 |
| 비용 (1만 유저) | $0 | **$30-100/월** |
| API 종속 | 없음 | 없음 (5개 중 아무거나) |
| 오프라인 | 가능 | 불가 (하지만 아래 참조) |
| 개발 기간 | 3-6개월 | **1-2주** |
| 앱 크기 | +1GB | +0MB |
| 배터리 | 소모 큼 | 소모 없음 |

**"오프라인 불가" 반론**: 모닝 브리핑에는 **어차피 인터넷이 필요**하다. 날씨 API, 뉴스 API, 캘린더 동기화... 인터넷 없이는 알려줄 내용 자체가 없다.

### 전략 2: 학습 시스템은 LLM이 아니라 메모리다

논문 30편을 읽었지만, 모닝콜에 필요한 학습은 놀라울 정도로 단순하다:

```json
// 사용자 프로파일 (JSON, 로컬 저장)
{
  "persona": "여자친구",
  "briefing_pace": "빠름",
  "sections": {
    "weather": {"detail": 2, "skip_rate": 0.1},
    "calendar": {"detail": 4, "skip_rate": 0.0},
    "news": {"detail": 3, "skip_rate": 0.4, "topics": ["AI", "스타트업"]}
  },
  "tone_drift": "+0.3 친근",
  "avg_call_duration": 147,
  "wake_pattern": {"mon": "7:02", "tue": "7:15"},
  "recent_feedback": ["날씨 좋았어", "뉴스 너무 길어"],
  "profile_version": 23
}
```

**학습 루프**:
```
매일 통화 후:
  → 행동 로그 저장 (SQLite, 1줄)
    섹션별 청취 시간, 스킵 여부, 총 통화 시간

매 5세션마다:
  → 싸구려 LLM에게 로그 5건 → 프로파일 업데이트 요청
    Gemini Flash 1건 = ~0.1원
    "뉴스를 자꾸 스킵 → detail 3→2로 줄이기"

매 30세션마다:
  → 전체 패턴 분석 + 프로파일 대규모 업데이트
    "월요일에 통화 길고 금요일에 짧음"
    "비 오는 날 우산 리마인드에 반응 좋음"
```

Memoria도, Mem0도, Knowledge Graph도 필요 없다. **JSON + SQLite + 주기적 LLM 요약이면 충분하다.**

### 전략 3: 온디바이스 모델은 비상용 최소 폴백만

```
┌─────── 평상시 (99%) ──────┐  ┌──── 비상시 (1%) ────┐
│                            │  │                      │
│ Cloud LLM (자연스러운 한국어) │  │ Gemma 3 270M (529MB) │
│ + TTS (Gemini/ElevenLabs)  │  │ + flutter_tts        │
│ = 프리미엄 경험             │  │ = 최소한의 브리핑     │
│                            │  │ "오늘 서울 5도,       │
│                            │  │  회의 2개 있어요"     │
└────────────────────────────┘  └──────────────────────┘
```

270M이면 충분하다. 비상 폴백이 자연스러울 필요는 없다.

### 전략 4: 진짜 모트(Moat)는 음성 + 개인화다

사용자는 텍스트가 어디서 생성됐는지 모른다. 하지만 목소리가 자연스러운지는 0.5초 만에 안다.

DayFriend의 진짜 경쟁력 배분:
1. **음성 품질** (TTS) — **80%** ← 여기에 투자
2. **개인화된 내용** (메모리 시스템) — **15%** ← 여기에 투자
3. **텍스트 생성 품질** (LLM) — **5%** ← Multi-Provider로 해결

---

## 수정된 로드맵

### Phase 1 (지금 ~ 2주): Multi-Provider + 메모리 기초

```
1. LLM 라우터 구현 (Gemini Flash → GPT-4o-mini → DeepSeek → 폴백)
2. 사용자 프로파일 JSON + 행동 로그 SQLite
3. 매 5세션 프로파일 자동 업데이트 (Gemini Flash로)
4. 프롬프트 빌더: 프로파일을 시스템 프롬프트에 주입
```
- 비용: 개발만, API 비용 거의 0

### Phase 2 (1-2개월): 진화하는 개인화

```
1. 암묵적 피드백 수집 (섹션별 청취 시간, 스킵 패턴)
2. KTO식 명시적 피드백 ("오늘 어땠어?" → 좋았어/별로)
3. AI PERSONA 방식 재귀적 프로파일 업데이트
4. 요일별/날씨별/기분별 브리핑 패턴 학습
5. 페르소나 톤 드리프트 (시간에 따라 사용자에게 맞춰감)
```
- 비용: 추가 API 비용 월 ~1,000원/사용자

### Phase 3 (3-6개월): 프리미엄 음성 + 오프라인 폴백

```
1. 음성 클로닝 / 커스텀 보이스 (사용자가 원하는 목소리)
2. Gemma 3 270M 오프라인 폴백 (최소한의 비상 브리핑)
3. 선호 패턴 기반 프리패치 (알람 5분 전에 브리핑 미리 생성+캐싱)
4. 연합학습: "비 오는 월요일 아침, 다른 사용자들은 이런 브리핑을 좋아했다"
```

---

## 최종 비교

| 항목 | 기존 플랜의 함정 | 수정된 접근 |
|------|----------------|-----------|
| API 독립 | "자체 LLM = API 독립" | **Multi-Provider = 진짜 독립** |
| 비용 | "1.7B 온디바이스 = 비용 0" | **Gemini Flash = 거의 0 + 품질 100배** |
| 메모리 | "Memoria + Mem0 + KG" | **JSON + SQLite + 주기적 요약 = 충분** |
| 타임라인 | "6개월 후 온디바이스" | **2주 후 Multi-Provider + 메모리** |
| 투자 방향 | "LLM 품질에 투자" | **음성 품질 + 개인화에 투자** |

> **우회로가 고속도로였다.** 자체 모델을 만드는 건 산을 뚫는 것이고, Multi-Provider + 스마트 메모리는 산을 돌아가는 것이다. 목적지는 같은데 속도가 100배 다르다.

---

*위 조사 본문의 논문들은 장기적 참고 자료로 유효하다. 특히 AI PERSONA(재귀적 프로파일), PrefEval(명시적 구조화 필수), CoRLL(암묵적 피드백)은 Phase 2 개인화 구현 시 직접 참고할 핵심 논문이다.*
