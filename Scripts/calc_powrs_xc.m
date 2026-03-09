function powers_xc = calc_powrs_xc( powers, xvec, Storz, ... 
                                    mrg_vals_c,mrg_vals_d, prio_c,prio_d)
% --- calc_powers_xc ---
% This function calculates how much cross-charging should occur. This
% function is always called after we have already calculated how to
% operate the stores in order to address all system excess/shortfall. 
% The power already committed for system excess/shortfall is in <powers>.
% The set of fill levels (already updated to account for the changes that
% occur due to accommodating the system excesses or shortfalls) is <xvec>
% 
% The marginal values for charging and discharging are held in arrays
% <mrg_vals_c> and <mrg_vals_d> respectively and the priorities for 
% charging and discharging are <prio_c> and <prio_d>.
%
% The logic operates by setting pointers to the stores most eligible to
% be charged and discharged. It steps along one pointer each time until
% there is no longer any scope for cross-charging. Which pointer moves
% depends on which store limited the power transfer ... charging side or
% discharging side. 
%
% At each step, we record the changes in powers committed for two different 
% stores (one releasing and one receiving energy) and we also record the 
% changes the energy levels that will be left in those two stores.
% 
% NOTE: Cross-charging makes sense only when the power-ratings of the 
% stores are a potential limit (which they must be in an optimal system).
% Cross-charging loses energy - but it "keeps storage power in play".
% Cross-charging only happens when at least one store is close to a border.
% 
%     powers_xc = calc_powers_xc( powers, xvec, Storz, ...
%                                 mrg_vals_c, mrg_vals_d, prio_c, prio_d);
% 
% ------------------------------------------------------------------------

idx_c = 1;         % Initialise the pointer for the charging store.
idx_d = 1;         % Initialise the pointer for the discharging preference.
jdx_c = prio_c(idx_c); % Identify the store most eligible for charging
jdx_d = prio_d(idx_d); % Identify the store most eligible for discharging
powers_xc = powers*0.0;% Initialise the output
powerz = powers;   % Initialise the "powers already committed".
xvcz   = xvec;     % Initialise the "energy levels in stores".
mrg_vls_ct = mrg_vals_c;  % Copy the array mrg_vals_c. 
mrg_vls_dt = mrg_vals_d;  % Copy the array mrg_vals_d. 
xbig = max(mrg_vls_ct)*2; % This marginal value would be BIG.
NSto = size(Storz,1);     % Determine the number of stores.

% --- A status check. (Can be removed once confidence is established).
overfull = sum(xvec>Storz(:,3));
undrmpty = sum(xvec<0);
if ((overfull+undrmpty)>0)
   fprintf('ERROR trapped in calc_Powers_xc \n');
   for iSto=1:NSto
       fprintf('Store #%2d has level %9.4f (GWh) vs capacity %9.4f (GWh)\n',...
              iSto,xvec(iSto),Storz(iSto,3));
   end
   fprintf('\n\n  Please break out here: '); pause
end



% --- Now run the major WHILE loop. ---
while (mrg_vls_ct(jdx_c) > mrg_vls_dt(jdx_d))  % If this is true ... XC!
   % --- Determine what limits the charging side. ---
   hr_Ec = (Storz(jdx_c,3)-xvcz(jdx_c))/Storz(jdx_c,4); % Energy "Headroom"
   hr_Pc = Storz(jdx_c,1) - powerz(jdx_c); % Some P possibly already used
   pt_c = min([ hr_Ec, hr_Pc ]);     % The limit for charging
   pt_c = max([ pt_c, 0.0 ]);        % We do not allow a negative limit! 
   % --- Determine what limits the discharging side. ---
   hr_Ed = xvcz(jdx_d);                                 % Energy "Headroom"
   hr_Pd = Storz(jdx_d,2) + powerz(jdx_d); % Some P possibly already used
   pt_d = min([ hr_Ed, hr_Pd ]);     % The limit for discharging
   pt_d = max([ pt_d, 0.0 ]);        % We do not allow a negative limit! 
   % --- Now decide whether charging or discharging presents the limit.
   if (pt_c < pt_d)                  % The charging side is the limit.
      pt = pt_c;                     % Set the XC power to pt_c
      mrg_vls_ct(jdx_c) = 0;         % This no longer favourable for chrgng
      idx_c = min([(idx_c+1), NSto]);% Index along charging side.
   else                              % The discharging side is the limit.
      pt = pt_d;                     % Set the XC power to pt_d
      mrg_vls_dt(jdx_d) = xbig;      % This no longer favourable for dschrg
      idx_d = min([(idx_d+1), NSto]);% Index along discharging side.
   end
   % --- Finally make the adjustments. ---
   xvcz(jdx_c)      = xvcz(jdx_c) + pt*Storz(jdx_c,4);% Incrmnt chrgng enrg
   xvcz(jdx_d)      = xvcz(jdx_d) - pt;               % Decrmnt dschrg enrg
   powerz(jdx_c)    = powerz(jdx_c) + pt;             % Incrmnt chrgng powr
   powerz(jdx_d)    = powerz(jdx_d) - pt;             % Decrmnt dschrg powr
   powers_xc(jdx_c) = powers_xc(jdx_c) + pt;          % Incrmnt chrgng powr
   powers_xc(jdx_d) = powers_xc(jdx_d) - pt;          % Decrmnt dschrg powr

   jdx_c = prio_c(idx_c);            % Identify next most eligible (chrgng)
   jdx_d = prio_d(idx_d);            % Identify next most eligible (dschrg)

end

end
