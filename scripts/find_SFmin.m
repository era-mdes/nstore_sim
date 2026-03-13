function [Supp_Factor, Del_Fill, X_arr, Y_arr, X_arrX, Y_arrX]  = ... 
        find_SFmin(Supply_CA, Demand_CA, Storz, NSSm_opts)
% --- find_SFmin ---
% This function finds a "representative" value of over-supply
% that EITHER ... 
% (a) meets demand except for     NSSm_opts.Accp_UMD (GWh). ... OR ...
% (b) meets demand with min slack NSSm_opts.Accp_SLK (GWh) at each hour.
% ... depending on NSSm_opts.Accp_CRT = 0 or 1 respectively. 
% Whichever we choose, there is some "bumpiness" that in the function
% whose roots we seek. For that reason, the approach taken here is
% to find a set of points close to the solution, fit a curve through those
% points and then solve for the root of that curve.
% 
% In addition to finding the minimum over-generation factor, this function
% also returns ... 
% Del_Fill  :  Vector indicating reduction in stored energy 4 each store
% X_arr     :  Vector of over-generation factors trialled
% Y_arr     :  Vector of corresponding values of "the function"
% X_arrX    :  A larger (100-) vector of values showing the polynomial
% Y_arrX    :  A larger (100-) vector of values showing the polynomial
%
% [Supp_Factor, Del_Fill, X_arr, Y_arr, X_arrX, Y_arrX] = ... 
%        find_SFmin(Supply_CA, Demand_CA, Storz, NSSm_opts)
% 
% -------------------------------------------------------------------------

% --- Decide which way to go ... unmet demand (0) or minimum slack (1)
if (NSSm_opts.Accp_CRT==0)  % Use <find_SFmin0>
   [xbest, xspan, X_arr, Y_arr, D_arr] = ... 
        find_SFmin0(Supply_CA, Demand_CA, Storz, NSSm_opts);
   fprintf('<find_SFmin> has completed search type #0 \n');
else                        % Use <find_SFmin1>
   [xbest, xspan, X_arr, Y_arr, D_arr] = ... 
        find_SFmin1(Supply_CA, Demand_CA, Storz, NSSm_opts);
   fprintf('<find_SFmin> has completed search type #1 \n');
end

if (xbest>=NSSm_opts.sf_max)      % The over-generation factor is capped
   fprintf('<find_SFmin>: over genn. factor is capped at %7.3f\n',xbest);
   Supp_Factor = xbest;           % Set this value
   X_arrX = X_arr;                % Assign dummy value to X_arrX
   Y_arrX = Y_arr;                % Assign dummy value to Y_arrX
   Del_Fill = Storz(:,3).*Storz(:,8);  % Assign dummy value to Del_Fill
   return;                        % Don't proceed with polynomial fitting. 
end

% --- Set up the weighting vector accounting for distance from best soln.
tx    = abs(X_arr-xbest)+xspan*0.2;    % Temporary array for immed. use
W_arr = ((xspan+X_arr*0.0)./tx);       % The weighting array.

% --- Now fit a polynomial to the available data points. ---
xmax = max(X_arr);                     % Find upper limit of X_arr
xmin = min(X_arr);                     % Find lower limit of X_arr
Z_arr = 2*(X_arr-xmin)/(xmax-xmin) - 1;   % Shift "x-array" to zero centre
zbest = 2*(xbest-xmin)/(xmax-xmin) - 1;   % Shift "xbest" accordingly.
Amat = [ Z_arr.^3 Z_arr.^2 Z_arr (Z_arr*0+1) ];
Bmat = (W_arr*ones(1,4)).*Amat;         % Prepare to find coefficients
coeffs = Bmat\(W_arr.*Y_arr);           % Find the polynomial coefficients.
ruuts    = roots(coeffs);               % Discover all roots
irlrts   = find(abs(imag(ruuts))==0);   % Which ones are real roots ?
rl_ruuts = ruuts(irlrts);               % These are the real roots.
validrut = (rl_ruuts>-1).*(rl_ruuts<1); % Identify which roots are valid.
rl_ruuts1= rl_ruuts(find(validrut==1)); % Pick out the real roots.
dstiruut = abs(rl_ruuts1-zbest);        % Find distances from zbest.
[~,isrt] = sort(dstiruut);              % Sort for minimum distance
zt       = rl_ruuts1(isrt(1));          % Pick out the good root.

% --- Now compute <Del_Fill> - the reductions in fill level. ---
Del_Fill = [ zt^3  zt^2  zt  1 ]*(Bmat\(W_arr.*D_arr));
Del_Fill = Del_Fill.';                  % Make <Del_Fill> a column vector.

% --- Now compute the remainder of the function outputs. ---
Supp_Factor = xmin + (zt+1)*0.5*(xmax-xmin);
Z_arrX      = (-1:0.01:1).';
AmatX       = [ Z_arrX.^3 Z_arrX.^2 Z_arrX (Z_arrX*0+1) ];
Y_arrX      = AmatX*coeffs;
X_arrX      = xmin + (Z_arrX+1)*0.5*(xmax-xmin);

end