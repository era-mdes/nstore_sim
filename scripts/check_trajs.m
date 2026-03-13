function [Errz, Cnsts] = check_trajs(Supply_CA, Demand_CA, Storz, ...
                     NSSm_opts, Xmat,Pmat,Lmat,Dmat, Uvec,Cvec,Svec, irng)
% --- check_trajs ---
% This function performs a set of checks on some of all of an 
% existing trajectory and it reports the errors found in each one of 
% a number of different checks.
%
% The input arguments are ... 
% 
% Supply_CA ... A cell-array of supply vectors.
% Demand_CA ... A cell-array of demand vectors.
% Storz  ... A matrix describing the stores.          (1 row per store).
% NSSm_opts ... A struct of options. 
% Xmat ... Matrix of fill levels of each of N stores. (1 row per hr).
% Pmat ... Matrix of power into each of N stores.     (1 row per hr).
% Lmat ... Matrix of input losses for each of N sto.s (1 row per hr).
% Dmat ... Matrix of self-dischrg losses for N stores (1 row per hr).
% Uvec ... Vector of unmet demand.                    (1 entry per hr).
% Cvec ... Vector of constrained supply.              (1 entry per hr).
% Svec ... Vector of available "slack".               (1 entry per hr).
%          ("Slack" indicates how much power headroom is left at each hr)
% irng ... An optional input to indicate a subset of the trajectory.
%          Note that the entries in irng must be consecutive.
%          The default is "check the whole trajectory".
%
% The output arguments are ... 
% 
% Errz ... An array of dimension (M x (N+2)) where M is the number of hours
%          in the trajectory to be checked. With N stores:
%          Columns 1:N ... energy balance errors for the stores.
%          Col. N+1    ... power balance error
%          Col. N+2    ... error in total losses
% Cnsts .. An array of dimension (M x N) identifying what constraints
%          have applied to each store during each hour.
%          These values are 4-digit numbers with each digit being 0 or 1. 
%          (1): Input power limit,    (2): Store over-fill limit
%          (3): Output power limit,   (4): Store empty limit
% 
% Note#1: <Xmat> represents store fill levels at the END of each hour
% Note#2: <Pmat> represents store power values (positive is INPUT)
%
% Errz = check_trajs( Supply_CA, Demand_CA, Storz, NSSm_opts, ...
%                     Xmat, Pmat, Lmat, Dmat, Uvec, Cvec, Svec, irng)
% ------------------------------------------------------------------------

% --- Extract the full-length supply and demand vectors and find <nhrs>
Supply_vec = Supply_CA{1};
nhrs_supp  = max(size(Supply_vec));
Demand_vec = Demand_CA{1};
nhrs_dmnd  = max(size(Demand_vec));
if (abs(nhrs_supp - nhrs_dmnd) > 0)
   fprintf(' ERROR trapped in <check_trajs> \n');
   fprintf(' nhrs (Supply) = %8d \n',nhrs_supp);
   fprintf(' nhrs (Demand) = %8d \n',nhrs_dmnd);
   fprintf(' Please break out here: ');  pause
else
   nhrs = nhrs_supp;
end

% --- Extract SD_rates. ---
SD_rates = Storz(:,5);

% --- Set irng if necessary. ---
if (nargin<11)
   irng = (1:nhrs).';
end
mhrs = max(size(irng));                % How many hours to examine.

% --- Set the initial values of the state. (Prior to hour (irng(1)) )
if (irng(1)==1)
   xvec = (Storz(:,3).*Storz(:,8));
else
   xvec = (Xmat((irng(1)-1),:)).';
end

% --- Initialise the outputs. ---
NSto = size(Storz,1);                  % How many stores exist.
Errz = zeros(mhrs,NSto+2);             % Initialise the array of errors.
Cnsts= zeros(mhrs,NSto);               % Initialise the array of contraints

% --- Now step through the hours in <irng>. ---
for ihr = 1:mhrs;                      % Step through all hours. 
    jhr   = irng(ihr);                 % Pick out the hour index. 
    Pnet  = Supply_vec(jhr) - Demand_vec(jhr);   % This is net power
    Pvec  = (Pmat(jhr,:)).';           % The vector of powers
    Pvec_pos = (Pvec>0).*Storz(:,4);   % Positive powers ? (scale by eff)
    Pvec_neg = (Pvec<0);               % Negative powers ?
    xvecN = xvec.*(1-SD_rates) + Pvec.*(Pvec_neg+Pvec_pos); % 
    xvecT = Xmat(jhr,:).';             % This is the recorded new state.
    Errz(ihr,1:NSto) = (xvecN-xvecT).';% Store the "store-fill errors"!
    Errz(ihr,NSto+1) = Pnet-sum(Pvec)+Uvec(jhr)-Cvec(jhr); 
    lvecN = Pvec.*(Pvec>0).*(1-Storz(:,4));   % Recalc'd losses.
    Errz(ihr,NSto+2) = sum(abs(lvecN.' - Lmat(jhr,:))); % Store loss errors
    
    % --- Re-run the power calculations - as done within NStore_sim
    [powers, powers_xc ] = ...         % Calculate powers into stores.
              calc_powers(Supply_CA,Demand_CA,jhr,xvec,Storz,NSSm_opts);
    powers_Tot = powers + powers_xc;   % Sum contributions to store powers 
    ftol = (1-1E-9);                   % Allow for some tolerance.
    for jsto=1:NSto                    % Populate entries in Cnsts
       if (powers_Tot(jsto)>Storz(jsto,1)*ftol)  % Input power is at max
          Cnsts(ihr,jsto) = Cnsts(ihr,jsto) + 1000; 
       end
       if (xvecT(jsto)>Storz(jsto,3)*ftol)       % Store is full
          Cnsts(ihr,jsto) = Cnsts(ihr,jsto) + 100; 
       end
       if ((0-powers_Tot(jsto))>Storz(jsto,2)*ftol)  % Output power at max
          Cnsts(ihr,jsto) = Cnsts(ihr,jsto) + 10; 
       end
       if (xvecT(jsto)<Storz(jsto,3)*(1-ftol))   % Store is empty
          Cnsts(ihr,jsto) = Cnsts(ihr,jsto) + 1; 
       end
    end
    
    xvec  = xvecT;                     % Cascade the recorded state. 
end

end  % --- End of the function.
