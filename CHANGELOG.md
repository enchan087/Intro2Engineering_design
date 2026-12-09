# 개선 기록 (CHANGELOG)

버전마다 git 태그가 붙어 있습니다. `git checkout v2` 처럼 이전 버전으로 돌아가 같은 조건에서 다시 측정해 비교할 수 있습니다.
돌아온 뒤에는 `git checkout main`.

## v0 — 제공 코드 (기준선)
- `firmware/ecg_measure_live/ecg_measure_live.ino`: Timer1 인터럽트로 A0를 250 Hz 샘플링, 25샘플씩 한 줄(CSV)로 19200 baud 전송.
- `final.m`: 시리얼에서 한 줄씩 읽어 최근 5초(1250샘플)를 버퍼에 유지. 분석 코드 없음.
