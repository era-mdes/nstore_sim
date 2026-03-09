function [SysCost,Supp_Fctr,StorzT] = ...
 SysCost_Eval(Supply_CA, Demand_CA, Storz, CostElems, ParamVec, NSSm_opts)
% --- SysCost_Eval ---
% This function determines the system cost depending on the independent
% entries in vector <ParamVec> (which is used to modify <Storz>) and based 
% on other fixed quantities. 
% Different versions of this function will apply to different cases. 
% This particular version is suitable for an investigation of a 3-store
% system operating with the data that CLS used for the Royal Society report
% Supply_CA  : A cell array containing original and down-sampled Supply.
% Demand_CA  : A cell array containing original and down-sampled Demand.
% Storz      : Array describing stores. Entries 1-3 in each row resettable
% CostElems  : Struct containing all info. required to determine costs
% ParamVec   : Used to define power ratings and capacities of all stores
% NSSm_opts  : A struct containing simulation options.
% In this version, ParamVec has 9 entries.
%
%[SysCost,Supp_Fctr,StorzT] = ...
% SysCost_Eval(Supply_CA, Demand_CA, Storz, CostElems, ParamVec, NSSm_opts)
%
% -------------------------------------------------------------------------

% --- Copy <Storz> array and replace entries using ParamVec. ---
StorzT = params_2_storz(Storz,ParamVec);

% --- Now determine the minimum over-generation factor, Supp_Fctr. ---
%     Note that this also finds <Del_Fill> and some diagnostic vectors.
[Supp_Fctr, Del_Fill, X_arr, Y_arr, X_arrX, Y_arrX] = ... 
      find_SFmin(Supply_CA, Demand_CA, StorzT, NSSm_opts);

% --- Now determine the overall system cost. 
[SysCost,Cost_p_MWh,StoCostMat]  = ... 
        calc_cost( StorzT, CostElems, Supp_Fctr, Del_Fill, 0);

% --- Extend and record the data about progress. ---    
load NStoSim_reco;       % Recover the data previously gathered. 
evno = evno+1;           % increment the evaluation counter.
ParmVecx(evno,:) = ParamVec.';  % Log the parameters vector
CostRecs(evno)   = SysCost;     % Log the costs
Supp_Facx(evno)  = Supp_Fctr;   % Log the over-genn. factor. 

OldTime_Secs     = TimeSecs;    % Record the "previous time". 
tt               = clock();     % What time is it now?
TimeSecs         = tt(3)*(24*3600)+tt(4)*3600+tt(5)*60+tt(6);
TimsTakn(evno,:) = TimeSecs-OldTime_Secs;  % Record how many seconds taken
% --- Now record the details. ---
save -mat NStoSim_reco.mat evno CostRecs ParmVecx Supp_Facx TimsTakn TimeSecs
% --- Flag progress to the user. ---
fprintf('<SysCost_Eval> #%6d:: Cost = £%7.2fbn \n',evno,SysCost/1E9);

end