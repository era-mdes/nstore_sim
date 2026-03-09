% --- demo_01 ---
% This demonstrates a basic aspect of [NStore_sim]. 
% 
% <demo_01> uses the supplied function, <find_SFmin> to establish the 
% minimum over-supply factor for the system to be satisfactory.
% Note that there are 2 possible definitions of "satisfactory"
% 0 ... The total unmet demand does not exceed *** GWh or 
% 1 ... The minimum slack available at any one hour is at least *** GW
% This program uses both of them
% -------------------------------------------------------------------------

fprintf(' \n\n <demo_01>: Illustrates the use of <find_SFmin> \n\n');
path(path,'..');               % Add the folder above into the path search

% --- Call <prep_demo> to set up some data for us to use. ---
prep_demo;
fprintf('\n\n <demo_prep> has prepared a case of 3 stores ... \n');
fprintf('(1)                   WindTP                         \n');
fprintf('(2)       Compressed Air Energy Storage              \n');
fprintf('(3)     Electricity->Hydrogen->Electricity           \n');
fprintf('\n\n\n');

% --- Prepare the figure window.
H1 = figure(1);
set(H1,'position',[880 50 800 400]);  pause(0.02);  % Reposition figure
oldtime = clock;              % Store the time at the start of this.


% --- Now find an over-generation factor on supply - using two approaches
% --- --- First approach, seek when unmet demand is acceptable. ---
NSSm_opts.Accp_CRT = 0;       % Criterion for acceptability is unmet demand
NSSm_opts.Accp_UMD = 100;     % We can accept 100 GWh of unmet demand
[Supp_Fac0, Del_Fill, X_arr0, Y_arr0, X_arrX0, Y_arrX0] = ... 
      find_SFmin(Supply_CA, Demand_CA, Storz, NSSm_opts);
fprintf(' <demo_01>: Completed 1st search ... ');
fprintf(' based on max allowable unmet demand\n\n');

% --- --- Second approach, seek when minimum slack is acceptable. ---
NSSm_opts.Accp_CRT = 1;
NSSm_opts.Accp_SLK = 2.0;     % We insist on 2GW of "slack" at all times. 
[Supp_Fac1, Del_Fill, X_arr1, Y_arr1, X_arrX1, Y_arrX1] = ... 
      find_SFmin(Supply_CA, Demand_CA, Storz, NSSm_opts);
fprintf(' <demo_01>: Completed 1st search ... ');
fprintf(' based on min allowable hourly slack\n\n');

% --- Save the data. ---
save demo_01_data ... 
        X_arr0 Y_arr0 X_arrX0 Y_arrX0 X_arr1 Y_arr1 X_arrX1 Y_arrX1

% --- Now we load the data again. This makes sense because this 
%     section of the code can be executed separately at any time.
load demo_01_data 

% --- Do plots of the points found. ---
figure(1);

subplot(2,1,1);
plot(X_arr0,Y_arr0,'ro');   grid on;    hold on;
plot(X_arrX0,Y_arrX0,'b');  
plot(X_arr0,Y_arr0*0.0,'k');
plot(Supp_Fac0,0,'k+');  
plot(Supp_Fac0,0,'kx');  
plot(Supp_Fac0,0,'ko');  
xlabel(' Over-generation factor ->')
ylabel(' Criterion for acceptability (GWh) ->')
title(' Excessive Unmet Demand vs. over-genn. factor')
hold off;

subplot(2,1,2);
plot(X_arr1,Y_arr1,'ro');   grid on;    hold on;
plot(X_arrX1,Y_arrX1,'b');  
plot(X_arr1,Y_arr1*0.0,'k');
plot(Supp_Fac1,0,'k+');  
plot(Supp_Fac1,0,'kx');  
plot(Supp_Fac1,0,'ko');  
xlabel(' Over-generation factor ->')
ylabel(' Criterion for acceptability (GWh) ->')
title(' Minimum level of slack vs. over-genn. factor')
hold off;

fprintf(' Program <demo_01> is now completed \n');
fprintf(' Minimum supply factor to bring total unmet demand to \n');
fprintf(' acceptable level (%7.3f GWh) was found to be: %9.6f\n\n', ... 
        NSSm_opts.Accp_UMD, Supp_Fac0);
fprintf(' Minimum supply factor to bring minimum slack to \n');
fprintf(' acceptable level (%7.3f GW) was found to be:%9.6f\n\n', ...
        NSSm_opts.Accp_SLK, Supp_Fac1);
                   
