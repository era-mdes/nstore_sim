function value = NSSm_fun( param );
% --- NSSm_fun ---
% This function converts a given parameter into a number between 0 and 1
% using an "arctan" approach. This is used to ensure that whatever value
% an optimiser chooses to explore for a paramter, we will always get a
% corresponding "value" in a finite range.
% ------------------------------------------------------------------------

value = 0.5 + atan( param )/pi;

end