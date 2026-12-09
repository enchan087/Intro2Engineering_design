# 개선 기록 (CHANGELOG)

버전마다 git 태그가 붙어 있습니다. `git checkout v2` 처럼 이전 버전으로 돌아가 같은 조건에서 다시 측정해 비교할 수 있습니다.
돌아온 뒤에는 `git checkout main`.

## v0 — 제공 코드 (기준선)
- `firmware/ecg_measure_live/ecg_measure_live.ino`: Timer1 인터럽트로 A0를 250 Hz 샘플링, 25샘플씩 한 줄(CSV)로 19200 baud 전송.
- `final.m`: 시리얼에서 한 줄씩 읽어 최근 5초(1250샘플)를 버퍼에 유지. 분석 코드 없음.

## v1 — 베이스라인 교정 + 필터링 (수업 L14-2 그대로)
- `ecg_analyze.m` 추가: `baseline = movmean(ecg,51)` → `ecg - baseline` → `movmean(·,7)`.
- `final.m`: 위 그래프(원신호+baseline), 아래 그래프(필터링 결과) 실시간 표시. 창 크기는 `P.baselineWin`, `P.smoothWin`으로 조절.
- 확인(합성 신호, `tests/make_synthetic_ecg.m`): 호흡성 흔들림 0.3 V가 제거되고 R파가 0 기준으로 정렬됨.
- 관찰: 51점(0.2 s) baseline 창은 QRS(약 0.1 s)와 길이가 비슷해서 R 진폭이 0.6 V에서 약 0.4 V로 줄고, R 앞뒤에 음의 골이 생김 → filter size 실험 항목.

## v2 — R-피크 검출 + BPM (수업 L14-2 그대로)
- `ecg_analyze.m`: `threshold = max(ecg_filt)*0.7`, threshold보다 크고 양옆보다 큰 샘플을 R로 표시, `60/mean(RR)`.
- `final.m`: 필터링 파형 위에 R-피크(빨간 원), 제목에 BPM 표시.
- `ecg_params.m`: 파라미터를 한 곳에 모음 (final.m과 테스트가 같이 사용).
- `tests/run_scenarios.m`: 합성 ECG 30초를 5초 창으로 0.1초씩 밀며(실시간과 같은 방식) 채점. 그림은 `tests/out/<버전>/`.
- `tests/sweep_params.m`: filter size / threshold를 하나씩 바꿔 시나리오별 ±5 BPM 비율 출력.

### 결과 (`run_scenarios('v2')`)
| 시나리오 | Se(%) | PPV(%) | BPM오차 | NaN(%) | ±5BPM(%) |
|---|---|---|---|---|---|
| clean | 100.0 | 100.0 | 0.1 | 0.0 | 99.6 |
| noisy | 100.0 | 100.0 | 0.1 | 0.0 | 99.6 |
| wander | 100.0 | 100.0 | 0.1 | 0.0 | 99.6 |
| **spike** | 42.2 | 86.4 | 0.2 | 61.0 | **38.6** |
| amp_drop | 91.7 | 100.0 | 0.4 | 3.2 | 96.4 |
| tall_T | 100.0 | 100.0 | 0.1 | 0.0 | 99.6 |
| fast_hr | 100.0 | 100.0 | 0.5 | 0.0 | 96.4 |
| **lead_off** | 100.0 | 10.0 | 0.1 | 0.0 | **60.2** |
| inverted | 99.1 | 100.0 | 0.1 | 0.0 | 100.0 |

### filter size / threshold 실험 (`sweep_params`, ±5 BPM 비율 %)
| 설정 | clean | noisy | wander | spike | amp_drop | tall_T | fast_hr | lead_off | inverted |
|---|---|---|---|---|---|---|---|---|---|
| baselineWin=25 | 100.0 | 100.0 | 100.0 | 39.0 | 96.8 | 100.0 | 98.4 | 60.6 | 43.0 |
| baselineWin=51 | 99.6 | 99.6 | 99.6 | 38.6 | 96.4 | 99.6 | 96.4 | 60.2 | 100.0 |
| baselineWin=101 | 99.6 | 99.2 | 99.6 | 38.6 | 96.4 | **8.8** | 97.2 | 60.2 | 99.2 |
| baselineWin=151 | 99.6 | 99.2 | 99.6 | 38.6 | 96.4 | **2.0** | 96.4 | 60.2 | 99.2 |
| smoothWin=1 | 100.0 | **39.0** | 100.0 | 39.0 | 96.8 | 100.0 | 100.0 | 60.6 | 63.3 |
| smoothWin=3 | 100.0 | 100.0 | 100.0 | 39.0 | 96.8 | 100.0 | 100.0 | 60.6 | 100.0 |
| smoothWin=7 | 99.6 | 99.6 | 99.6 | 38.6 | 96.4 | 99.6 | 96.4 | 60.2 | 100.0 |
| smoothWin=11 | 98.0 | 78.1 | 97.6 | 39.0 | 94.4 | 98.0 | 96.0 | 59.4 | 97.2 |
| smoothWin=15 | 94.8 | **0.0** | 94.4 | 37.1 | 90.8 | **1.2** | 88.8 | 57.0 | 92.4 |
| thresholdRatio=0.3 | 99.6 | 99.6 | 99.6 | 61.8 | 99.2 | **0.0** | 96.4 | 60.2 | **0.0** |
| thresholdRatio=0.5 | 99.6 | 99.6 | 99.6 | 38.6 | 96.4 | 99.6 | 96.4 | 60.2 | 75.3 |
| thresholdRatio=0.7 | 99.6 | 99.6 | 99.6 | 38.6 | 96.4 | 99.6 | 96.4 | 60.2 | 100.0 |
| thresholdRatio=0.9 | 98.0 | 66.1 | 98.0 | 39.0 | 94.8 | 98.0 | 96.0 | 65.3 | 93.2 |

### 관찰한 문제와 원인 (그림: `tests/out/v2*/`)
1. **한 박동을 두 번 셈 (BPM이 약 2배)**: `v2_smoothWin1/noisy.png`, `v2_smoothWin15/noisy.png`에서는 R 꼭대기의 잔물결이 지역 최대점 2개로 잡힘. `v2_baselineWin151/tall_T.png`에서는 baseline 창이 길어 T파가 덜 깎이고 threshold를 넘음. 수업 알고리즘에는 "R 다음 일정 시간은 R이 다시 올 수 없다"는 조건이 없어서 생기는 문제.
2. **스파이크 하나가 threshold를 망침**: `v2/spike.png`. `max(ecg_filt)`가 스파이크 높이(1.0 V)가 되고 threshold 0.7 V보다 진짜 R(0.4 V)이 낮아져 R 0~1개만 검출 → BPM NaN. 스파이크가 5초 창 안에 있는 동안 계속 측정 불가 (61%).
3. **진폭 변화 구간 누락**: `amp_drop`. 큰 R과 작은 R이 한 창에 섞이면 작은 R이 0.7×max 아래로 떨어짐.
4. **전극 탈리 시 잡음을 R로 셈**: `lead_off`의 PPV 10%. 측정 불가 상태를 알려 주지 못하고 엉뚱한 BPM을 표시함.
5. 극성 반전(`inverted`)은 기본 설정에서는 S파를 대신 잡지만 매 박동 1번이라 BPM은 맞음. threshold를 낮추면(0.3) 박동당 여러 번 잡혀서 붕괴됨.
