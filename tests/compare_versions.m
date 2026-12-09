function compare_versions(tags)
% 여러 버전(git 태그)의 ecg_analyze.m / ecg_params.m을 꺼내
% 현재 시나리오 전체로 돌려서 '±5 BPM 이내 비율(%)'을 표(markdown)로 출력한다.
% 사용 예: cd tests; compare_versions({'v2','v3','v4'})
restore = onCleanup(@() use_version(''));  % 오류/Ctrl+C로 멈춰도 현재 코드로 복귀
for k = 1:numel(tags)
    use_version(tags{k});
    R = run_scenarios('', [], true);

    if k == 1
        fprintf('\n| 버전 |');  fprintf(' %s |', R.name);  fprintf('\n|---|');
        fprintf('%s', repmat('---|', 1, numel(R)));  fprintf('\n');
    end
    fprintf('| %s |', tags{k});  fprintf(' %.1f |', R.ok);  fprintf('\n');
end
end
