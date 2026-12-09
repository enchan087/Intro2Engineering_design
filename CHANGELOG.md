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
