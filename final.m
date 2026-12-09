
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

% Processing parameter (filter size 실험 시 여기만 바꿈)
P.Fs = Fs;
P.baselineWin = 51;  % baseline 추정용 movmean 창 크기 (samples, 51 = 0.2 s)
P.smoothWin = 7;     % 잡음 제거용 movmean 창 크기 (samples)

fig = figure(1); clf;
while isgraphics(fig)  % figure 종료 시 측정 종료

    % ECG measurement   
    data = readline(s);
    new_ecg = str2double(split(data,',')); 
    ecg = [ecg; new_ecg];        
    if length(ecg) > Fs * measureTime            
        ecg = ecg(end-Fs*measureTime+1:end);
    end
    
    t = (0 : length(ecg) - 1) / Fs;


    % baseline correction + filtering
    [ecg_filt, baseline] = ecg_analyze(ecg, P);

    subplot(2,1,1); plot(t,ecg); grid on;
    hold on;
    plot(t,baseline,'r','LineWidth',2);
    hold off;
    xlabel('Time (Seconds)'); ylabel('ECG (V)');
    legend('Recorded ECG','Baseline');

    subplot(2,1,2); plot(t,ecg_filt,'k'); grid on;
    xlabel('Time (Seconds)'); ylabel('ECG (V)');
    title('Filtered ECG');
    drawnow;

end

% Disconnect 
clear s



%[appendix]{"version":"1.0"}
%---
%[metadata:view]
%   data: {"layout":"onright"}
%---
