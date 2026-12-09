function [ecg, r_true, lead_off] = make_synthetic_ecg(scn, Fs, dur)
% 실측 문제 상황을 흉내 낸 합성 ECG (AD8232 출력 근사, V 단위, 열벡터)
%   scn      : 시나리오 struct. 없는 필드는 아래 기본값 사용
%   r_true   : 실제 R-피크 시각 (s)   -> 검출 결과 채점용
%   lead_off : 전극 탈리 구간 샘플 (logical)
d.seed = 1;  d.hr = 72;  d.r_amp = 0.6;  d.t_amp = 0.15;
d.noise = 0.01;  d.mains = 0;  d.wander = 0.05;
d.spikes = [];  d.spike_amp = 2.0;
d.spike_between = [];   % k번째와 k+1번째 R 한가운데에 스파이크
d.weak_beats = [];      % 이 번호의 박동은 진폭 15%로 (순간적인 신호 약화)
d.amp_drop_at = Inf;  d.amp_drop_to = 0.25;
d.lead_off = [];  d.invert = false;
f = fieldnames(d);
for k = 1:numel(f)
    if ~isfield(scn, f{k}), scn.(f{k}) = d.(f{k}); end
end
rng(scn.seed);

N = round(dur*Fs);
t = (0:N-1)'/Fs;

% R-피크 시각 (심박 변이 3%)
r_true = [];
tb = 0.3;
while tb < dur
    r_true(end+1,1) = tb; %#ok<AGROW>
    tb = tb + 60/scn.hr*(1 + 0.03*randn);
end

% P, Q, R, S, T 파 = 가우시안 합 [시각(R 기준 s), 진폭(V), 폭(s)]
w = zeros(N,1);
for k = 1:numel(r_true)
    a = scn.r_amp;
    if r_true(k) >= scn.amp_drop_at, a = scn.amp_drop_to; end
    if any(k == scn.weak_beats), a = 0.15*a; end
    g = a/0.6;   % 전극 접촉이 나빠지면 파형 전체가 작아짐
    waves = [-0.20  0.08*g       0.025;
             -0.035 -0.08*g      0.010;
              0      a           0.010;
              0.035 -0.20*g      0.012;
              0.25   scn.t_amp*g 0.045];
    for j = 1:size(waves,1)
        w = w + waves(j,2)*exp(-((t - r_true(k) - waves(j,1)).^2)/(2*waves(j,3)^2));
    end
end
if scn.invert, w = -w; end
if scn.r_amp == 0, r_true = []; end   % 심전도 없음: 맞혀야 할 R도 없음

% 베이스라인 흔들림(호흡/움직임) + 잡음 + 전원 잡음
ecg = 1.65 + w + scn.wander*sin(2*pi*0.3*t) + 0.5*scn.wander*sin(2*pi*0.07*t) ...
      + scn.noise*randn(N,1) + scn.mains*sin(2*pi*60*t);

% 움직임 아티팩트 (짧고 큰 스파이크)
ts = [scn.spikes(:); (r_true(scn.spike_between) + r_true(scn.spike_between + 1))/2];
for k = 1:numel(ts)
    ecg = ecg + scn.spike_amp*exp(-((t - ts(k)).^2)/(2*0.015^2));
end

% 전극 탈리: 입력이 떠서 전원 잡음이 크게 들어오고 출력이 포화됨
lead_off = false(N,1);
if ~isempty(scn.lead_off)
    lead_off = t >= scn.lead_off(1) & t < scn.lead_off(2);
    ecg(lead_off) = 1.65 + 3*sin(2*pi*60*t(lead_off));
    r_true(r_true >= scn.lead_off(1) & r_true < scn.lead_off(2)) = [];
end

% Arduino ADC(10 bit, 5 V) 양자화 + 소수 3자리 전송
ecg = min(max(ecg, 0), 3.3);
ecg = round(round(ecg/(5/1023))*(5/1023), 3);
end
