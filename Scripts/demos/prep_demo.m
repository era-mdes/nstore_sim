% --- prep_demo ---
% A single common "preparation" script sets up data for any one of the 
% demonstration programs in this folder.
% -------------------------------------------------------------------------


% --- First, we load up two vectors ... <Supply> and <Demand>. ---
% These are column-vectors of the same length representing time-series data
[Supply, Demand] = get_SD_data( 1 );
nhrs = size(Supply,1);
fprintf(' The time-series data for supply & demand has length %9d\n',nhrs);

% --- Next, describe some stores by setting out the array of parameters.
% This starts with a set of 6 independent parameters for each store
% 1. Rated Input Power:        (GW)
% 2. Rated Output Power:       (GW)
% 3. Store capacity:           (GWh)
% 4. Round-trip efficiency:    (   )   NB. Not "percentage"!
% 5. Self-discharge rate       (hr^(-1)).
% 6. Fraction of fill below which we elevate "attractiveness" above 1:  ( )
% 7. Fraction of fill above which we reduce "attractiveness" below 1:   ( )
SD_rate_WIS  = 1 - exp(log(1 - 0.200)/8766);  % Suitable Self-Dschrg 
SD_rate_Air  = 1 - exp(log(1 - 0.002)/8766);  % Suitable Self-Dschrg 
SD_rate_H2   = 1 - exp(log(1 - 0.010)/8766);  % Derive suitable Self-Dschrg 
Storz_Indep = [ 30  20  1050  0.85  SD_rate_WIS 0.15  0.85  ;
                15  10  2800  0.65  SD_rate_Air 0.15  0.85  ;
                37  65 80000  0.41  SD_rate_H2  0.25  0.75  ];
            
% Set proportions of fill for each one of the stores at simulation start
Init_Fill = [ 0.7; 0.7; 0.8 ];            % The initial fill levels.

% --- Add 3 more columns to store information and select down-sampling
iopt = 1;                                 % Choose to show storage times.
Storz = xpand_storz( Storz_Indep, Init_Fill, iopt);

% --- Next, set up the simulation options. ---
NSSm_opts = struct('XC_OK' ,   0,     ...   % Cross-charging is permitted.
                   'FST_DS',   0,     ...   % How many foresight steps fwd. 
                   'Rept_Int', 20000, ...   % Progress reporting interval. 
                   'sf_max',   2.5,   ...   % Maximum over-genn. factor.
                   'sf_est',   1.2,   ...   % Estimate of over-gen reqmnt
                   'sf_scl',   1.05,  ...   % Scaling for start
                   'Accp_UMD', 100,   ...   % Max OK unmet demand (GWh)
                   'Accp_SLK', 3,     ...   % Min OK overall slack (GW)
                   'Accp_CRT', 0,     ...   % Critrn. for "success" (0/1)
                   'Num_IHIt', 12);         % Num. of interval halving it.s
               
% --- Now prepare the downsampled demand trajectories. ---
tic;                % Start a clock running
Supply_CA  = make_DS_arrays(Supply,Storz(:,10),1); % Create Supply Cell_Arr
timtakn = toc;      % Record elapsed time
fprintf(' Downsampled Supply arrays now created : \n'); pause(0.5);
fprintf(' Time taken to create these = %7.3f(s)\n\n', timtakn);
tic;                % Start a clock running
Demand_CA  = make_DS_arrays(Demand,Storz(:,10),1); % Create Demand Cell_Arr
timtakn = toc;      % Record elapsed time
fprintf(' Downsampled Demand arrays now created : \n'); pause(0.5);
fprintf(' Time taken to create these = %7.3f(s)\n\n', timtakn);

save -mat base_data.mat Supply_CA Demand_CA Storz NSSm_opts;



