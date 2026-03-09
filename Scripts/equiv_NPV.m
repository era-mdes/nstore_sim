function eq_NPV = equiv_NPV( nperio, dscnt_rate_pc )
% --- equiv_NPV---
% This function calculates the NPV of unit spend paid at the END of each
% one of <nperio> periods.
% nperio  ... The number of periods
% dscnt_rate_pc ... The discount rate as a percentage - per period.
% (The value of money one period later is  100/(100+dscnt_rate_pc))
% ----------------------------------------------------------------------

xfac  = 100/(100+dscnt_rate_pc); % Value reduces by this factor each period
summn = 0.0; valu = 1.0*xfac;    % Initialse quantities.
for iperio=1:nperio              % Step through all periods
   summn = summn+valu;           % Increment the NPV
   valu  = valu*xfac;            % Reduce the value.
end
eq_NPV = summn;
% --- This is the same number as one can get from the formula
%                V = S*(r-r^(n+1))/(1-r) 
%      and r = 100/(100+dscnt_rate_pc)

end