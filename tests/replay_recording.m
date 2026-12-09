function R = replay_recording(file, tags, ref_bpm, show_t)
% final.m이 저장한 실측 기록을 여러 버전으로 다시 처리해 '같은 데이터'에서 비교한다.
%   file    : recordings/rec_*.mat
%   tags    : 비교할 버전, 예 {'v2','v7'}. 'current' = 작업 중인 파일. 생략 시 v2~v7
%   ref_bpm : 손목 맥박(30초 x 2)이나 스마트워치로 잰 기준 BPM. 생략 또는 [] 가능
%   show_t  : 이 시각(s)에 끝나는 5초 파형을 버전별로 그림. 생략 시 기록 가운데
% 그림은 기록 파일 옆에 <이름>_bpm.png (시간에 따른 BPM), <이름>_wave.png (파형+검출 R)
% 사용 예: cd tests; replay_recording('../recordings/rec_20261210_101500.mat', {'v2','v6'}, 72, 20)
if nargin < 2 || isempty(tags), tags = {'v2', 'v3', 'v4', 'v5', 'v6', 'v7'}; end
if nargin < 3, ref_bpm = []; end
restore = onCleanup(@() use_version(''));  % 오류/Ctrl+C로 멈춰도 현재 코드로 복귀
S = load(file);                       % ecg_all, Fs, P (측정 당시 파라미터)
ecg = S.ecg_all;  Fs = S.Fs;
win = 5*Fs;  hop = 25;                % final.m과 같이 5초 창, 한 줄(25샘플)마다 갱신
N = numel(ecg);
if N < win, error('기록이 5초보다 짧음 (%.1f s)', N/Fs); end
if nargin < 4 || isempty(show_t), show_t = (N/Fs + 5)/2; end
st_show = min(max(round(show_t*Fs) - win + 1, 1), N - win + 1);

starts = 1:hop:N-win+1;
t_end = (starts - 1 + win)/Fs;        % 화면에 그 BPM이 표시되는 시각
[folder, name] = fileparts(file);

f1 = figure('Position', [0 0 1000 400]);  hold on;  grid on;
f2 = figure('Position', [0 0 1000 200*numel(tags)]);
fprintf('\n%s (%.1f s)\n%-8s %10s %7s %12s', name, N/Fs, '버전', 'BPM중앙값', 'NaN(%)', '급변(회)');
if ~isempty(ref_bpm), fprintf(' %13s', sprintf('±5(%%, 기준 %g)', ref_bpm)); end
fprintf('\n');
R = struct('tag', {}, 'hr', {}, 'med', {}, 'nan', {}, 'jumps', {}, 'ok', {});
for k = 1:numel(tags)
    if strcmp(tags{k}, 'current'), use_version(''); else, use_version(tags{k}); end
    P = ecg_params();
    hr = zeros(size(starts));
    for i = 1:numel(starts)
        [~, ~, ~, hr(i)] = ecg_analyze(ecg(starts(i):starts(i)+win-1), P);
    end
    R(k).tag = tags{k};
    R(k).hr = hr;
    R(k).med = median(hr, 'omitnan');
    R(k).nan = 100*mean(isnan(hr));
    R(k).jumps = sum(abs(diff(hr)) > 10);  % 0.1초 만에 10 BPM 넘게 바뀐 횟수 (심박은 이렇게 못 바뀜)
    R(k).ok = NaN;
    fprintf('%-8s %10.1f %7.1f %12d', tags{k}, R(k).med, R(k).nan, R(k).jumps);
    if ~isempty(ref_bpm)
        R(k).ok = 100*mean(abs(hr - ref_bpm) <= 5);
        fprintf(' %13.1f', R(k).ok);
    end
    fprintf('\n');

    figure(f1);
    plot(t_end, hr, 'LineWidth', 1.2, 'DisplayName', tags{k});

    figure(f2);
    subplot(numel(tags), 1, k);
    [ecg_filt, ~, pk, h] = ecg_analyze(ecg(st_show:st_show+win-1), P);
    tt = (st_show - 1 + (0:win-1)')/Fs;
    plot(tt, ecg_filt, 'k');  grid on;  hold on;
    plot([tt(pk); NaN], [ecg_filt(pk); NaN], 'ro', 'LineWidth', 1.5);
    hold off;
    ylabel('ECG (V)');
    title(sprintf('%s — Heart Rate: %.1f BPM', tags{k}, h), 'Interpreter', 'none');
end

figure(f1);
if ~isempty(ref_bpm), yline(ref_bpm, 'k--', 'DisplayName', '기준'); end
ylim([0 220]);  xlim([t_end(1) t_end(end)]);  xlabel('Time (Seconds)');  ylabel('BPM');
title(sprintf('%s: 같은 기록, 버전별 BPM (선이 끊긴 곳 = "--" 표시, 겹친 선 = 같은 결과)', name), ...
    'Interpreter', 'none');
legend('Location', 'eastoutside');
figure(f2);  xlabel('Time (Seconds)');
exportgraphics(f1, fullfile(folder, [name '_bpm.png']));
exportgraphics(f2, fullfile(folder, [name '_wave.png']));
fprintf('그림: %s_bpm.png, %s_wave.png\n', fullfile(folder, name), fullfile(folder, name));
end
