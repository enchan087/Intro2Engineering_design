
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


    % your code here
    % ....

end

% Disconnect 
clear s



%[appendix]{"version":"1.0"}
%---
%[metadata:view]
%   data: {"layout":"onright"}
%---
