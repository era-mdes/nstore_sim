% --- main_24---
% This is one possible "main program" for [NStore_sim]. 
% Users will be able to take this code and modify it to utilise their own 
% vectors of supply and demand and their own storage parameters.
% 
% <main_24> calls up an optimisation action to try to find a near-optimal
% combination of storage to meet the requirements of UK system at minimal
% cost where 4 different store types are available:
% (1)   Lithium-Ion Battery Storage
% (2)   Wind Integrated Storage
% (3)   Adiabatic CAES
% (4)   Hydrogen
% -------------------------------------------------------------------------

prep_path;         % Set up the path so that we can access '..'

% --- First, we load up two vectors ... <Supply> and <Demand>. ---
% These are column-vectors of the same length representing time-series data
[Supply_U, Demand] = get_SD_data( 1 );  % Load demand and (unscaled) supply
fprintf(' \n\n <main_24>: Illustrates NStore_sim on a 3-store system\n');
fprintf('  Store #1 = Lithium-Ion Battery    \n');
fprintf('  Store #2 = Wind Integrated Storage \n');
fprintf('  Store #3 = Adiabatic CAES          \n');
fprintf('  Store #4 = Hydrogen                \n');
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
SD_rate_BTs  = 1 - exp(log(1 - 0.300)/8766);  % Suitable Self-Dschrg 
SD_rate_WIS  = 1 - exp(log(1 - 0.200)/8766);  % Suitable Self-Dschrg 
SD_rate_Air  = 1 - exp(log(1 - 0.002)/8766);  % Suitable Self-Dschrg 
SD_rate_H2   = 1 - exp(log(1 - 0.010)/8766);  % Suitable Self-Dschrg 
Storz_Indep = [ 30  20    50  0.92    SD_rate_BTs  0.10  0.80  ;
                30  20  1050  0.85    SD_rate_WIS  0.15  0.85  ;
                15  10  2800  0.68    SD_rate_Air  0.15  0.85  ;
                37  65 80000  0.407   SD_rate_H2   0.25  0.75  ];
            
% Set proportions of fill for each one of the stores at simulation start
Init_Fill = [ 0.6; 0.7; 0.7; 0.8 ];         % The initial fill levels.

% --- Add 3 more columns to store information and select down-sampling
iopt = 1;                                 % Choose to show storage times.
Storz = xpand_storz( Storz_Indep, Init_Fill, iopt);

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
% === Now we exercise the simulation to find minimum level of over-supply.
% It is interesting to see how turning on/off cross-charging can influence
% Also interesting to see how foresight helps. 

fprintf('\n\n <main_24> addresses optimisation of a 4 store system:\n');
fprintf('(1) Lithium-Ion Batteries       \n');
fprintf('(2) Wind-Integrated Storage     \n');
fprintf('(3) Compressed Air Energy Storage    \n');
fprintf('(4) Electricity->Hydrogen->Electricity \n\n');

% --- Now set up the array of basic storage costs ... StoCosts0.
%     Each row corresponds to a diferent store and contains ... 
%     * Input Power CapEx         (£/kW(e))
%     * Output Power CapEx        (£/kW(e))
%     * Storage Energy CapEx      (£/kWh(e) (output equivalent))
%     * Input Power OpEx          (%/year) ... based on Input Power CapEx
%     * Output Power OpEx         (%/year) ... based on Output Power CapEx
%     * Storage Power OpEx        (%/year) ... based on Storage Enrgy CapEx
%     * Nominal lifetime (Input power)      (years)
%     * Nominal lifetime (Output power)     (years)
%     * Nominal lifetime (Storage unit)     (years)
%     * NPV of energy deficit     (£/MWh) (multiplies drop in store fill)
% --- Note that we do not vary costs depending on usage. ---
StoCosts0=[ 15.0  15.0  100.0  2.0 2.0 6.0  25 25  12  60;   % Batteries
            80.0  80.0  9.000  4.0 4.0 1.5  30 30  45  60;   % WindTP
           220.0 280.0  3.626  4.0 4.0 1.0  35 35 100  60;   % ACAES
           333.0 315.0  0.728  1.5 1.5 1.5  20 20 100  60];  % H2 in cavrns
           
% --- Prepare the costs information as a struct called <CostElems>. ---
RE_cost0 = 35.0;                  % Cost per MWh of RE at start of period
RE_cost1 = 35.0;                  % Cost per MWh of RE at end of period
idxp5    = (1:nhrs).'-0.5;        % An index vector for devaluation.
RE_costs = RE_cost0 + (RE_cost1-RE_cost0)*(idxp5/nhrs); % Actual RE costs
DR_pc_pa = 5.0;                   % Discount rate (% / yr)
CostElems = prep_costs( StoCosts0, Supply, RE_costs, DR_pc_pa );

save -mat base_data.mat Supply_CA Demand_CA Storz NSSm_opts CostElems;

% --- Exercise the standalone function to calculate sys cost.
ParmVec0 = prep_4_evals( );       % Prepare the initial data file & vector
SysCost  = ...
 SysCost_Eval(Supply_CA, Demand_CA, Storz, CostElems, ParmVec0,NSSm_opts);
fprintf(' The starting point for SysCost was %8.2f(£bn)\n', SysCost/1E9);

% --- Now call optimisation. ---
fprintf(' <main_24>: about to call the optimisation \n');
fprintf(' Note that progress can be monitored in a separate process\n\n');

fms_options = optimset('MaxFunEvals',1000);  % Max. number of evaluations
Opt_ParamVec = ... 
fminsearch(@(x) SysCost_Eval(Supply_CA,Demand_CA,Storz,CostElems,x,NSSm_opts), ...
           ParmVec0,fms_options);


    
