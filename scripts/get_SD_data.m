function [Supply, Demand] = get_SD_data( iopt );
% --- get_SD_data ---
% This function loads up two column vectors ... <Supply> and <Demand>. 
% <Supply> is scaled to have exactly the same sum as <Demand>.
% Different data may be selected by using different values of the input 
% argument, <iopt>. At present, only iopt=1 is supported.
% 
% iopt = 1:
%   The data held in "TimeSeries_SD" is the same data that was used by 
%   Prof. Sir Chris Llewellyn Smith for the Royal Society report.
%   The time units here are hours and the power units are GW. 
%   <Supply> is hourly supply data for 37 years (324360 hours)
%   <Demand> is hourly demand data for 37 years (324360 hours)
%
%  [Supply, Demand] = get_SD_data( iopt );
% 
% -------------------------------------------------------------------------

if (iopt==1)
   tic;
   load TimeSeries_SD 
   timtakn = toc;
   fprintf('\n\n Time-series data loaded after %7.2f (s) \n',timtakn);
else
   fprintf(' Invalid value of <iopt> within get_SD_data : \n');
   fprintf(' Please break out here. \n');  pause
end

nhrs_S = size(Supply,1);
nhrs_D = size(Demand,1);
if (abs(nhrs_S-nhrs_D)>0)
   fprintf(' ERROR detected in input timeseries data within MAIN: ');
   fprintf(' The vector of Demand data has length %9d \n',nhrs_D);
   fprintf(' The vector of Supply data has length %9d \n',nhrs_S);
   fprintf(' Please break out here : ');  pause;
else
   sum_dmnd = sum(Demand);
   fprintf(' The sum of all entries in <Demand> is %12.9g \n',sum_dmnd);
   sum_sppl = sum(Supply);
   fprintf(' The sum of all entries in <Supply> is %12.9g \n',sum_sppl);
end

end