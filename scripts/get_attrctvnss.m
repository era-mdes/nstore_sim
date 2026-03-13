function  values = get_attrctvnss( xt, rtv, stv )
% --- get_attrctvnss ---
% This function ascribes a central marginal value to the energy in
% a store based on the fill-ratio, xt (which may be a vector).
% Parameter vectors rtv and stv control how wide the central region is.
% 
%    value = get_attrctvnss( xt, rtv, stv );
%
% The function has zero slope and unity value for all of xt \in [rtv,stv]
% For xt<rtv, value is given by (1+epsilo)/(epsilo+f(xt)) where f(xt) is a 
% quadratic reaching 1 asymptotically at xt=rtv.
% For xt>stv, there is a quadratic reaching 0 at xt=1 (starting tangentlly
% to the line y=1).
% -------------------------------------------------------------------------

epsilo = 1E-4;                        % This sets the tolerance 
f_xt = 1-((rtv-xt)./(rtv)).^2;        % This is 0 at xt=0 and 1 at xt=rtv
o_xt = xt*0+1;                        % A convenient vector of 1's.
vec1 = (1+epsilo)*o_xt./(o_xt*epsilo + f_xt); % High at xt=0, 1 at xt=rtv
vec3 = 1-((xt-stv)./(o_xt-stv)).^2;   % This is 1 at xt=stv and 0 at xt=1
Amat = [vec1  o_xt  vec3];
flags1 = (xt<rtv);                    % Flag which are in first segment
flags3 = (xt>stv);                    % Flag which are in last segment 
flags2 = o_xt - (flags1+flags3);      % Flag which are in the centre.
flagsA = [ flags1 flags2 flags3 ];    % The collection of all values.

values = (Amat.*flagsA)*[1; 1; 1];    % Here is the vector of values. 


end
