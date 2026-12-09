# 실시간 ECG R-피크 검출기 (Arduino Uno + AD8232 + MATLAB)

Arduino가 250 Hz로 ECG를 보내면 MATLAB이 베이스라인 교정, 필터링, R-피크 검출을 하고 BPM을 실시간으로 표시합니다.
제공 코드(`ref/`)에서 시작해 버전마다 문제 하나를 찾아 고쳤고, 각 버전은 git 태그(`v0`~`v7`)로 남아 있습니다.
버전별 문제, 원인, 해결, 결과는 [CHANGELOG.md](CHANGELOG.md)에 정리되어 있습니다.

## 구성
| 파일 | 역할 |
|---|---|
| `firmware/ecg_measure_live/ecg_measure_live.ino` | A0 250 Hz 샘플링, 25개/줄 CSV 전송. v6부터 전극 탈리(LO±) 샘플은 `nan` |
| `final.m` | 시리얼 수신 → 최근 5초 버퍼 → `ecg_analyze` → 그래프 + BPM 표시 |
| `ecg_analyze.m` | 베이스라인 교정, 필터링, R-피크 검출, BPM 계산 |
| `ecg_params.m` | filter size, threshold 등 파라미터 (실측/테스트 공용) |
| `tests/` | 합성 ECG로 문제 상황을 재현하고 버전끼리 비교하는 도구 |
| `Makefile` | arduino-cli 빌드/업로드 |

## 배선 (L14-2)
AD8232 3.3V → Arduino 3.3V, GND → GND, OUTPUT → A0, LO+ → D10, LO− → D11.
전극: LA(왼팔), RA(오른팔), RL(오른다리, 잡음 감소).

## 실행
```bash
make ports                                   # 보드 포트 확인
make upload PORT=/dev/cu.usbmodemXXXX        # 컴파일 + 업로드 (PORT 생략 시 자동 탐색)
```
MATLAB에서 `final.m` 실행. 포트는 `final.m`의 `port = port_list(end);`에서 환경에 맞게 바꿉니다. figure 창을 닫으면 측정이 끝납니다.

<!-- AUTO-GENERATED: Makefile -->
| 명령 | 설명 |
|---|---|
| `make compile` | `arduino-cli compile --fqbn arduino:avr:uno --output-dir build firmware/ecg_measure_live` |
| `make upload [PORT=...]` | compile 후 `arduino-cli upload`. PORT 생략 시 `arduino-cli board list`에서 `arduino:avr` 보드 자동 선택 |
| `make ports` | `arduino-cli board list` |

`FQBN` 기본값 `arduino:avr:uno` (`make compile FQBN=...`로 변경).
<!-- /AUTO-GENERATED -->

## 파라미터 (`ecg_params.m`)
<!-- AUTO-GENERATED: ecg_params.m -->
| 이름 | 값 | 의미 | 도입 |
|---|---|---|---|
| `Fs` | 250 | sampling rate (Hz) | v2 |
| `baselineWin` | 51 | baseline 추정 movmean 창 (samples, 0.2 s) | v1 |
| `smoothWin` | 7 | 잡음 제거 movmean 창 (samples) | v1 |
| `thresholdRatio` | 0.5 | threshold = median(1초 구간별 최댓값) × 이 값 | v2 (0.7×max) → v4 |
| `minAmp` | 0.05 | threshold 절대 하한 (V) | v7 |
| `refractory` | 0.3 | R 다음 이 시간(s) 안의 후보는 같은 박동 (최대 200 BPM) | v3 |
| `leadOffAsNaN` | true | 펌웨어가 탈리 샘플을 `nan`으로 보냄 (tests만 사용) | v6 |
<!-- /AUTO-GENERATED -->

## 버전 이동
```bash
git tag                 # v0 ~ v7
git checkout v2         # 수업 기본 코드 상태로 (MATLAB + 펌웨어 모두)
make upload             # 펌웨어도 그 버전으로 바꾸려면
git checkout main       # 최신으로 복귀
```
| 태그 | 내용 |
|---|---|
| v0 | 제공 코드 (수신만) |
| v1 | `movmean(ecg,51)` 베이스라인 교정 + 7점 이동평균 (L14-2) |
| v2 | `0.7*max` threshold + 양옆 비교로 R 검출, `60/mean(RR)` (L14-2) |
| v3 | 불응기 0.3 s: 한 박동 중복 검출(R 잔물결, T파) 제거 |
| v4 | threshold를 1초 구간 최댓값의 median 기준으로: 스파이크/진폭 변화에 강건 |
| v5 | BPM을 `60/median(RR)`로: 놓친 박동, 스파이크로 생긴 틀린 RR에 강건 |
| v6 | 펌웨어 LO± 감지 → `nan` 전송, MATLAB은 '전극 탈리' 표시 |
| v6.1 | 측정 기록 저장 + `replay_recording` (분석 변화 없음) |
| v7 | threshold 절대 하한 `minAmp` 0.05 V: 심전도가 없을 때 잡음으로 가짜 BPM 표시 방지 |

