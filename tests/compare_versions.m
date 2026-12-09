function compare_versions(tags)
% 여러 버전(git 태그)의 ecg_analyze.m / ecg_params.m을 꺼내
% 현재 시나리오 전체로 돌려서 '±5 BPM 이내 비율(%)'을 표(markdown)로 출력한다.
% 사용 예: cd tests; compare_versions({'v2','v3','v4'})
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
w = warning('off', 'MATLAB:rmpath:DirNotFound');
rmpath(root);
warning(w);

for k = 1:numel(tags)
    d = fullfile(tempdir, 'ecg_versions', tags{k});
    if ~exist(d, 'dir'), mkdir(d); end
    for f = {'ecg_analyze.m', 'ecg_params.m'}
        st = system(sprintf('git -C "%s" show %s:%s > "%s"', root, tags{k}, f{1}, ...
            fullfile(d, f{1})));
        if st ~= 0, error('%s에 %s 없음', tags{k}, f{1}); end
    end
    addpath(d);
    clear('ecg_analyze', 'ecg_params');   % 이전 버전 함수 캐시 비우기
    R = run_scenarios('', [], true);
    rmpath(d);

    if k == 1
        fprintf('\n| 버전 |');  fprintf(' %s |', R.name);  fprintf('\n|---|');
        fprintf('%s', repmat('---|', 1, numel(R)));  fprintf('\n');
    end
    fprintf('| %s |', tags{k});  fprintf(' %.1f |', R.ok);  fprintf('\n');
end
clear('ecg_analyze', 'ecg_params');
addpath(root);
end
