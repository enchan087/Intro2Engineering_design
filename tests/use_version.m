function use_version(tag)
% git 태그 tag의 ecg_analyze.m / ecg_params.m을 MATLAB path에 올린다.
% use_version('') 이면 현재 작업 중인 파일(프로젝트 폴더)로 되돌린다.
root = fileparts(fileparts(mfilename('fullpath')));
base = fullfile(tempdir, 'ecg_versions');

% 이전에 올린 버전 폴더와 프로젝트 폴더를 path에서 내림
p = strsplit(path, pathsep);
for k = 1:numel(p)
    if startsWith(p{k}, base) || strcmp(p{k}, root), rmpath(p{k}); end
end

if isempty(tag)
    addpath(root);
else
    d = fullfile(base, tag);
    if ~exist(d, 'dir'), mkdir(d); end
    for f = {'ecg_analyze.m', 'ecg_params.m'}
        st = system(sprintf('git -C "%s" show %s:%s > "%s"', root, tag, f{1}, fullfile(d, f{1})));
        if st ~= 0, error('%s에 %s 없음', tag, f{1}); end
    end
    addpath(d);
end
clear('ecg_analyze', 'ecg_params');   % 이전 버전 함수 캐시 비우기
end
