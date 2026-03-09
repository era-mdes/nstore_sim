function powers = calc_powrs_c(Pnet, xvec, Storz)
% --- calc_powrs_c ---
% This function distributes charging duty among the various stores.
% The priority of these stores has been set already (externally)
% so the first store takes as much as possible, then the second store takes
% as much as possible etc. etc.. Pnet is positive here.
% Normally, sum(powers) is identical to Pnet but it may be less if
% every one of the stores has hit a limit on how much power it can accept.
%
%    powers = calc_powrs_c(Pnet, xvec, Storz)
%
% -------------------------------------------------------------------------

if (Pnet<0)
   fprintf(' ERROR trapped in <calc_powers_c> \n');
   fprintf(' Value of <Pnet> should be positive ... %12.6g \n',Pnet);
   disp('Please break out here:');  pause;
end

P_rem  = Pnet;          % Initialise the power remaining to be spread
nsto   = size(xvec,1);  % Count how many stores. 
powers = zeros(nsto,1); % Initialise the vector of powers.
isto   = 1;             % Initialise the store index.
while (P_rem>0)
   % --- Set the power that goes into the store ---
   hr  = (Storz(isto,3)-xvec(isto))/Storz(isto,4);  % Remaining "headroom"
   pt  = min([ Storz(isto,1), hr, P_rem ]);         % The limit for #isto
   powers(isto) = pt;   % Record how much power into store #isto
   P_rem = P_rem - pt;  % Decrement the quantity P_rem

   if (isto==nsto)
      P_rem = 0;        % Signal that the while loop is finished.
   else
      isto = isto+1;    % Increment the store index.
   end
end

end
