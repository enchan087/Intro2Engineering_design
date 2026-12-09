function sweep_params()
% filter size / threshold를 하나씩 바꿔 가며 시나리오별 '±5 BPM 이내 비율(%)'을 표로 출력.
% 나머지 파라미터는 ecg_params() 기본값 유지.
% 사용 예: cd tests; sweep_params
P0 = ecg_params();
runs = {'baselineWin',    [25 51 101 151];
        'smoothWin',      [1 3 7 11 15];
        'thresholdRatio', [0.3 0.5 0.7 0.9];
        'refractory',     [0 0.2 0.3 0.4];
        'minAmp',         [0 0.02 0.05 0.1 0.15]};
R = run_scenarios('', P0, true);
fprintf('\n%-20s', '설정');
fprintf(' %8s', R.name);
fprintf('\n');
for r = 1:size(runs,1)
    for v = runs{r,2}
        P = P0;
        P.(runs{r,1}) = v;
        R = run_scenarios('', P, true);
        fprintf('%-20s', sprintf('%s=%g', runs{r,1}, v));
        fprintf(' %8.1f', R.ok);
        fprintf('\n');
    end
end
end
