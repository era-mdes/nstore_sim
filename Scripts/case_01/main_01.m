% --- main_01 ---
% This is one possible "main program" for [NStore_sim]. 
% Users will be able to take this code and modify it to utilise their own 
% vectors of supply and demand and their own storage parameters.
% 
% <main_01> calls up an optimisation action to try to find a near-optimal
% combination of storage parameters to meet the requirements of UK system 
% at minimal cost. The system considered here uses only one type of 
% storage ... Hydrogen. 
% 
% Moreover, we fix the output power of the hydrogen store so that the
% space being investigated is only 2D. 
% -------------------------------------------------------------------------

prep_path;         % Set up the path so that we can access '..'

% --- First, we load up two vectors ... <Supply> and <Demand>. ---
% These are column-vectors of the same length representing time-series data
[Supply_U, Demand] = get_SD_data( 1 );  % Load demand and (unscaled) supply
fprintf(' \n\n <main_01>: Illustrates [NStore_sim] with 1 store \n\n');
fprintf('  Store #1 : Hydrogen \n\n');
[Supply, nhrs, nyrs] = prob_intro( Supply_U, Demand );


% --- Next, describe the stores by setting out the array of parameters.
% This starts with a set of 6 independent parameters for each store
% 1. Rated Input Power:        (GW)
% 2. Rated Output Power:       (GW)
% 3. Store capacity:           (GWh)
% 4. Round-trip efficiency:    (   )   NB. Not "percentage"!
% 5. Self-discharge rate       (hr^(-1)).
% 6. Fraction of fill below which we elevate "attractiveness" above 1:  ( )
% 7. Fraction of fill above which we reduce "attractiveness" below 1:   ( )
SD_rate_H2  = 1 - exp(log(1 - 0.010)/8766);  % Derive suitable Self-Dschrg 
Storz_Indep = [ 55  85 80000  0.407  SD_rate_H2  0.25  0.75  ];
            
% Set proportions of fill for each one of the stores at simulation start
Init_Fill = [ 0.7 ];            % The initial fill levels.

% --- Add 3 more columns to store information and select down-sampling
Storz = xpand_storz( Storz_Indep, Init_Fill, 0);

% --- Next, set up the simulation options. ---
NSSm_opts = struct('XC_OK' ,   0,     ...   % Cross-charging permitted?
                   'FST_DS',   0,     ...   % How many foresight steps fwd. 
                   'Rept_Int', 40000, ...   % Reporting intrvl (NStore_Sim) 
                   'sf_max',   2.5,   ...   % Maximum over-genn. factor.
                   'sf_est',   1.2,   ...   % Estimate of over-gen reqmnt
                   'sf_scl',   1.05,  ...   % Scaling for start
                   'Accp_UMD', 100,   ...   % Max OK unmet demand (GWh)
                   'Accp_SLK', 3,     ...   % Min OK overall slack (GW)
                   'Accp_CRT', 1,     ...   % Critrn. for "success" (0/1)
                   'Num_IHIt', 12);         % Num. of interval halving it.s
               
% --- Now prepare the downsampled demand trajectories. ---
Supply_CA  = make_DS_arrays(Supply,Storz(:,10),1); % Create Supply Cell_Arr
fprintf(' Downsampled Supply arrays now created : \n'); pause(0.5);
% disp(' Now PAUSED after supply side cell-array created : '); pause
Demand_CA  = make_DS_arrays(Demand,Storz(:,10),1); % Create Demand Cell_Arr
fprintf(' Downsampled Demand arrays now created : \n'); pause(0.5);
% disp(' Now PAUSED after demand side cell-array created : '); pause

% === Everything above is just setting up the problem. 


% --- Now set up the array of basic storage costs ... StoCosts0.
%     Each row corresponds to a diferent store and contains ... 
%     * Input Power CapEx         (�/kW(e))
%     * Output Power CapEx        (�/kW(e))
%     * Storage Energy CapEx      (�/kWh(e) (output equivalent))
%     * Input Power OpEx          (%/year) ... based on Input Power CapEx
%     * Output Power OpEx         (%/year) ... based on Output Power CapEx
%     * Storage Power OpEx        (%/year) ... based on Storage Enrgy CapEx
%     * Nominal lifetime (Input power)      (years)
%     * Nominal lifetime (Output power)     (years)
%     * Nominal lifetime (Storage unit)     (years)
%     * NPV of energy deficit     (�/MWh) (multiplies drop in store fill)
% --- Note that we do not vary costs depending on usage. ---
StoCosts0=[333.0 315.0 0.728  1.5 1.5 1.5  20 20 100  60];  % H2 in caverns
           
% --- Prepare the costs information as a struct called <CostElems>. ---
RE_cost0 = 90.0;                  % Cost per MWh of RE at start of period
RE_cost1 = 90.0;                  % Cost per MWh of RE at end of period
idxp5    = (1:nhrs).'-0.5;        % An index vector for devaluation.
RE_costs = RE_cost0 + (RE_cost1-RE_cost0)*(idxp5/nhrs); % Actual RE costs
DR_pc_pa = 5.0;                   % Discount rate (% / yr)
CostElems = prep_costs( StoCosts0, Supply, RE_costs, DR_pc_pa );

save -mat base_data.mat Supply_CA Demand_CA Storz NSSm_opts CostElems;

% --- Exercse the standalone function to re-calculate sys cost.
ParmVec0 = prep_4_evals( );       % Prepare the initial data file & vector
SysCost = ...
 SysCost_Eval(Supply_CA, Demand_CA, Storz, CostElems, ParmVec0, NSSm_opts);
fprintf(' The starting point for SysCost was %8.2f(�bn)\n', SysCost/1E9);

% --- Now call optimisation. ---
fprintf(' <main_01>: about to call the optimisation \n');
fprintf(' Note that progress can be monitored in a separate process\n\n');

fms_options = optimset('MaxFunEvals',1000);  % Max. number of evaluations
Opt_ParamVec = ... 
fminsearch(@(x) SysCost_Eval(Supply_CA,Demand_CA,Storz,CostElems,x,NSSm_opts), ...
           ParmVec0,fms_options);

% --- At the end of it all, display the answer and save trajectory plots. ---
fprintf('Optimisation complete\n');

% --- Load optimisation records and find best result. ---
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
StorzT     = params_2_storz(Storz, ParamVec_X);
Supply_CA1 = scale_CA(Supply_CA, Supp_FacX);
[InE, OutE, Del_Fill, Xmat, Pmat, Lmat, Dmat, Uvec, Cvec, Svec] = ...
        energy_thru(Supply_CA1, Demand_CA, StorzT, NSSm_opts);

NSto = size(StorzT, 1);
nhrs = size(Xmat, 1);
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

    
