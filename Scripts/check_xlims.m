function iok = check_xlims(ihrs, xvec, xvec_prev, Storz, powers, powers_xc)
% --- check_xlims ---
% This function counts the number of out-of-bound values of xvec.
%
%  iok = check_xlims(ihrs, xvec, xvec_prev, Storz, powers, powers_xc)
% 
% -----------------------------------------------------------------------

tol = 1E-12;                % Use this to avoid catching "rounding" errors
iok = sum(xvec< (0-Storz(:,3)*tol) ) + sum( xvec > (Storz(:,3)*(1+tol)) );

if (iok>0)
  fprintf(' Trapped an out-of-bounds xfill level at hr #%6d \n',ihrs);
  fprintf(' Datafile XS_data.mat contains variables ...')
  fprintf(' xvec xvec_prev Storz powers powers_xc. \n')
  save XS_data xvec xvec_prev Storz powers powers_xc
  fprintf(' Please break out here:');  pause
end


end