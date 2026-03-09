% --- report_2_xls ---
% This script reports the full set of parameters and trajectories
% to CSV files. The case may either be drawn from the records from
% an optimisation or it may simply be a single fixed set of store
% properties.
% -----------------------------------------------------------------------

fprintf('\n\n <Report_2_xls> \n');
fprintf('This script writes a full set of case information to CSV files\n');
fprintf('The case may be based either on ... \n');
fprintf('(1)  The information present in file <base_data> or \n');
fprintf('(2)  A specific step in an optimisation process \n');
fprintf('The entries in array <Storz> are different in the two cases. ');
iwhich = input(' Which one to pursue ? (1/2) : ');

load base_data               % Recover the record of basic problem data
if (iwhich==1)
   fprintf('\n Processing information using only <base_data> \n');
   % --- First determine the over-generation factor required.
   [Supp_Factor, Del_Fill, X_arr, Y_arr, X_arrX, Y_arrX]  = ... 
        find_SFmin(Supply_CA, Demand_CA, Storz, NSSm_opts);
   Storz_T    = Storz;       % Simply copy the array <Storz>
   igood=1;
elseif (iwhich==2)
   load NStoSim_reco.mat        % Recover the records from <SysCost_Eval>
   CostRecs1 = CostRecs(1:evno);% Chop out the data not yet populated.
   fprintf('\n Processing information from an optimisation run \n');
   nevno = evno;
   fprintf('\n There have been %5d evaluations of the function \n',nevno);
   [Cmin,icmin] = min(CostRecs1);
   fprintf('\n The lowest-cost evaluation result was #%5d \n',icmin);
   ievno = input(' Which of these records to examine? : ');
   if (ievno <= nevno)
      Supp_Factor = Supp_Facx(ievno);
      ParamVec_X  = (ParmVecx(ievno,:)).';
      Storz_T     = params_2_storz( Storz, ParamVec_X );
      igood=1;
   else
      fprintf('\n Invalid record. No action being taken \n');
      igood=0;
   end
else
   fprintf('\n Invalid selection. No action being taken \n');
   igood=0;
end

% --- Now if we have good data, we write it to CSV files.
if (igood==1)
   % --- Scale up the supply cell-array. ---
   Supply_CA1 = scale_CA(Supply_CA, Supp_Factor);  % Scaled-up supply.
   
   % --- Now re-run NStore_sim to compute the complete trajectories. 
   [Xmat, Pmat, Lmat, Dmat, Uvec, Cvec, Svec] =  ... 
                    NStore_sim( Supply_CA1, Demand_CA, Storz_T, NSSm_opts);
   nhrs   = size(Xmat,1);
   NStor  = size(Storz,1);
   Tvec   = (1:nhrs).';
   DStorz = [(1:NStor).' Storz_T(:,1:3)  Storz_T(:,4)*100 Storz_T(:,5:7)];
   Data_A = [ Tvec Supply_CA1{1} Demand_CA{1} ];
   Data_B = [ Tvec Xmat ];
   Data_C = [ Tvec Pmat ];
   Lvec   = Lmat*ones(NStor,1);
   Dvec   = Dmat*ones(NStor,1);
   Data_D = [ Tvec Lvec Dvec Uvec Cvec Svec ];

   tic;
   csvwrite('NSSm_Store_Params.csv', DStorz);
   timtakn = toc;
   fprintf(' <NSSm_Store_Params.csv> now written:     (%6.2g (s))\n',timtakn);
   % --- --- Store parameters now written out. ---
   tic;
   csvwrite('NSSm_Supply_n_Demand.csv', Data_A);
   timtakn = toc;
   fprintf(' <NSSm_Supply_n_Demand.csv> now written:  (%6.2g (s))\n',timtakn);
   % --- --- Supply (normalised) and Demand now written out. ---
   tic;
   csvwrite('NSSm_Store_Fill_Levels.csv', Data_B);
   timtakn = toc;
   fprintf(' <NSSm_Store_Fill_Levels.csv> now written:(%6.2g (s))\n',timtakn);
   % --- --- Store fill-levels now written out. ---
   tic;
   csvwrite('NSSm_Store_Power_Levels.csv', Data_C);
   timtakn = toc;
   fprintf(' <NSSm_Store_Power_Levels.csv> now written:(%6.2g (s))\n',timtakn);
   % --- --- Store power-levels now written out. ---
   tic;
   csvwrite('NSSm_Other_Vectors.csv', Data_D);
   timtakn = toc;
   fprintf(' <NSSm_Other_Vectors.csv> now written:    (%6.2g (s))\n',timtakn);
   % --- --- The remaining "other vectors" now written out. ---

end
