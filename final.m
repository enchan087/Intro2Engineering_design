
clear; clc;

% Arduino board connection
baud_rate = 19200;

port_list = serialportlist('available'); 
port = port_list(end);  % 본인 환경에 맞게 수정
s = serialport(port,baud_rate);

% Measurement parameter
Fs = 250; % Hz
measureTime = 5; % second
ecg = [];
ecg_all = [];  % 측정 전체 기록 (종료 시 recordings/에 저장 -> tests/replay_recording.m으로 재처리)

% Processing parameter (filter size / threshold는 ecg_params.m에서 바꿈)
P = ecg_params();

fig = figure(1); clf;
while isgraphics(fig)  % figure 종료 시 측정 종료

    % ECG measurement   
    data = readline(s);
    new_ecg = str2double(split(data,',')); 
    ecg = [ecg; new_ecg];
    ecg_all = [ecg_all; new_ecg];
    if length(ecg) > Fs * measureTime            
        ecg = ecg(end-Fs*measureTime+1:end);
    end
    
    t = (0 : length(ecg) - 1) / Fs;


    % baseline correction + filtering + R-peak detection
    [ecg_filt, baseline, peak_idx, heart_rate] = ecg_analyze(ecg, P);

    subplot(2,1,1); plot(t,ecg); grid on;
    hold on;
    plot(t,baseline,'r','LineWidth',2);
    hold off;
    xlabel('Time (Seconds)'); ylabel('ECG (V)');
    legend('Recorded ECG','Baseline');

    subplot(2,1,2); plot(t,ecg_filt,'k'); grid on;
    hold on;
    plot(t(peak_idx),ecg_filt(peak_idx),'ro');
    hold off;
    xlabel('Time (Seconds)'); ylabel('ECG (V)');
    if any(isnan(ecg))
        title('Heart Rate: -- BPM (전극 탈리: 전극 확인)');
    elseif isnan(heart_rate)
        title('Heart Rate: -- BPM (R-peak 부족 또는 신호 없음)');
    else
        title(sprintf('Heart Rate: %.2f BPM', heart_rate));
    end
    drawnow;

end

% Disconnect
clear s

% 측정 기록 저장 (figure 창을 닫아 끝낼 때만 저장됨. Ctrl+C로 멈추면 저장 안 됨)
rec_dir = fullfile(fileparts(which('ecg_analyze')), 'recordings');
if ~exist(rec_dir, 'dir'), mkdir(rec_dir); end
rec_file = fullfile(rec_dir, ['rec_' char(datetime('now','Format','yyyyMMdd_HHmmss')) '.mat']);
save(rec_file, 'ecg_all', 'Fs', 'P');
fprintf('저장: %s (%.1f s)\n', rec_file, length(ecg_all)/Fs);



%[appendix]{"version":"1.0"}
%---
%[metadata:view]
%   data: {"layout":"onright"}
%---
