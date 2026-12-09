function P = ecg_params()
% 처리 파라미터. filter size / threshold 실험은 여기 값만 바꾼다.
% final.m(실측)과 tests/run_scenarios.m(합성 신호)이 같은 값을 쓴다.
P.Fs = 250;              % sampling rate (Hz)
P.baselineWin = 51;      % baseline 추정 movmean 창 (samples, 51 = 0.2 s)
P.smoothWin = 7;         % 잡음 제거 movmean 창 (samples)
P.thresholdRatio = 0.5;  % threshold = median(1초 구간별 최댓값) * 이 값
P.minAmp = 0.05;         % threshold 절대 하한 (V). 이보다 작은 봉우리는 R로 보지 않음
P.refractory = 0.3;      % R 다음 이 시간(s) 안의 후보는 같은 박동으로 봄 (최대 200 BPM)

% 펌웨어 동작 표시 (tests/run_scenarios.m만 사용):
% v6 펌웨어부터 전극 탈리 샘플을 nan으로 보낸다
P.leadOffAsNaN = true;
end
