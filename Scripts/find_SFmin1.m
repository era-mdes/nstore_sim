function [xbest, xspan, X_arr, Y_arr, D_arr] = ... 
        find_SFmin1(Supply_CA, Demand_CA, Storz, NSSm_opts)
% --- find_SFmin1 ---
% This function is a slave to <find_SFmin>. 
% This generates x-y data where the "x" values represent supply factors for
% which the minimum slack at any one hour interval ie either acceptable 
% or barely-acceptable. The "y" data finds margin of acceptability (GWh).
% The "x" data is stored in <X_arr> and "y" data is stored in <Y_arr>.
% For each value of "x" here, there are also N values of "d" 
% (one for each store) which represent the reductions in fill levels.
% These data are held in D_arr. 
% <xbest> is an estimate of the crossing-point. 
% <xspan> is the breadth of the uncertainty (including + and -)
%
% [xbest, xspan, X_arr, Y_arr, D_arr] = ... 
%       find_SFmin1(Supply_CA, Demand_CA, Storz, NSSm_opts)
% -------------------------------------------------------------------------

% --- Create the arrays for x-y data. ---
NSto  = size(Storz,1);
X_arr = zeros(35,1);         % Array for over-genn. factors
Y_arr = zeros(35,1);         % Array for unacceptability values
D_arr = zeros(35,NSto);      % Array for store fill deficits
idx   = 0;                   % Indicate that no data is "in" yet.
sf_est = NSSm_opts.sf_est;   % Give a shortened name
sf_scl = NSSm_opts.sf_scl;   % Give a shortened name

% --- Evaluate supplied scaling and grab "first point". ---
supply_fctr = sf_est;        % The search starts here.
Supply_CA1 = scale_CA(Supply_CA, supply_fctr);  % Scaled-up supply.
[Xmat, Pmat, Lmat, Dmat, Uvec, Cvec, Svec] = ... 
                     NStore_sim(Supply_CA1, Demand_CA, Storz, NSSm_opts);
ttt        = min(Svec)-NSSm_opts.Accp_SLK;     % This is acceptability
ddd        = Storz(:,3).*Storz(:,8) - (Xmat(end,:)).';
idx = idx+1;                 % Increment the count
X_arr(idx)  = supply_fctr;   % Store one over-genn. factor
Y_arr(idx)  = ttt;           % Store the corresponding unacceptability
D_arr(idx,:)= ddd.';         % Store the corresponding fill deficits
% --- Output a string that will be over-written. ---
fprintf('<find_SFmin1>: Pt # %2d .. (%9.5f,%9.5f)\n', ... 
        idx,X_arr(idx),Y_arr(idx));

% --- Decide whether first point was acceptable or unacceptable
if (ttt > 0)                 % The first point was ACCEPTABLE
   isign = -1;               % We are looking for a negative (UNACCEPTABLE)
   scalx = 1/sf_scl;         % Set scaling for DECREASING
else                         % The first point was UNACCEPTABLE
   isign =  1;               % We are looking for a positive (ACCEPTABLE)
   scalx = sf_scl;           % Set scaling for INCREASING
end

% --- Now find the next point on the opposite side of (UN)ACCEPTABLE.
%     (Retain all of the data that we acquire anyway).
igo=1;
while (igo==1)
   supply_fctr = supply_fctr*scalx;    % Budge-along the supply factor
   Supply_CA1 = scale_CA(Supply_CA, supply_fctr);  % Scaled-up supply.
   [Xmat, Pmat, Lmat, Dmat, Uvec, Cvec, Svec] = ... 
                  NStore_sim(Supply_CA1, Demand_CA, Storz, NSSm_opts);
   ttt = min(Svec)-NSSm_opts.Accp_SLK; % This is acceptability
   ddd = Storz(:,3).*Storz(:,8) - (Xmat(end,:)).';
