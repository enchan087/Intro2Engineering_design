function [ecg_filt, baseline] = ecg_analyze(ecg, P)
% ECG 한 구간(최근 5초)을 처리한다. (L14-2 수업 코드 기반)
%   ecg : 측정 전압 (V), 열벡터
%   P   : 파라미터 struct (final.m 상단에서 설정)

% find baseline
baseline = movmean(ecg, P.baselineWin);

% baseline correction
ecg_base_corr = ecg - baseline;

% moving average filter
ecg_filt = movmean(ecg_base_corr, P.smoothWin);
end
