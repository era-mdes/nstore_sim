% --- build_mex_extensions ---
% Compiles all C MEX extensions in this directory for use with Octave.
% Run this script once from the mex_extensions directory before using
% the Use_MEX or Use_MEX_full options in NStore_sim.
%
% After building, add this directory to the Octave path, or copy the
% resulting .mex files to the Scripts/ directory alongside NStore_sim.m.
%
% Usage:
%   cd mex_extensions
%   build_mex_extensions
%
% Extensions built:
%   calc_powers_c.c   -> calc_powers_c.mex   (Use_MEX=1 in NSSm_opts)
%   NStore_sim_c.c    -> NStore_sim_c.mex    (Use_MEX_full=1 in NSSm_opts)
% -------------------------------------------------------------------------

sources = {'calc_powers_c.c', 'NStore_sim_c.c'};

for i = 1:numel(sources)
    src = sources{i};
    if ~exist(src, 'file')
        fprintf(' WARNING: %s not found, skipping.\n', src);
        continue;
    end
    fprintf(' Building %s ...\n', src);
    mex(src, '-lm');
    fprintf(' Built:   %s\n\n', strrep(src, '.c', '.mex'));
end

fprintf(' All builds complete.\n');
fprintf(' Add this directory to the Octave path:\n');
fprintf('   addpath(''%s'')\n', pwd);
