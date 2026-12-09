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

% 전극 탈리: 펌웨어가 보낸 nan이 창 안에 있으면 그 사이 잡음을 R로 세지 않도록 측정 불가 처리
if any(isnan(ecg))
    peak_idx = zeros(0, 1);
    heart_rate = NaN;
    return;
end

% threshold: 1초 구간마다 최댓값을 구하고 그 median을 기준으로 삼는다.
% 전체 max를 쓰면 스파이크 하나가 기준을 끌어올려 진짜 R을 놓친다.
% 스파이크는 1초 구간 하나에만 들어가므로 median은 거의 변하지 않는다.
seg_len = P.Fs;                                    % 1 s
n_seg = max(1, floor(length(ecg_filt) / seg_len)); % 측정 시작 직후(1초 미만)도 1구간
seg_max = zeros(n_seg, 1);
for k = 1 : n_seg
    seg = ecg_filt((k-1)*seg_len + 1 : min(k*seg_len, end));
    seg_max(k) = max(seg);
end
threshold = median(seg_max) * P.thresholdRatio;

% 심전도가 없으면(A0 선 빠짐 등) 잡음만 남아 threshold도 몇 mV로 내려가고,
% 잡음 봉우리를 R로 세어 그럴듯한 BPM이 나온다. 그래서 절대 하한을 둔다.
threshold = max(threshold, P.minAmp);

% find peaks: threshold보다 크고 양옆 샘플보다 큰 점
is_peak = zeros(size(ecg_filt), 'logical');
for i = 2 : length(ecg_filt) - 1
    if (ecg_filt(i) > threshold) && ...
            (ecg_filt(i) > ecg_filt(i-1)) && (ecg_filt(i) > ecg_filt(i+1))
        is_peak(i) = true;
    end
end
peak_idx = find(is_peak);

% refractory period: 심장은 R 직후 P.refractory 초 동안 다시 뛸 수 없다.
% 그 안에 들어온 후보(R 꼭대기 잔물결, T파)는 둘 중 큰 것만 남긴다.
keep = zeros(0, 1);
for k = 1 : length(peak_idx)
    i = peak_idx(k);
    if isempty(keep) || (i - keep(end)) > P.refractory * P.Fs
        keep(end+1, 1) = i; %#ok<AGROW>
    elseif ecg_filt(i) > ecg_filt(keep(end))
        keep(end) = i;
    end
end
peak_idx = keep;

% heart rate
beat_time = (peak_idx - 1) / P.Fs;
RR_interval = beat_time(2:end) - beat_time(1:end-1);

% R을 하나 놓치면 RR이 약 2배, 스파이크를 R로 세면 RR이 쪼개져 짧아진다.
% mean은 이런 값 하나에 끌려가지만 median은 거의 안 변한다.
% (튀는 RR만 빼고 mean 하는 방식도 시도했으나 허용 범위 값에 민감했음: CHANGELOG v5)
heart_rate = 60 / median(RR_interval);
end
