function R = run_scenarios(label, P, quiet)
% 합성 ECG로 실시간 동작을 재현해 버전별 검출 성능을 비교한다.
%   30초 신호를 final.m처럼 5초 창으로 0.1초(25샘플)씩 밀면서 ecg_analyze 호출.
%   label : 그림 저장 폴더 이름 (예: 'v2'). 비우면 그림 저장 안 함
%   P     : 파라미터 (생략 시 ecg_params())
%   quiet : true면 표 출력 안 함 (sweep_params.m용)
% 지표: Se = 실제 R 중 검출한 비율, PPV = 검출한 것 중 진짜 R 비율,
%       BPM오차 = 숫자가 나온 창의 평균 오차, NaN = BPM을 못 낸 창 비율,
%       ±5BPM = 정답과 5 BPM 이내인 창 비율
%               (전극 탈리가 섞였거나 정답 R이 2개 미만인 창은 NaN 표시가 정답)
% 사용 예: cd tests; run_scenarios('v2')
if isempty(which('ecg_analyze'))  % compare_versions가 다른 버전을 올려 둔 경우는 그대로 사용
    addpath(fileparts(fileparts(mfilename('fullpath'))));
end
if nargin < 1, label = ''; end
if nargin < 2 || isempty(P), P = ecg_params(); end
if nargin < 3, quiet = false; end
Fs = P.Fs;  win = 5*Fs;  hop = 25;  dur = 30;
tol = 0.06;  % R-피크 위치 허용 오차 (s)

S = scenario_list();
if ~quiet
    fprintf('\n%-10s %6s %6s %8s %6s %8s  %s\n', '시나리오', 'Se(%)', 'PPV(%)', ...
        'BPM오차', 'NaN(%)', '±5BPM(%)', '설명');
end
R = struct('name', {}, 'se', {}, 'ppv', {}, 'mae', {}, 'nan', {}, 'ok', {});
for k = 1:numel(S)
    [ecg, r_true, lead_off] = make_synthetic_ecg(S(k).scn, Fs, dur);
    if isfield(P, 'leadOffAsNaN') && P.leadOffAsNaN
        ecg(lead_off) = NaN;   % v6 펌웨어: 전극 탈리 샘플을 nan으로 전송
    end
    tp = 0; fp = 0; fn = 0; err = []; ok = []; nn = [];
    for st = 1:hop:numel(ecg)-win+1
        seg = ecg(st:st+win-1);
        [~, ~, pk, hr] = ecg_analyze(seg, P);
        t0 = (st-1)/Fs;
        det = t0 + (pk(:)-1)/Fs;
        tru = r_true(r_true >= t0 & r_true < t0 + 5);

        % 창 가장자리(tol 이내)는 R파가 잘려 있으므로 채점에서 뺀다
        inner = @(x) x(x >= t0 + tol & x <= t0 + 5 - tol);
        used = false(size(tru));
        for d = inner(det)'
            j = find(abs(tru - d) <= tol & ~used, 1);
            if isempty(j), fp = fp + 1; else, used(j) = true; tp = tp + 1; end
        end
        fn = fn + sum(~used & tru >= t0 + tol & tru <= t0 + 5 - tol);

        % BPM 채점: 전극 탈리가 섞였거나 심전도가 없는 창은 NaN('--' 표시)이 정답
        nn(end+1) = isnan(hr); %#ok<AGROW>
        if any(lead_off(st:st+win-1)) || numel(tru) < 2
            ok(end+1) = isnan(hr); %#ok<AGROW>
        else
            hr_true = 60/mean(diff(tru));
            e = abs(hr - hr_true);
            err(end+1) = e; %#ok<AGROW>
            ok(end+1) = e <= 5; %#ok<AGROW>   % NaN이면 false
        end
    end
    R(k).name = S(k).name;
    R(k).se = 100*tp/(tp+fn);
    R(k).ppv = 100*tp/(tp+fp);
    R(k).mae = mean(err, 'omitnan');
    R(k).nan = 100*mean(nn);
    R(k).ok = 100*mean(ok);
    if ~quiet
        fprintf('%-10s %6.1f %6.1f %8.1f %6.1f %8.1f  %s\n', R(k).name, R(k).se, ...
            R(k).ppv, R(k).mae, R(k).nan, R(k).ok, S(k).desc);
    end

    if ~isempty(label), save_figure(label, S(k), ecg, r_true, P); end
end
end

