function [ecg_filt, baseline, peak_idx, heart_rate] = ecg_analyze(ecg, P)
% ECG 한 구간(최근 5초)을 처리한다. (L14-2 수업 코드 기반)
%   ecg : 측정 전압 (V), 열벡터
%   P   : 파라미터 struct (ecg_params.m)
%   peak_idx   : 검출한 R-피크 샘플 번호
%   heart_rate : BPM (피크가 2개 미만이면 NaN)

% find baseline
baseline = movmean(ecg, P.baselineWin);

% baseline correction
ecg_base_corr = ecg - baseline;

% moving average filter
ecg_filt = movmean(ecg_base_corr, P.smoothWin);

% find peaks: threshold보다 크고 양옆 샘플보다 큰 점
threshold = max(ecg_filt) * P.thresholdRatio;
is_peak = zeros(size(ecg_filt), 'logical');
for i = 2 : length(ecg_filt) - 1
    if (ecg_filt(i) > threshold) && ...
            (ecg_filt(i) > ecg_filt(i-1)) && (ecg_filt(i) > ecg_filt(i+1))
        is_peak(i) = true;
    end
end
peak_idx = find(is_peak);

% heart rate
beat_time = (peak_idx - 1) / P.Fs;
RR_interval = beat_time(2:end) - beat_time(1:end-1);
heart_rate = 60 / mean(RR_interval);
end
