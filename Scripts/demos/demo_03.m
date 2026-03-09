% --- main3 ---
% This is one possible "main program" for [NStore_sim]. 
% Users will be able to take this code and modify it to utilise their own 
% vectors of supply and demand and their own storage parameters.
% 
% <main3> calls up an optimisation action to try to find a near-optimal
% combination of storage to meet the requirements of UK system at minimal
% cost. The initial parts of this program are identical to <main2>.
% -------------------------------------------------------------------------

% --- First, we load up two vectors ... <Supply> and <Demand>. ---
% These are column-vectors of the same length representing time-series data
[Supply, Demand] = get_SD_data( 1 );
nhrs = size(Supply,1);
fprintf(' \n\n Program MAIN2: Illustrates the use of NStore_sim \n\n');
fprintf(' The time-series data for supply & demand has length %9d\n',nhrs);

% --- Next, describe some stores by setting out the array of parameters.
% This starts with a set of 6 independent parameters for each store
% 1. Rated Input Power:        (GW)
% 2. Rated Output Power:       (GW)
% 3. Store capacity:           (GWh)
% 4. Round-trip efficiency:    (   )   NB. Not "percentage"!
% 5. Fraction of fill below which we elevate "marginal value" above 1:  ( )
% 6. Fraction of fill above which we reduce "marginal value" below 1:   ( )
Storz_Indep = [ 30  20  1050  0.80  0.15  0.85  ;
                15  10  2800  0.65  0.15  0.85  ;
                37  65 80000  0.41  0.25  0.75  ];
            
% Set proportions of fill for each one of the stores at simulation start
Init_Fill = [ 0.7; 0.7; 0.8 ];            % The initial fill levels.

% --- Add 3 more columns to store information and select down-sampling
iopt = 1;                                 % Choose to show storage times.
Storz = xpand_storz( Storz_Indep, Init_Fill, iopt);

% --- Next, set up the simulation options. ---
NSSm_opts = struct('XC_OK' ,   0,     ...   % Cross-charging permitted?
                   'FST_DS',   0,     ...   % How many foresight steps fwd. 
                   'Rept_Int', 80000, ...   % Reporting intrvl (NStore_Sim) 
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

save -mat base_data.mat Supply_CA Demand_CA Storz NSSm_opts;

% === Everything above is just setting up the problem. 
% === Now we exercise the simulation to find minimum level of over-supply.
% It is interesting to see how turning on/off cross-charging can influence
% Also interesting to see how foresight helps. 

fprintf('\n\n main3 addresses the optimisation of a 3 store system:\n');
fprintf('(1)        WindTP                      \n');
fprintf('(2)   Compressed Air Energy Storage    \n');
fprintf('(3) Electricity->Hydrogen->Electricity \n');
fprintf('\n\n\n');


% --- Now set up the array of basic storage costs ... StoCosts0.
%     Each row corresponds to a different store and contains ... 
%     * Input Power CapEx         (£/kW(e))
%     * Output Power CapEx        (£/kW(e))
%     * Storage Energy CapEx      (£/kWh(e) (output equivalent))
%     * Input Power OpEx          (%/year) ... based on Input Power CapEx
%     * Output Power OpEx         (%/year) ... based on Output Power CapEx
%     * Storage Power OpEx        (%/year) ... based on Storage Enrgy CapEx
% --- Note that we do not vary costs depending on usage. ---
StoCosts0 = [   25.0  25.0  20.0   2.0   2.0   2.0 ;   % WindTP
               220.0 270.0   7.0   2.5   2.5   1.5 ;   % ACAES
               330.0 280.0   0.6   2.0   2.0   1.5 ];  % H2 in caverns
           
% --- Prepare the costs information as a struct called <CostElems>. ---
RE_cost0 = 45.0;                  % Cost per MWh of RE at start of period
RE_cost1 = 35.0;                  % Cost per MWh of RE at end of period
idxp5    = (1:nhrs).'-0.5;        % An index vector for devaluation.
RE_costs = RE_cost0 + (RE_cost1-RE_cost0)*(idxp5/nhrs); % Actual RE costs
DR_pc_pa = 4.0;                   % Discount rate (% / yr)
CostElems = prep_costs( StoCosts0, Supply, RE_costs, DR_pc_pa );
                 
% --- Now calculate the system cost in total (and display costs). ---       
[SysCost,Cost_p_MWh,StoCostMat] = calc_cost(Storz, CostElems, Supp_Fac1,1);
SysCost_stored = SysCost;         % Keep a record of the system cost.

% --- Finally, use the standalone function to re-calculate sys cost.
iok      = prep_SysCost_Eval( Storz );  % Prepare the initial data file
ParamVec = [ Storz(1,1); Storz(1,2); Storz(1,3);
             Storz(2,1); Storz(2,2); Storz(2,3);
             Storz(3,1); Storz(3,2); Storz(3,3)];
SysCost = ...
 SysCost_Eval(Supply_CA, Demand_CA, Storz, CostElems, ParamVec, NSSm_opts);
fprintf(' The starting point for SysCost was %8.2f(£bn)\n', SysCost/1E9);

% --- Now call optimisation. ---
fms_options = optimset('MaxFunEvals',1000);  % Max. number of evaluations
Opt_ParamVec = ... 
fminsearch(@(x) SysCost_Eval(Supply_CA,Demand_CA,Storz,CostElems,x,NSSm_opts) ...
           ParamVec,fms_options);


    
