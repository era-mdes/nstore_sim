function [Xmat, Pmat, Lmat, Dmat, Uvec, Cvec, Svec] =  ... 
                     NStore_sim( Supply_CA, Demand_CA, Storz, NSSm_opts);
% --- NStore_sim ---
% This function steps through time-series data for supply and demand
% and operates energy stores in a "near-optimal way" so as to best
% balance supply with demand. For the explanations below, one time-period
% is referred to as one "hour".
% Xmat ... Matrix of fill levels of each of N stores. (1 row per hr).
% Pmat ... Matrix of power into each of N stores.     (1 row per hr).
% Lmat ... Matrix of input losses for each of N sto.s (1 row per hr).
% Dmat ... Matrix of self-dischrg losses for N stores (1 row per hr).
% Uvec ... Vector of unmet demand.                    (1 entry per hr).
% Cvec ... Vector of constrained supply.              (1 entry per hr).
% Svec ... Vector of available "slack".               (1 entry per hr).
%          ("Slack" indicates how much power headroom is left at each hr)
% 
% Supply_CA ... A cell-array of supply vectors.
% Demand_CA ... A cell-array of demand vectors.
% Storz     ... A matrix describing the stores. 1 row of 10 nums per store.
% NSSm_opts ... A struct of options. 
% 
% Note#1: <Xmat> represents store fill levels at the END of each hour
% Note#2: <Pmat> represents store power values (positive is INPUT)
%
% [Xmat, Pmat, Lmat, Dmat, Uvec, Cvec, Svec] =  ... 
%                    NStore_sim( Supply_CA, Demand_CA, Storz, NSSm_opts);
% ------------------------------------------------------------------------

% --- Delegate to the full C MEX implementation if requested. ---
% Set NSSm_opts.Use_MEX_full = 1 to replace the entire M loop with C.
% NStore_sim_c.mex must be on the path (build with build_mex_extensions.m).
if isfield(NSSm_opts,'Use_MEX_full') && (NSSm_opts.Use_MEX_full == 1)
   [Xmat, Pmat, Lmat, Dmat, Uvec, Cvec, Svec] = ...
       NStore_sim_c(Supply_CA, Demand_CA, Storz, NSSm_opts);
   return;
end

% --- Initialise the matrices. ---
nhrs = size(Supply_CA{1},1);            % How many hours in time-series.
nsto = size(Storz,1);                   % How many stores represented.
xvec = Storz(:,3).*Storz(:,8);          % Initial fill levels.
Xmat = zeros(nhrs,nsto);                % Initialise array for fill levels
Pmat = zeros(nhrs,nsto);                % Initialise array for store powers
Lmat = zeros(nhrs,nsto);                % Initialise array for input losses
Dmat = zeros(nhrs,nsto);                % Initialise array 4 self-dsc losss
Uvec = zeros(nhrs,1);                   % Initialise array for unmet demand
Cvec = zeros(nhrs,1);                   % Initialise array for curtailed P
Svec = zeros(nhrs,1);                   % Initialise array for "slack".
OP_Powrz = (Storz(:,2)).';              % Row vec. of max storage op powers
SD_rates = (Storz(:,5));                % Vector of self-discharge rates
nchar= 0;                               % Initialise number of chars.

% --- Now run the large loop. This is the guts of NStore_sim.m---
xvec_prev = xvec;                       % Initialise <xvec_prev>
for ihrs=1:nhrs                         % Step through the hours.
   Pnet = Supply_CA{1}(ihrs)-Demand_CA{1}(ihrs); % Measure over-supply.
   [powers, powers_xc ] = ...           % Calculate powers into stores.
                calc_powers(Supply_CA,Demand_CA,ihrs,xvec,Storz,NSSm_opts);
   Pvec         = powers + powers_xc;   % Total power vector (excpt self-d)
   sumpvc = sum(Pvec);                  % Sum the powers going into storage
   % Calculate how much power could possibly come out from each store now.
   slaks_sto = min([OP_Powrz; xvec.']); % Row vector of "slack" per store.
   % --- Assess and record curtailed power or unmet demand.
   if (Pnet>0)                          % Curtailment is a possibility
      if (sumpvc<Pnet)                  % Curtailment has happened!
         Cvec(ihrs) = (Pnet-sumpvc);    % Record the curtailed power.
      end
   else                                 % Unmet demand is a possibility
      if (sumpvc>Pnet)                  % Unmet demand has happened!
         Uvec(ihrs) = (sumpvc-Pnet);    % Record the unmet demand.
      end
   end
   tx           = Pnet+sum(slaks_sto);  % Total slack available.     
   Svec(ihrs)   = max([tx 0]);          % Record slack (always non-neg.) 

   % --- Now assess input losses. ---
   flags_pos    = (Pvec > 0);             % These stores are charging.
   flags_neg    = 1 - flags_pos;          % These stores are discharging.
   lvec         = (Pvec.*flags_pos.*(1-Storz(:,4))); % The input losses
   delta_xvec   = (Pvec.*flags_pos.*Storz(:,4)) + (Pvec.*flags_neg);
   xvec         = xvec.*(1-SD_rates) + delta_xvec;   % Update fill levels.
   Xmat(ihrs,:) = xvec.';                 % Store the new fill levels.
   Pmat(ihrs,:) = Pvec.';                 % Store the store power values.
   Lmat(ihrs,:) = lvec.';                 % Store the input loss values.
   Dmat(ihrs,:) = (xvec.*SD_rates).';     % Store the self-discharg values.
   
   if (rem(ihrs,NSSm_opts.Rept_Int)==0)
      iok=backspac(nchar);                % Wind back to start of line! 
      strng=sprintf(' <NStore_sim>::Completed hr#%7d of %7d \n',ihrs,nhrs);
      fprintf(strng);
      nchar=length(strng);                % Count chars for next wind-back
   end

   % --- Check that all levels remain within the limits. ---
   iok = check_xlims(ihrs, xvec, xvec_prev, Storz, powers, powers_xc);
   xvec_prev = xvec;                      % Update the "previous xvec".
end
iok=backspac(nchar);                      % Wind back to start of line! 

end