function S = scenario_list()
% 측정 중 생길 수 있는 문제 상황 (괄호: 실제로 재현하는 방법)
S = struct('name', {}, 'desc', {}, 'scn', {}, 'show_t0', {});
S(end+1) = struct('name', 'clean',    'desc', '정상 (가만히 앉아서)', 'scn', struct(), 'show_t0', 10);
S(end+1) = struct('name', 'noisy',    'desc', '잡음 큼 (RL 전극 뗌, 케이블 흔들림)', ...
    'scn', struct('noise', 0.05, 'mains', 0.03), 'show_t0', 10);
S(end+1) = struct('name', 'wander',   'desc', '베이스라인 흔들림 (심호흡, 몸 움직임)', ...
    'scn', struct('wander', 0.4), 'show_t0', 10);
S(end+1) = struct('name', 'spike',    'desc', '움직임 스파이크 (전극 톡 치기)', ...
    'scn', struct('spikes', [6.3 14.2 22.7], 'spike_amp', 1.5), 'show_t0', 12);
S(end+1) = struct('name', 'spike_weak', 'desc', '약한 신호(R 0.2 V) + 스파이크 (접촉 나쁜 전극 건드림)', ...
    'scn', struct('r_amp', 0.2, 'spikes', [6.3 14.2 22.7], 'spike_amp', 1.5), 'show_t0', 12);
S(end+1) = struct('name', 'spike_mid', 'desc', '박동 사이에 떨어진 스파이크', ...
    'scn', struct('spike_between', [8 18 28], 'spike_amp', 1.5), 'show_t0', 4);
S(end+1) = struct('name', 'missed',   'desc', '박동 하나가 순간 약해짐 (움직임, 접촉 순간 불량)', ...
    'scn', struct('weak_beats', [8 18 28]), 'show_t0', 4);
S(end+1) = struct('name', 'amp_drop', 'desc', 'R 진폭 감소 (자세 변경, 전극 접촉 약화)', ...
    'scn', struct('amp_drop_at', 15), 'show_t0', 12);
S(end+1) = struct('name', 'tall_T',   'desc', 'T파 큼 (전극 위치 변경)', ...
    'scn', struct('t_amp', 0.4), 'show_t0', 10);
S(end+1) = struct('name', 'fast_hr',  'desc', '빠른 심박 150 BPM (운동 직후)', ...
    'scn', struct('hr', 150), 'show_t0', 10);
S(end+1) = struct('name', 'slow_hr',  'desc', '느린 심박 45 BPM (운동선수 안정시)', ...
    'scn', struct('hr', 45), 'show_t0', 10);
S(end+1) = struct('name', 'lead_off', 'desc', '전극 탈리 12~17 s (전극 하나 뗌)', ...
    'scn', struct('lead_off', [12 17]), 'show_t0', 9);
S(end+1) = struct('name', 'flat',     'desc', '심전도 없음 (A0 선 빠짐, AD8232 전원 불량)', ...
    'scn', struct('r_amp', 0), 'show_t0', 10);
S(end+1) = struct('name', 'inverted', 'desc', '극성 반전 (LA/RA 전극 바꿔 붙임)', ...
    'scn', struct('invert', true), 'show_t0', 10);
end

function save_figure(label, s, ecg, r_true, P)
% 대표 5초 창 하나를 그려 tests/out/<label>/<시나리오>.png 로 저장
Fs = P.Fs;
st = round(s.show_t0*Fs) + 1;
seg = ecg(st:st + 5*Fs - 1);
[ecg_filt, ~, pk, hr] = ecg_analyze(seg, P);
t = (0:numel(seg)-1)'/Fs;
tru = r_true(r_true >= s.show_t0 & r_true < s.show_t0 + 5) - s.show_t0;

fig = figure('Visible', 'off', 'Position', [0 0 900 300]);
plot(t, ecg_filt, 'k'); grid on; hold on;
plot([t(pk); NaN], [ecg_filt(pk); NaN], 'ro', 'LineWidth', 1.5);  % NaN: 피크 0개여도 범례 유지
yl = ylim;
plot([tru; NaN], yl(1) + 0.05*(yl(2)-yl(1)) + 0*[tru; NaN], 'g^', 'MarkerFaceColor', 'g');
hold off;
xlabel('Time (Seconds)'); ylabel('ECG (V)');
title(sprintf('[%s] %s — Heart Rate: %.1f BPM (정답 %.1f)', label, s.name, hr, ...
    60/mean(diff(tru))), 'Interpreter', 'none');
legend('Filtered ECG', '검출 R', '실제 R', 'Location', 'eastoutside');
out = fullfile(fileparts(mfilename('fullpath')), 'out', label);
if ~exist(out, 'dir'), mkdir(out); end
exportgraphics(fig, fullfile(out, [s.name '.png']));
close(fig);
end
