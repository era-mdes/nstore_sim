% --- plot_case_01 ---
% Standalone script: loads existing optimisation results from
% base_data.mat and NStoSim_reco.mat, re-runs NStore_sim once at the
% best parameter set, and saves all trajectory plots as SVG files.
% Run from the Scripts/case_01/ directory.
% -----------------------------------------------------------------------

prep_path;

load base_data.mat
load NStoSim_reco.mat

indx      = (1:evno).';
CostVec   = CostRecs(indx);
SuppFctr  = Supp_Facx(indx);
[~,ibstc] = min(CostVec);
Supp_FacX = SuppFctr(ibstc);
ParamVec_X = (ParmVecx(ibstc,:)).';
fprintf(' Best evaluation: #%d,  NPV cost = %.2f (GBP bn)\n', ...
        ibstc, CostVec(ibstc)/1E9);
fprintf(' Over-generation factor: %.5f\n', Supp_FacX);

% --- Re-run simulation at best parameter set to get full trajectories. ---
fprintf(' Running NStore_sim to generate trajectories...\n');
StorzT     = params_2_storz(Storz, ParamVec_X);
Supply_CA1 = scale_CA(Supply_CA, Supp_FacX);
[InE, OutE, Del_Fill, Xmat, Pmat, Lmat, Dmat, Uvec, Cvec, Svec] = ...
        energy_thru(Supply_CA1, Demand_CA, StorzT, NSSm_opts);

NSto  = size(StorzT, 1);
nhrs  = size(Xmat, 1);
indxT = (1:nhrs).';

% --- Helper: save current figure as SVG then close it. ---
function save_svg(fname)
   print(gcf, fname, '-dsvg');
   fprintf(' Saved: %s\n', fname);
   close(gcf);
end

% --- Plot 1: optimisation cost history. ---
figure('visible','off');
subplot(2,1,1);
plot(indx, CostVec/1E9); grid on;
title('System cost vs. evaluation number');
xlabel('Evaluation number ->'); ylabel('NPV cost (GBP bn) ->');
subplot(2,1,2);
plot(indx, TimsTakn(1:evno)); grid on;
title('Computation time per evaluation');
xlabel('Evaluation number ->'); ylabel('Time (s) ->');
save_svg('plot_optimisation_cost.svg');

% --- Plots 2+: per-store fill level and power. ---
for iSto = 1:NSto
   figure('visible','off');
   subplot(2,1,1);
   plot(indxT, Xmat(:,iSto)); grid on;
   xlabel('Time (hrs) ->'); ylabel('Fill level (GWh) ->');
   title(sprintf('Fill level of store #%d vs. time', iSto));
   subplot(2,1,2);
   plot(indxT, Pmat(:,iSto)); grid on;
   xlabel('Time (hrs) ->'); ylabel('Power (GW) ->');
   title(sprintf('Power into store #%d vs. time', iSto));
   save_svg(sprintf('plot_store_%d_fill_power.svg', iSto));
end

% --- Plot: storage input losses. ---
Lvec = Lmat * ones(NSto,1);
figure('visible','off');
subplot(2,1,1);
plot(indxT, cumsum(Lvec)); grid on;
xlabel('Time (hrs) ->'); ylabel('Cumulative input losses (GWh) ->');
title('Cumulative losses at storage input vs. time');
subplot(2,1,2);
plot(indxT, Lvec); grid on;
xlabel('Time (hrs) ->'); ylabel('Hourly loss rate (GW) ->');
title('Hourly losses at storage input vs. time');
save_svg('plot_storage_input_losses.svg');

% --- Plot: self-discharge losses. ---
Dvec = Dmat * ones(NSto,1);
figure('visible','off');
subplot(2,1,1);
plot(indxT, cumsum(Dvec)); grid on;
xlabel('Time (hrs) ->'); ylabel('Cumulative losses (GWh) ->');
title('Cumulative self-discharge losses vs. time');
subplot(2,1,2);
plot(indxT, Dvec); grid on;
xlabel('Time (hrs) ->'); ylabel('Hourly loss rate (GW) ->');
title('Hourly self-discharge losses vs. time');
save_svg('plot_self_discharge_losses.svg');

% --- Plot: unmet demand. ---
figure('visible','off');
subplot(2,1,1);
plot(indxT, cumsum(Uvec)); grid on;
xlabel('Time (hrs) ->'); ylabel('Cumulative unmet demand (GWh) ->');
title('Cumulative unmet demand vs. time');
subplot(2,1,2);
plot(indxT, Uvec); grid on;
xlabel('Time (hrs) ->'); ylabel('Hourly unmet demand (GW) ->');
title('Hourly unmet demand vs. time');
save_svg('plot_unmet_demand.svg');

% --- Plot: curtailed energy. ---
figure('visible','off');
subplot(2,1,1);
plot(indxT, cumsum(Cvec)); grid on;
xlabel('Time (hrs) ->'); ylabel('Curtailed energy (GWh) ->');
title('Cumulative curtailed energy vs. time');
subplot(2,1,2);
plot(indxT, Cvec); grid on;
xlabel('Time (hrs) ->'); ylabel('Curtailed power (GW) ->');
title('Curtailed power vs. time');
save_svg('plot_curtailed_energy.svg');

% --- Plot: system slack. ---
figure('visible','off');
plot(indxT, Svec); grid on;
xlabel('Time (hrs) ->'); ylabel('Slack (GW) ->');
title('System slack vs. time');
save_svg('plot_slack.svg');

fprintf('\nAll trajectory plots saved as SVG in current directory.\n');
