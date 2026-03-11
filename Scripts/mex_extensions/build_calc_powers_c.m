% --- build_calc_powers_c ---
% Compiles calc_powers_c.c into a MEX extension for use with Octave.
% Run this script once from the mex_extensions directory before using
% the Use_MEX option in NStore_sim.
%
% After building, add this directory to the Octave path, or copy the
% resulting .mex file to the Scripts/ directory alongside NStore_sim.m.
%
% Usage:
%   cd mex_extensions
%   build_calc_powers_c
% -------------------------------------------------------------------------

src = 'calc_powers_c.c';

if ~exist(src, 'file')
    error('Source file %s not found. Run from the mex_extensions directory.', src);
end

fprintf(' Building %s ...\n', src);

% Use mkoctfile (Octave) to compile the MEX file.
% The resulting file will be calc_powers_c.mex (or .oct depending on Octave version).
mex(src, '-lm');

fprintf(' Build complete.\n');
fprintf(' Add this directory to the Octave path before using Use_MEX=1:\n');
fprintf('   addpath(''%s'')\n', pwd);
