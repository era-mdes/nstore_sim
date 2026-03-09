% --- see_xc ---
% Visualise the effect of cross-charging! 
% ------------------------------------------------------------------------

clear
load main0_with_XC
umtdm_with = Unmet_dmnd_tots;
sfact_with = Supply_factors;
load main0_wout_XC
umtdm_wout = Unmet_dmnd_tots;
sfact_wout = Supply_factors;

figure( );
% subplot(2,1,1);
plot(sfact_with,umtdm_with,'k');  grid on;  hold on;
plot(sfact_wout,umtdm_wout,'r');  hold off;
axis([1.16 1.28 -1 10])
title('Unmet demand vs over-supply with (k) and without (r) XC');
xlabel('Over-supply factor -> ');

