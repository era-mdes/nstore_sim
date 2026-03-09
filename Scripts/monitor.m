% --- monitor ---
% This script examines progress of optimisation analysis being conducted 
% using a separate instance of MATLAB. This is possible because each time
% that the function <SysCost_Eval> is called, it updates a set of records
% and writes those back to file <NStoSim_reco.mat>. This script recovers 
% data from <NStoSim_reco.mat>.
% -----------------------------------------------------------------------

load base_data               % Recover the record of basic problem data
load NStoSim_reco.mat        % Recover the records from <SysCost_Eval>
indx     = (1:evno).';       % This is the range over which data is held
CostVec  = CostRecs(indx);   % This is the vector of costs
TimeVec  = TimsTakn(indx);   % This is the vector of times taken
SuppFctr = Supp_Facx(indx);  % This is the vector of over-genn. factors.

figure(1);
subplot(3,1,[1; 2]);
plot(indx,CostVec/1E9);    grid on;
dfcit = 10*floor(min(CostVec/1E9)/10);
ty = (dfcit + 40);
axis([0 evno dfcit ty]);
title(' System cost vs. evaluation number in optimisation');
xlabel(' System Cost Evaluation Number ->');
ylabel(' System NPV Cost (Â£bn) ->');
subplot(3,1,3);
plot(indx,TimeVec);    grid on;
title(' Computation time per evaluation ');
xlabel(' System Cost Evaluation Number ->');
ylabel(' Computational time (s) ->');

[best_cost,ibstc] = min(CostVec);
fprintf(' Up to now, there have been %4d function evaluations \n',evno);
cost_per_MWh = best_cost*1E-3/(CostElems.totdmnd*CostElems.RE_dvlf);
fprintf(' Eval. #%4d yielded NPV cost=%8.2f(£bn) (=%7.3f(£/MWh))\n', ... 
        ibstc,best_cost/1E9,cost_per_MWh);
Supp_FacX = SuppFctr(ibstc);
fprintf(' The over-generation factor found was %8.5f ( ) \n', Supp_FacX);
    
% --- Extract the best parameter vector. ---
ParamVec_X = (ParmVecx(ibstc,:)).';
nparm = size(ParamVec_X,1);

% fprintf('\n The best parameter set is as follows : \n');
% for iparm=1:nparm
%    fprintf(' Parameter #%2d = %10.2f (which maps to %10.2f)\n', ... 
%           iparm,ParamVec_X(iparm),exp(ParamVec_X(iparm)));
% end

% --- Examine the energy throughputs for the best case. ---
% --- Re-do the simulation within <energy_thru> to see throughputs ---
Supply_CA1 = scale_CA(Supply_CA, Supp_FacX);  % Scaled-up supply.
StorzT = params_2_storz(Storz,ParamVec_X);    % Set the storage parameters.
[InE, OutE, Del_Fill, Xmat, Pmat, Lmat, Dmat, Uvec, Cvec, Svec] ... 
        = energy_thru(Supply_CA1, Demand_CA, StorzT, NSSm_opts);
NSto = size(StorzT,1);
for iSto=1:NSto
   fprintf(' Store #%2d:  Total energy (in,out) =',iSto);
   fprintf(' (%8.2f,%8.2f) (TWh)\n',InE(iSto)/1E3,OutE(iSto)/1E3);
   ratx = OutE(iSto)/InE(iSto);
   effx = StorzT(iSto,4);
   fprintf('             Op/Ip Ratio = %8.5f, eta = %8.5f\n',ratx,effx);
   dfcit= Del_Fill(iSto)/1E3;
   fprintf('             Store deficit = %8.6f (TWh)\n',dfcit);
end

% --- Now present the summary breakdown of costs. ---
[SysCost, Cost_p_MWh, StoCostMat] = ...
              calc_cost(StorzT, CostElems, Supp_FacX, Del_Fill, 1);
          
% --- Finally offer plots of trajectories. ---
iplot = input('Plot one or more trajectories for this case ? (0/1):');
if (iplot==1)
   figure( );
   iok=traj_plots(Xmat, Pmat, Lmat, Dmat, Uvec, Cvec, Svec);
end




