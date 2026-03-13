function param = NSSm_fun_inv( value );
% --- NSSm_fun_inv ---
% This function is the inverse function of <NSSm_fun>.
% <NSSm_fun> maps a parameter value onto a physical value
% <NSSm_fun_inv> maps a physical value back onto a parameter value
% Both use an "arctan" approach. This ensures that whatever value
% an optimiser chooses to explore for a "parameter", we will always get a
% corresponding "value" in a finite range.
% There is protection here against value coming in outside interval [0,1]
% ------------------------------------------------------------------------

% value = 0.5 + atan( param )/pi;
valu  = min([value, (1-2*eps)]);        % Cap <valu> at <=(1-2*eps)
valu  = max([valu, (2*eps)]);           % Cap <valu> at >=(2*eps)
param = tan((valu-0.5)*pi);

end