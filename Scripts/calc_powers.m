function [powers, powers_xc ] = ... 
                calc_powers(Supply_CA,Demand_CA,ihrs,xvec,Storz,NSSm_opts);
% --- calc_powers ---
% This function computes a column vector <powers> comprising <NSto> 
% individual powers where <NSto> is the number of separate stores.
% Positive values of power are charging the stores. 
% Negative values of power are discharging the stores.
% Supply_CA  ... is a cell array of supply vectors (orig + downsampled)
% Demand_CA  ... is a cell array of demand vectors (orig + downsampled)
% ihrs       ... is the hour being considered now
% Storz      ... describes the stores. It has 10 columns & 1 row per store
% The store parameters are held in array <Storz> in the following order:
% Input power (GW),      Output power (GW),     Storage capacity,
% Roundtrip eff,         Self-Discharge Rate,
% Non-Dim <at>,          Non-Dim <bt>,          Initial fill levels,                           ( )
% Proportionate use for forecasting purposes    ( ),
% Down-sampling ratios                          ( ).
% 
% The "attractiveness" for any store is unity for all values of the
% non-dimnensionalised fill level between <at> & <bt>.
% Positive <Pnet> is when there is an excess of power (store charging).
% Negative <Pnet> is when there is power shortfall (store discharging).
% -------------------------------------------------------------------------

% --- Initialise the outputs and the fill-level adjustments. ---
powers    = xvec*0.0; 
powers_xc = xvec*0.0; 
xvec_c    = xvec*0.0; 
xvec_d    = xvec*0.0; 

% --- Calculate the net power available now.
Pnet      = Supply_CA{1}(ihrs) - Demand_CA{1}(ihrs);

% --- Unpack the (relevant parts of) array Storz.
% PIvec   = Storz(:,1);   % Input power ratings. (Not used here).
% POvec   = Storz(:,2);   % Output power ratings. (Not used here).
NSto    = size(Storz,1);% How many stores are there. 
SCvec   = Storz(:,3);   % The storage capacities 
effvec  = Storz(:,4);   % Vector of round trip efficiencies for the stores.
rtevec  = sqrt(effvec); % Vector of square roots of eta (efficiency)
dschrt  = Storz(:,5);   % Vector of self-discharge rates for the stores.
atvec   = Storz(:,6);   % Non-dim. fill levels below which mrg. value rises
btvec   = Storz(:,7);   % Non-dim. fill levels above which mrg. value falls
% init_x  = Storz(:,8);   % Initial fill levels. Not used directly here.
% propcd  = Storz(:,9);   % Proportionate duty in energy storage (future)
% ds_rat  = Storz(:,10);  % Downsampling ratios. Not used directly here.

% --- Now adjust the present fill levels based on discharge level. ---
%     (Note, this only affects the calculations of power. It does not
%      affect the actual values).
xvec_tmp = xvec.*(1-dschrt);   % Use this vector to determine <power>.
xvec_F   = xvec_tmp;           % This is the default "future" vector. 

% --- Now prepare the forward views of fill levels. ---
%     This serves ONLY to inform priority levels for charging/discharging
FST_DS = NSSm_opts.FST_DS;     % How many forward steps of downsampled data
if (FST_DS>0)           % Act only if some foresight is called-for
   for iSto=1:NSto-1;   % Apply foresight to each store except the slowest
      DS_rat = Storz(iSto,10); % The downsampling ratio for this store
      intvl  = ceil(ihrs/DS_rat-1E-9); % Which downsampled intrvl are we in
      jntvl  = DS_rat*intvl+1-ihrs;    % How many hours left in this intvl
      kntvl  = DS_rat-jntvl;           % How many hours at start of last
      vMult  = [ (jntvl/DS_rat); ones((DS_rat-1),1); (kntvl/DS_rat) ];
      irng   = (intvl : (intvl+DS_rat)); % Range of relev. down-sampld data
      Supply_subr = Supply_CA{iSto+1}(irng);  % Down-sampld supply sub-rng 
      Demand_subr = Demand_CA{iSto+1}(irng);  % Down-sampld demand sub-rng 
      Power_subr  = Supply_subr-Demand_subr;  % Down-sampld net power sub-r
      Delta_E     = DS_rat*(vMult.'*Power_subr);  % The energy delta
      xvec_F(iSto)= get_x_futr(xvec_tmp, Storz, iSto, DS_rat, Delta_E);
   end
end

% --- Now for full set of stores, determine charging/discharging priority 
NDFills = xvec_F./SCvec;  % Non-dimensionalised fill levels.
attrctvnss = get_attrctvnss(NDFills,atvec,btvec);  % Evaluate attractivness
marg_vals_chg  = attrctvnss.*rtevec;        % Marginal values (charging)
marg_vals_dchg = attrctvnss./rtevec;        % Marginal values (discharging)
[~,prio_c] = sort(1000-marg_vals_chg);      % order of priority (charging).
[~,prio_d] = sort(marg_vals_dchg);          % order of priority (dschrgng).

if (Pnet>0)             % Stores are charging.
   powers(prio_c)  = calc_powrs_c(Pnet,xvec_tmp(prio_c),Storz(prio_c,:));
   xvec_c     = powers.*effvec; % This is xvec adjustment for charging
elseif (Pnet<0)         % Stores are discharging.
   powers(prio_d)  = calc_powrs_d(Pnet,xvec_tmp(prio_d),Storz(prio_d,:));
   xvec_d     = powers;         % This is xvec adjustment for discharging 
end

% --- Now consider whether any cross-charging should occur. ---
% Cross-charging can occur if value can be increased by moving energy
% The fill levels have changed slightly. Here we do not recalc priorities
% NDFills        = xvec_tmp./SCvec;     % Non-dimensionalised fill levels.
% attrctvnss     = get_attrctvnss(NDFills,atvec,btvec); % Eval. attrctvness
% marg_vals_chg  = attrctvnss.*rtevec;  % Marginal values (charging)
% marg_vals_dchg = attrctvnss./rtevec;  % Marginal values (discharging)
if (NSSm_opts.XC_OK==1)                 % Cross-charging is enabled.
   xvec_updtd = xvec_tmp + xvec_c + xvec_d; % Update the fill levels 
   powers_xc  = calc_powrs_xc( powers, xvec_updtd, Storz, ...
                            marg_vals_chg, marg_vals_dchg, prio_c, prio_d);
end

end    % End of the function. 
