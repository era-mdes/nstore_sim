function x_i = get_x_futr( xvec, Storz, iSto, DS_rat, Delta_E);
% --- get_x_futr ---
% This function apportions a fraction of the energy, <Delta_E>, 
% to store #iSto. The existing fill level of this stores is in <xvec>.
% The parameters of the stores are held in array <Storz>.
% Recall that input energy is multipled by efficiency to cause the
% difference in the energy content of any one store. 
% The store has two constraints. For charging, those are determined by the
% unfilled capacity (divided by efficiency) and the input power rating. 
% For discharging, those are determined by the amount of energy in store
% and by the output power rating. If the constraints are hit, then the
% energy that was to have been put in (or taken out) would be distributed
% proportionately over the other stores but that does not matter here.
% The purpose of this forecasting is simply to set priorities on which 
% stores should fill or empty first. We are focused on store #iSto.
% 
%     x_i = get_x_futr( xvec, Storz, iSto, DS_rat, Delta_E);
% 
% ------------------------------------------------------------------------

x_i = xvec(iSto);                % Initialise the output argument.
tt  = Storz(iSto,9)/sum(Storz(iSto:end,9)); % What fraction to allocate.

if (Delta_E > 0)                 % Distribute positive energy differential
   % --- Calculate the limits on how much energy could be put into #iSto
   tx  = DS_rat*Storz(iSto,1);   % The limit on input energy from power 
   ty  = (Storz(iSto,3)-x_i)/Storz(iSto,4)); % Energy limit on input enrg
   tz  = Delta_E*tt;             % How much we might seek to put in.
   tw  = min([ tx ty tz ]);      % This is the controlling amount.
   x_i = x_i + tw*Storz(iSto,4); % Update x_i
else                             % Distribute negative energy differential
   % --- Calculate the limits on how much energy could be taken from #iSto
   tx  = DS_rat*Storz(iSto,2);   % The limit on output energy from power 
   ty  = x_i;                    % Limit on output energy based on energy
   tz  = 0-Delta_E*tt;           % How much we might seek to take out.
   tw  = min([ tx ty tz ]);      % This is the controlling amount.
   x_i = x_i - tw;               % Update x_i
end

end