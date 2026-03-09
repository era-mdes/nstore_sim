function [Supply_N,nhrs,nyrs] = prob_intro( Supply_U, Demand );
% --- prob_intro ---
%    This function presents and checks basic facts about the data for the
% arrays <Supply> and <Demand>.
%    It also scales Supply such that it has the same sum as <Demand> 
%
%   [Supply_N, nhrs, nyrs] = prob_intro( Supply_U, Demand );
% ------------------------------------------------------------------------

nhrs_S  = size(Supply_U,1);
nhrs_D  = size(Demand,1);
if (abs(nhrs_S-nhrs_D)>0)
   fprintf(' Error trapped in <prob_intro> ');
   fprintf(' Array <Supply> contains %d entries \n',nhrs_S);
   fprintf(' while array <Demand> contains %d entries \n',nhrs_D);
   fprintf(' Please break out here: ');  pause
   nhrs = 0;
   return;
end

nhrs   = nhrs_S;
nyrs   = round(nhrs/(365.25*24));
nhrs_dscrp = nhrs-nyrs*(365.25*24);
fprintf(' Time-series data for supply & demand has length %d\n',nhrs);
fprintf(' This equates to %d years (discrep. = %d hrs)\n',nyrs,nhrs_dscrp);

if (nhrs_dscrp > 24) 
   fprintf(' Anomaly trapped in <prob_intro> ');
   fprintf(' Record length not close to an integer x (365.25*24) \n');
   fprintf(' To continue, press <RET> ');  pause
end

Sum_S = sum(Supply_U);
Sum_D = sum(Demand);
fprintf(' The sum of entries in array <Supply> provided = %g \n',Sum_S);
fprintf(' The sum of entries in array <Demand> provided = %g \n',Sum_D);

Supply_N = Supply_U;
if (abs(Sum_S - Sum_D) > 1E-6*(Sum_S + Sum_D))
   fprintf(' Scaling the Supply array so that sum matches Demand: \n');
   Supply_N = Supply_U*Sum_D/Sum_S;
end


end