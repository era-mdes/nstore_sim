% --- benchmark_NStore_sim ---
% Benchmarks NStore_sim with and without Use_MEX_full=1, using the
% case_01 base_data as the test dataset.
%
% Run from the mex_extensions directory:
%   cd Scripts/mex_extensions
%   benchmark_NStore_sim
%
% Requires NStore_sim_c.mex to be present (run build_mex_extensions first).
% -------------------------------------------------------------------------

% --- Set up paths ---
mex_dir  = fileparts(mfilename('fullpath'));   % .../Scripts/mex_extensions
scripts_dir = fullfile(mex_dir, '..');         % .../Scripts
addpath(mex_dir);
addpath(scripts_dir);

% --- Load case_01 test data ---
data_file = fullfile(mex_dir, '..', 'case_01', 'base_data.mat');
if ~exist(data_file, 'file')
    error('Cannot find %s\nRun main_01.m first to generate base_data.mat.', data_file);
end
load(data_file);   % loads Supply_CA, Demand_CA, Storz, NSSm_opts, CostElems
nhrs = size(Supply_CA{1}, 1);
fprintf('\n Benchmark: NStore_sim on case_01 data (%d hours, %d store(s))\n\n', ...
        nhrs, size(Storz, 1));

% ---- Run 1: Pure M -------------------------------------------------------
opts_m = NSSm_opts;
opts_m.Use_MEX_full = 0;

fprintf(' [1/2] Pure M ...\n');
t0 = tic;
[Xm, Pm, Lm, Dm, Um, Cm, Sm] = NStore_sim(Supply_CA, Demand_CA, Storz, opts_m);
t_m = toc(t0);
fprintf(' Pure M       : %8.3f s\n\n', t_m);

% ---- Run 2: Full C MEX ---------------------------------------------------
opts_c = NSSm_opts;
opts_c.Use_MEX_full = 1;

fprintf(' [2/2] Use_MEX_full=1 (C) ...\n');
t0 = tic;
[Xc, Pc, Lc, Dc, Uc, Cc, Sc] = NStore_sim(Supply_CA, Demand_CA, Storz, opts_c);
t_cf = toc(t0);
fprintf(' Full C loop  : %8.3f s   (%.1fx speedup)\n\n', t_cf, t_m / t_cf);

% ---- Differences ---------------------------------------------------------
outputs = {'Xmat', 'Pmat', 'Lmat', 'Dmat', 'Uvec', 'Cvec', 'Svec'};
M_data  = {Xm, Pm, Lm, Dm, Um, Cm, Sm};
C_data  = {Xc, Pc, Lc, Dc, Uc, Cc, Sc};

fprintf(' %-8s   %16s   %16s\n', 'Output', 'Max abs diff', 'Max rel diff');
fprintf(' %s\n', repmat('-', 1, 46));
all_ok = true;
for k = 1:numel(outputs)
    diff  = abs(M_data{k}(:) - C_data{k}(:));
    mx_a  = max(diff);
    denom = max(abs(M_data{k}(:)));
    mx_r  = (denom > 0) * mx_a / max(denom, 1e-300);
    marker = '';
    if mx_a > 0
        marker  = '  <-- MISMATCH';
        all_ok  = false;
    end
    fprintf(' %-8s   %16.6g   %16.6g%s\n', outputs{k}, mx_a, mx_r, marker);
end

fprintf('\n');
if all_ok
    fprintf(' All outputs match exactly.\n');
else
    fprintf(' WARNING: outputs differ between M and C.\n');
end
fprintf('\n');
