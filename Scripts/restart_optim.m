% --- restart_optim ---
% This script re-starts an optimisation.
% NOTE:  we must not have two separate processes working in the same folder
% as they will collide at some stage on attempting to write to the same
% files. If an optimisation process has stopped naturally (or been stopped)
% then this code will re-start it using the best previous parameter vector.
% -------------------------------------------------------------------------

% --- Recover data from the optimisation. ---
load base_data               % Recover the record of basic problem data
load NStoSim_reco.mat        % Recover the records from <SysCost_Eval>
indx     = (1:evno).';       % This is the range over which data is held
CostVec  = CostRecs(indx);   % This is the vector of costs
TimeVec  = TimsTakn(indx);   % This is the vector of times taken
SuppFctr = Supp_Facx(indx);  % This is the vector of over-genn. factors.

% --- Identify the best set of parameters so far. ---
[best_cost,ibstc] = min(CostVec);
fprintf(' Up to now, there have been %4d function evaluations \n',evno);
cost_per_MWh = best_cost*1E-3/(CostElems.totdmnd*CostElems.RE_dvlf);
fprintf(' Eval. #%4d yielded NPV cost=%8.2f(£bn) (=%7.3f(£/MWh))\n', ... 
        ibstc,best_cost/1E9,cost_per_MWh);
Supp_FacX = SuppFctr(ibstc);
fprintf(' The over-generation factor found was %8.5f ( ) \n', Supp_FacX);
ParamVec_X = (ParmVecx(ibstc,:)).';
nparm = size(ParamVec_X,1);

% --- Expand the arrays and re-write them to <NStoSim_reco.mat>.
n_mo_st = 500;
CostRecs  = [ CostRecs(1:evno); zeros(n_mo_st+5,1) ];
TimsTakn  = [ TimsTakn(1:evno); zeros(n_mo_st+5,1) ];
Supp_Facx = [ Supp_Facx(1:evno); zeros(n_mo_st+5,1) ];
ParmVecx  = [ ParmVecx(1:evno,:); zeros(n_mo_st+5,nparm) ];


% --- Now call optimisation again. ---
fprintf(' <restart_optim>: about to restart the optimisation \n');
save -mat NStoSim_reco.mat CostRecs ParmVecx Supp_Facx TimeSecs TimsTakn evno
fms_options = optimset('MaxFunEvals',n_mo_st); % Max. number of evaluations
Opt_ParamVec = ... 
fminsearch(@(x) SysCost_Eval(Supply_CA,Demand_CA,Storz,CostElems,x,NSSm_opts), ...
           ParamVec_X,fms_options);
