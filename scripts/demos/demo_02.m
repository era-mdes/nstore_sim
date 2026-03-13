% --- demo_02 ---
% This demonstrates a basic aspect of [NStore_sim]. 
% 
% <demo_02> shows that we can find the surface for how much over-genn.
% must be provided given a system definition in which the output power
% from storage is essentially unlimited and in which the rated input power
% and the storage capacity vary over known ranges. 
% -------------------------------------------------------------------------

fprintf('\n\n <demo_02>: Illustrates that we can solve for one \n');
fprintf('            Independent Variable (over-generation) given\n');
fprintf('            certain fixed values for capacity and input power\n');
path(path,'..');               % Add the folder above into the path search

% --- Avoid calling <prep_demo> because it throws up unhelpful message. ---
prep_demo;

% --- Cut down the stores data to include only 1 store ... Hydrogen.
Storz = Storz(3,:);
fprintf('\n\n This script examines a case where there is 1 store \n');
fprintf('(1)     Electricity->Hydrogen->Electricity           \n');
fprintf('\n\n\n');

% --- Establish that we mean to seek solutions based on 1GW minimum slack
NSSm_opts.Accp_CRT = 1;
NSSm_opts.Accp_SLK = 1.0;     % We insist on 1GW of "slack" at all times. 
SC_min  = 10E3;               % The minimum value of storage capacity
SC_max  = 120E3;              % The maximum value of storage capacity
num_SC  = 12;                 % How many discrete values of SC to consider
SC_vctr = SC_min + (SC_max-SC_min)*(0:(num_SC-1)).'/(num_SC-1);
PI_min  = 15;                 % Minimum value of rated input power (GW)
PI_max  = 75;                 % Maximum value of rated input power (GW)
num_PI  = 13;                 % How many discrete values of PI to consider
PI_vctr = PI_min + (PI_max-PI_min)*(0:(num_PI-1)).'/(num_PI-1);
PO_tmp  = 100;                % Set the output power to a large constant. 

% --- Establish rectangular arrays for the data. ---
PI_mat = zeros(num_PI,num_SC);
SC_mat = zeros(num_PI,num_SC);
SF_mat = zeros(num_PI,num_SC);


% --- Now launch the loop! 
for i_PI=1:num_PI
   PI_tmp = PI_vctr(i_PI);
   for i_SC=1:num_SC
      SC_tmp = SC_vctr(i_SC);
      PI_mat(i_PI,i_SC) = PI_tmp;
      SC_mat(i_PI,i_SC) = SC_tmp;
      Storz(1:3) = [ PI_tmp, PO_tmp, SC_tmp ];
      [Supp_Fac1, Del_Fill, X_arr, Y_arr, X_arrX, Y_arrX] = ... 
            find_SFmin(Supply_CA, Demand_CA, Storz, NSSm_opts);
      fprintf(' Completed the case (%3d,%3d) ... Supp_Fac=%7.4f\n', ... 
              i_PI, i_SC, Supp_Fac1);

      SF_mat(i_PI,i_SC) = Supp_Fac1;
   end
end


save demo_02_data PI_mat SC_mat SF_mat

% --- Now we load the data again. This makes sense because this 
%     section of the code can be executed separately at any time.
load demo_02_data 

% --- Prepare the figure window.
H1 = figure(1);  clf;
set(H1,'position',[880 450 800 400]);  pause(0.02);  % Reposition figure

surf( PI_mat, SC_mat/1E3, SF_mat);
xlabel(' Input Power (GW(e)) -> ')
ylabel(' Storage capacity (GWh(e)) -> ')
zlabel(' System over-genn. factor -> ')