## 합성 신호 테스트 (하드웨어 없이 비교)
```matlab
cd tests
run_scenarios('v7')                               % 시나리오별 Se/PPV/BPM 오차, 그림은 tests/out/v7/
sweep_params                                      % filter size / threshold를 바꿔 가며 비교
compare_versions({'v2','v3','v4','v5','v6','v7'}) % 태그별 코드를 꺼내 같은 조건으로 비교
```

<!-- AUTO-GENERATED: tests/*.m 함수 헤더 -->
| 함수 | 하는 일 |
|---|---|
| `R = run_scenarios(label, P, quiet)` | 합성 30초를 5초 창, 0.1초 간격으로 채점. `label`이 있으면 `tests/out/<label>/`에 그림 저장 |
| `sweep_params()` | `baselineWin`, `smoothWin`, `thresholdRatio`, `refractory`, `minAmp`를 하나씩 바꿔 ±5 BPM 비율 표 출력 |
| `compare_versions(tags)` | 태그별 `ecg_analyze.m`/`ecg_params.m`으로 같은 시나리오 실행, markdown 표 출력 |
| `R = replay_recording(file, tags, ref_bpm, show_t)` | 실측 기록(.mat)을 버전별로 재처리, 표 + `_bpm.png`/`_wave.png` |
| `[ecg, r_true, lead_off] = make_synthetic_ecg(scn, Fs, dur)` | 시나리오 struct로 합성 ECG 생성 (ADC 양자화, 3.3 V 포화 포함) |
| `use_version(tag)` | 태그 코드를 MATLAB path에 올림. `''`이면 현재 코드로 복귀 |
<!-- /AUTO-GENERATED -->

채점 규칙: 전극 탈리가 섞였거나 심전도가 없는(정답 R 2개 미만) 5초 창은 '--'(NaN) 표시가 정답입니다.
30초 합성 신호를 `final.m`과 같은 방식(5초 창, 0.1초씩 이동)으로 처리해 채점합니다. 시드가 고정되어 있어 결과가 매번 같습니다.

±5 BPM 이내 비율 (%):
| 버전 | clean | noisy | wander | spike | spike_weak | spike_mid | missed | amp_drop | tall_T | fast_hr | slow_hr | lead_off | flat | inverted |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| v2 | 99.6 | 99.6 | 99.6 | 38.6 | 38.6 | 39.8 | 60.2 | 96.4 | 99.6 | 96.4 | 100.0 | 60.2 | 0.4 | 100.0 |
| v3 | 100.0 | 100.0 | 100.0 | 39.0 | 39.0 | 40.2 | 60.6 | 96.8 | 100.0 | 100.0 | 100.0 | 60.6 | 0.4 | 100.0 |
| v4 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 40.2 | 60.6 | 100.0 | 100.0 | 100.0 | 100.0 | 60.6 | 0.0 | 100.0 |
| v5 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 60.6 | 0.0 | 100.0 |
| v6 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 0.0 | 100.0 |
| v7 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 | 100.0 |

v2에서 baseline/smooth 창 크기와 threshold를 바꿨을 때 무너지는 경우(`tests/out/v2_*`)는 CHANGELOG v2에 있습니다.

## 실측 기록 저장과 재생 (같은 데이터로 버전 비교)
`final.m`은 측정한 전체 신호를 **figure 창을 닫아 끝낼 때** `recordings/rec_<날짜_시각>.mat`로 저장합니다 (`ecg_all`, `Fs`, 측정 당시 파라미터 `P`). Ctrl+C로 멈추면 저장되지 않습니다.

```matlab
cd tests
replay_recording('../recordings/rec_20261210_101500.mat', {'v2','v6'}, 72, 20)
%                 기록 파일                               비교 버전    기준BPM  파형을 볼 시각(s)
```
- 표: 버전별 BPM 중앙값, `--` 표시 비율(NaN %), 0.1초 만에 10 BPM 넘게 바뀐 횟수(급변), 기준 BPM ±5 이내 비율.
  ±5 비율은 `--` 표시도 실패로 세므로, 전극 탈리 구간이 있으면 NaN 비율과 함께 보세요.
- 그림: 기록 파일 옆에 `<이름>_bpm.png`(시간에 따른 BPM, 버전별 선), `<이름>_wave.png`(지정 시각 5초 파형 + 버전별 검출 R).
- `'current'`를 버전 목록에 넣으면 커밋 전 작업 중인 코드로 처리합니다. `ecg_params.m`을 바꿔 가며 filter size를 실험할 때 씁니다.
- 주의: v6 펌웨어로 녹화한 기록에는 탈리 구간이 `nan`으로 들어 있습니다. 그래서 옛 버전도 그 구간을 잡음이 아닌 빈칸으로 봅니다.
  옛 버전이 탈리 잡음에 속는 모습을 보이려면 `git checkout v5` 후 `make upload`로 옛 펌웨어를 올려서 녹화하세요.

## 실측으로 확인할 것
위 결과는 **합성 신호** 기준입니다. 과제는 실제 측정 결과로 설명해야 하므로 아래 조건을 실제로 만들어 녹화하고, `replay_recording`으로 v2~v7을 같은 기록에서 비교하세요.
기준 심박은 손목 맥박을 30초 세어 ×2 하거나 스마트워치 값을 씁니다. 조건마다 30초 이상 녹화하고 파일 이름에 조건을 메모해 두면 편합니다.

| 시나리오 | 실제로 재현하는 방법 | v2에서 예상되는 증상 |
|---|---|---|
| clean | 의자에 가만히 앉기 | 정상 |
| noisy / filter size | RL 전극 떼기, 케이블 흔들기, `smoothWin`을 1이나 15로 | 박동당 2번 검출, BPM 약 2배 |
| tall_T | `baselineWin`을 151로, 전극 위치 바꾸기 | T파를 R로 셈, BPM 약 2배 |
| spike / spike_mid | 측정 중 전극을 손가락으로 톡 치기 | BPM이 'NaN'이 되거나 튐 |
| amp_drop / missed | 측정 중 팔 자세 바꾸기, 전극 살짝 들기 | 작은 R 누락, BPM 낮게 |
| fast_hr | 제자리 뛰기 1분 직후 측정 | (v2도 대체로 정상) |
| lead_off | 측정 중 전극 하나 떼기 | 잡음으로 엉뚱한 BPM 표시 |
| flat | 측정 중 A0 선 빼기 (v6 이하에서) | 심전도 없이 잡음으로 그럴듯한 BPM 표시 |
| inverted | LA와 RA 전극 바꿔 붙이기 | S파를 R로 표시 (BPM은 맞음) |

## 남은 문제 (v7)
1. 스파이크는 여전히 R로 표시됨(빨간 원). BPM은 median RR 덕분에 견디지만 그림의 표시는 틀림.
2. 순간적으로 약해진 박동은 놓침 (BPM은 견딤).
3. 극성 반전 시 S파 위치에 표시됨 (BPM은 맞음).
4. 전극을 다시 붙인 직후 AD8232 출력이 자리 잡는 과도 구간은 합성 신호에 넣지 않았음. 실측에서 확인 필요.
5. 측정 시작 후 약 2초, 탈리 후 재부착 뒤 5초 동안은 '--' 표시 (5초 창 기준이라).
6. MATLAB 처리와 그리기가 한 줄(0.1 s)보다 오래 걸리면 시리얼 데이터가 쌓여 화면이 늦어질 수 있음. 실측에서 지연이 커지는지 확인 필요.
7. 합성 신호에는 근육 잡음(EMG), 큰 심박 변이 등이 없음. 실측 결과가 다를 수 있음.
8. 필터 후 R 높이가 `minAmp`(0.05 V)보다 작게 측정되면 '--'만 표시됨. 실측에서 R 높이 확인 필요.
9. LO+/LO−를 연결하지 않으면 입력 핀이 떠서 '전극 탈리'가 무작위로 표시됨. 배선 필수 (코드 리뷰 MEDIUM, 미수정).

## AI 활용 내역
- **수업 코드 그대로 (AI 없음)**: v1, v2의 `movmean(ecg,51)`, `movmean(·,7)`, `threshold = 0.7*max`, 양옆 비교 for문, `60/mean(RR)` (L14-2 슬라이드).
- **AI(Claude) 도움**:
  - `tests/` 전체: 합성 ECG 생성, 시나리오 채점, 파라미터 sweep, 버전 비교, 실측 기록 재생 도구.
  - `final.m`의 측정 기록 저장 부분.
  - v3 불응기, v4 구간 median threshold, v5 median RR: 문제 원인 분석과 해결 아이디어. 코드에는 수업에서 다룬 함수만 사용 (for, if, `median`, `max`, `min`, `floor`, `find`, `isempty`, 논리 인덱싱).
  - v6 펌웨어 LO± 감지(`digitalRead`, `nan` 전송)와 MATLAB의 `any(isnan(ecg))` 처리.
  - v7 `minAmp` 하한: AI 코드 리뷰에서 문제를 찾음. 코드는 수업 함수 `max`만 사용.
  - 테스트 도구의 `onCleanup`(수업 범위 밖): 비교/재생이 멈춰도 MATLAB path를 현재 코드로 되돌림.
  - 발표 영상에서 각 코드가 어떻게 동작하고 왜 그 문제에 맞는지는 CHANGELOG의 "문제 → 원인 → 해결 → 결과" 순서로 설명할 수 있습니다.