%   fprintf('<find_SFmin1>: Searching .. (%9.5f,%9.5f,%9.5f)\n', ... 
%         supply_fctr,ttt,scalx);
   if ((ttt*isign)>=0)                 % Now we are satisfied
      igo=0;                           % Signal the end of the while loop.
      fprintf('<find_SFmin1>: Pt # %2d .. (%9.5f,%9.5f)\n', ... 
              idx,X_arr(idx),Y_arr(idx)); % Output the revised point #1
      idx = idx+1;                     % Increment the index
      X_arr(idx) = supply_fctr;        % Record the point (x)
      Y_arr(idx) = ttt;                % Record the point (y)
      D_arr(idx,:)= ddd.';             % Store corresponding fill deficits
      fprintf('<find_SFmin1>: Pt # %2d .. (%9.5f,%9.5f)\n', ... 
              idx,X_arr(idx),Y_arr(idx)); % Output the discovered point #2
   else                                % We are not satisfied yet!
      X_arr(idx) = supply_fctr;        % Update point #1 (x)
      Y_arr(idx) = ttt;                % Update point #1 (y)
      D_arr(idx,:)= ddd.';             % Store corresponding fill deficits
      if (isign>0)
         fprintf('<find_SFmin1>: Seeking-up   .. (%9.5f,%9.5f)\n', ... 
                 supply_fctr,ttt);
      else
         fprintf('<find_SFmin1>: Seeking-down .. (%9.5f,%9.5f)\n', ... 
                 supply_fctr,ttt);
      end
   end
   if (supply_fctr>NSSm_opts.sf_max)   % This has gone outside range.
      fprintf(' <find_SFmin1>:: Supply factor outside acceptable range\n')
      xbest = NSSm_opts.sf_max;        % Set xbest equal to the max. 
      xspan = 0.0;                     % Set the span to 0.
      X_arr = [X_arr(1); xbest];       % Provide a dummy version of array
      Y_arr = [Y_arr(1); ttt];         % Provide a dummy version of array
      D_arr = [D_arr(1,:); ddd.'];     % Provide a dummy version of array
      return;                          % Return from this function.
   end
end

% --- Arrange the points into order prior to interval-halving. --- 
if (X_arr(1) > X_arr(2))               % Check if we need to swap.
   sss      = X_arr(1);                % Store X1
   X_arr(1) = X_arr(2);                % Copy X2 into X1
   X_arr(2) = sss;                     % Copy (record of) X1 into X2
   rrr      = Y_arr(1);                % Store Y1
   Y_arr(1) = Y_arr(2);                % Copy Y2 into Y1
   Y_arr(2) = rrr;                     % Copy (record of) Y1 into Y2
   DDD        = D_arr(1,:);            % Store D1
   D_arr(1,:) = D_arr(2,:);            % Copy D2 into D2
   D_arr(2,:) = DDD;                   % Copy (record of) D1 into D2
end

% --- Now run <Num_IHIt> iterations of interval-bisection.
xa = X_arr(1); 
ya = Y_arr(1);
xc = X_arr(2);
yc = Y_arr(2);
for iter=1:NSSm_opts.Num_IHIt
   xb = (xa+xc)/2;
   Supply_CA1 = scale_CA(Supply_CA, xb);    % Scaled-up supply.
   [Xmat, Pmat, Lmat, Dmat, Uvec, Cvec, Svec] = ... 
                  NStore_sim(Supply_CA1, Demand_CA, Storz, NSSm_opts);
   ttt = min(Svec)-NSSm_opts.Accp_SLK; % This is acceptability.
   ddd = Storz(:,3).*Storz(:,8) - (Xmat(end,:)).';
   idx = idx+1;                     % Increment the index
   X_arr(idx) = xb;                 % Record the point (x)
   Y_arr(idx) = ttt;                % Record the point (y)
   D_arr(idx,:)= ddd.';             % Store corresponding fill deficits
   yb  = ttt;                       % Now decide which end to pull in
   fprintf('<find_SFmin1>: Pt # %2d .. (%9.5f,%9.5f)\n', ... 
           idx,X_arr(idx),Y_arr(idx));
   if (yb<0)                        % Pull in the LHS
      xa = xb;
      ya = yb;
   else                             % Pull in the RHS.
      xc = xb;
      yc = yb;
   end
end


% --- Reduce the array sizes to exclude void points. 
X_arr = X_arr(1:idx);
Y_arr = Y_arr(1:idx);
D_arr = D_arr(1:idx,:);

xbest = (xa+xc)/2;                  % Best estimate of the root. 
xspan = (xc-xa);                    % The span of uncertainty

end