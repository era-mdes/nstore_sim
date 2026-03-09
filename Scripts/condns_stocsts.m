function StoCosts1 = condns_stocsts( StoCosts0, N_year, DRate_PC);
% --- condns_stocsts ---
%    This function condenses the costs of storage into just 4 numbers
% for each store having begun with 10 separate numbers for each store
% held in the array <StoCosts0>. Each store is characterised by 3 distinct 
% quantities for each of: input power, output power and storage capacity. 
%    Those three quantities are: CapEx, annual OpEx as a percentage of 
% CapEx and the asset lifetime in years. The 10th number is the cost 
% (measured in £ at the start of the period) of each MWh of deficit in 
% fill level between start and end of the period of <N_year> years. 
%    The 4 output numbers per store in each row of the output array,
% <StoCosts1> are the equivalent NPVs of costs for the period of <N_year> 
% years followed by the cost (in year0 money) per MWh of deficit in fill.
%
% Within StoCosts0, each row comprises 3 x CapEx values, 3 x OpEx (%) and 
% 3 x lifetimes (years) followed by the cost of energy deficit.
%
%   StoCosts1 = condns_stocsts( StoCosts0, N_year, DRate_PC);
% -------------------------------------------------------------------------

NSto       = size(StoCosts0,1);             % How many stores.
NPV_factor = equiv_NPV(N_year,DRate_PC);    % Conversion of annual payment

StoCosts1 = zeros(NSto,4);
for iSto=1:NSto
   CapEx_IP_Powr = StoCosts0(iSto, 1);      % CapEx (£/kW) for input power
   CapEx_OP_Powr = StoCosts0(iSto, 2);      % CapEx (£/kW) for output power
   CapEx_OP_Capc = StoCosts0(iSto, 3);      % CapEx (£/kWh) for capacity
   OpEx_IP_Powr  = StoCosts0(iSto, 4);      % OpEx (%) for input power
   OpEx_OP_Powr  = StoCosts0(iSto, 5);      % OpEx (%) for output power
   OpEx_OP_Capc  = StoCosts0(iSto, 6);      % OpEx (%) for capacity
   Life_IP_Powr  = StoCosts0(iSto, 7);      % Lifetime (yrs) : input power
   Life_OP_Powr  = StoCosts0(iSto, 8);      % Lifetime (yrs) : output power
   Life_OP_Capc  = StoCosts0(iSto, 9);      % Lifetime (yrs) : capacity
   Cost_E_Defcit = StoCosts0(iSto,10);      % Cost (£/MWh) for sto deficit
   % --- Roll-up CapEx & OpEx for input power into simple NPV (£/kW).
   tx = equiv_NPV(Life_IP_Powr,DRate_PC);        % An intermediate variable
   ty = CapEx_IP_Powr*(1 + tx*OpEx_IP_Powr/100); % An intermediate variable
   NPV_IP_Powr = ty * NPV_factor/tx;        % Assign NPV value
   % --- Roll-up CapEx & OpEx for output power into simple NPV (£/kW).
   tx = equiv_NPV(Life_OP_Powr,DRate_PC);        % An intermediate variable
   ty = CapEx_OP_Powr*(1 + tx*OpEx_OP_Powr/100); % An intermediate variable
   NPV_OP_Powr = ty * NPV_factor/tx;        % Assign NPV value
   % --- Roll-up CapEx & OpEx for storage capacity into simple NPV (£/kWh).
   tx = equiv_NPV(Life_OP_Capc,DRate_PC);        % An intermediate variable
   ty = CapEx_OP_Capc*(1 + tx*OpEx_OP_Capc/100); % An intermediate variable
   NPV_OP_Capc = ty * NPV_factor/tx;        % Assign NPV value
   % --- Install the condensed costs into <StoCosts1>
   StoCosts1(iSto,:) = [NPV_IP_Powr NPV_OP_Powr NPV_OP_Capc Cost_E_Defcit]; 
end

end