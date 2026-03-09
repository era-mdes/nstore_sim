function powers = calc_powrs_d(Pnet,xvec,Storz);
% --- calc_powrs_d ---
% This function distributes discharging duty among the various stores.
% The priority of these stores has been set already (externally)
% so the first store discharges as much as possible, then the second store 
% discharges as much as possible etc. etc.. Pnet is negative here.
% Normally, sum(powers) is identical to Pnet but it may be less negative if
% every one of the stores has hit a limit on how much power it can dischrg.
% 
%      powers = calc_powrs_d(Pnet, xvec, Storz);
% 
% -------------------------------------------------------------------------

if (Pnet>0)
   fprintf(' ERROR trapped in <calc_powers_d> \n');
   fprintf(' Value of <Pnet> should be negative ... %12.6g \n',Pnet);
   disp('Please break out here:');  pause;
end

Prem   = -Pnet;         % Initialise the power remaining to be spread
nsto   = size(xvec,1);  % Count how many stores. 
powers = zeros(nsto,1); % Initialise the vector of powers.
isto   = 1;             % Initialise the store index.
while (Prem>0)
   % --- Set the power that can be withdrawn from the store ---
   pt = min([ Storz(isto,2), xvec(isto), Prem ]);    % The limit for #isto
   powers(isto) = 0-pt; % Record how much power into store #isto
   Prem = Prem - pt;    % Decrement the quantity Prem

   if (isto==nsto)
      Prem = 0;         % Signal that the while loop is finished.
   else
      isto = isto+1;    % Increment the store index.
   end
end

end
