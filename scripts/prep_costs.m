function CostElems= prep_costs(StoCosts0, Supply, RE_costs, DR_pc_pa)
% --- prep_costs ---
% This function prepares a struct called <CostElems> containing relevant
% costing information for system costing. The main body of information is 
% in an array called <CostElems.StoCosts> which contains NPV costs for
% Input-Power, Output-Power, Storage-Capacity & fill deficit for each store
% <DR_pc_pa>  represents the "discount rate" (net of inflation).
% (i.e. if inflation is 2% and borrowing costs 6%, DR_pc_pa =~= 4)
% In effect, all monetary quantities are being referenced to £s at one 
% particular reference time.
%
% StoCosts0   : Primary info on storage CapEx and OpEx and deficit costs
% Supply      : Vector of hourly information about supply profile (1 unit)
% RE_costs    : A vector of (cost-per-MWh) for each individual hour! 
% DR_pc_pa    : "Net" discount rate as a percentage p.a. (net of inflatn.)
%
%    CostElems = prep_costs(StoCosts0, Supply, RE_costs, DR_pc_pa )
% 
% -------------------------------------------------------------------------

nhrs     = size(Supply,1);        % How many hours of data are present. 
nhpa     = 8766;                  % How many hours in the average year
nyrs     = round(nhrs/nhpa);      % The number of years in the period.
DR_pc_ph = (1+DR_pc_pa*0.01)^(1/nhpa);   % Discount factor (( )/ hr)
idxp5    = (1:nhrs).'-0.5;        % An index vector for devaluation.
Devalutn = DR_pc_ph.^idxp5;       % Devaluation vector.
% % % OpExUnit = ones(nhrs,1);          % A simple vector of 1s.
% % % Scalr_hr = sum(OpExUnit./Devalutn); % NPV of £1/hour.
% % % Scalr_yr = Scalr_hr/nhpa;         % NPV of £1/year.
txx      = (Supply.*RE_costs)*1E3;% Temporary variable immediately used.
RE_unit  = sum(txx./Devalutn);    % Genn. costs if over-generation = 1.0
totdmnd  = sum(Supply);           % Total supply (GWh)
RE_p_MWh = RE_unit*1E-3/totdmnd;  % Average NPV of RE cost per MWh
RE_dvlf  = sum(Supply./Devalutn)/totdmnd;  % Mean devaln. factor (supply) 

% --- Condense the storage cost information. ---
% Each store has values for CapEx, OpEx and life for each of 3 quantities.
StoCosts1 = condns_stocsts(StoCosts0, nyrs, DR_pc_pa);

% --- Create a struct for costs. ---
CostElems = struct('StoCosts', StoCosts1,...  % All storage cost elements
                   'RE_unit',  RE_unit,  ...  % Cost for "1 unit" of genn.
                   'RE_dvlf',  RE_dvlf,  ...  % Mean devaln. factr (supply)
                   'totdmnd',  totdmnd);      % Sum of all supply

end