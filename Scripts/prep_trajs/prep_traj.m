% --- prep_traj ---
% This script prepares trajectories of supply and demand for use within
% [NStore_sim]. The supply information is based on a simple linear 
% combination of wind and solar generation as drawn from Ninja Renewables
% by Prof. Sir Chris Llewellyn Smith. The user chooses the mix of supply 
% using a single number.
% 
% The demand information used in the Royal Society report was based 
% a 1-year model originally provided by AFRY consultancy summing to 570TWh 
% We do not have permission to share that data so we have generated
% an alternative model. 
% 
% The user an increase the ratio between mid-winter and mid-summer. 
% The user can add some annual variation.
% The user can further add some random hourly "noise". 
% Finally the user can scale the demand to produce whatever average annual 
% consumption is required. 
% ------------------------------------------------------------------------

fprintf('\n\n\nThis is program <prep_traj> \n\n');
fprintf('<prep_traj> prepares suitable trajectories of Supply & Demand\n');


% --- Data was saved in BaseData.mat using the following line.
%    save BaseData Demand0 Wind_N Solr_N;
tic
load BaseData
timtakn = toc;
nhrs = size(Demand0,1);
fprintf(' The number of hours in the record is %8d \n',nhrs);

% --- Step #1. What blend of wind and solar? ---
xwind_pc = input(' What percentage of RE genn. should come from wind : ');
xsolr_pc = 100 - xwind_pc;
Supply_N = (Wind_N*xwind_pc + Solr_N*xsolr_pc)/100;

% --- Step #2. Augmenting winters ---
tvec  = (1:nhrs).';                 % This is a vector of times.
avec0 = (tvec-0.5)*37*(2*pi)/nhrs;  % This is a vector of angles (37 cycls)
cs_vec = cos(avec0);
sn_vec = sin(avec0);
a0     = mean(Demand0);
a1     = (Demand0.'*cs_vec)/(cs_vec.'*cs_vec);  % The coefficient of cos(q)
b1     = (Demand0.'*sn_vec)/(sn_vec.'*sn_vec);  % The coefficient of sin(q)
fprintf('\n The mean value of baseline demand is    = %7.4f (GW)\n',a0);
fprintf(' Coefficient of cos(2*pi*tvec/max(tvec)) = %7.4f (GW)\n',a1);
fprintf(' Coefficient of sin(2*pi*tvec/max(tvec)) = %7.4f (GW)\n',b1);
m1 = sqrt(a1^2 + b1^2);
fprintf(' Magnitude of 1-per-year variation       = %7.4f (GW)',m1);
n1 = m1*100/a0;
fprintf(' = %7.2f (%%)\n',n1);
Vscal = input ('What factor to apply to 1-per-year varn. ? (e.g. 1.4) : ');
Demand1 = Demand0 + (Vscal-1)*a1*cs_vec + (Vscal-1)*b1*sn_vec;
sumD0 = sum(Demand0);
fprintf(' Baseline profile of demand comprises %7.2f (TWh) \n',sumD0/1E3);
sumD1 = sum(Demand1);
fprintf(' Augmented-winter version of demand ..%7.2f (TWh) \n',sumD1/1E3);

% --- Step #3. Randomise the scaling over various years ---
% Here we apply 5 harmonics of fundamental frequency (1/37yrs) as a
% multiplication factor.
fprintf('\n Now we will apply a "window" to the demand data \n');
fprintf(' This "window" is constructed as (1 + (seven harmonics)) \n');
fprintf(' Magnitudes of harmonics are in ratio (19:18:17:16:15:14:13) \n');
fprintf(' Phases of those harmonics are set randomly \n');
hmag_pc = input(' Enter variation magnitude as a percentage (e.g. 14) : ');
hmags = [19; 18; 17; 16; 15; 14; 13];
rseed = input('Enter random number seed : ');
rand('seed',rseed);
phass = 2*pi*rand(7,1);
windw = tvec*0.0;                 % Initialise the "window" 
qvec  = (tvec-0.5)*(2*pi)/nhrs;   % Vector of angles from 0 to (2*pi)
for ih=1:7
   windw = windw + hmags(ih)*cos(qvec*ih+phass(ih));
end
wrnge = max(windw) - min(windw);  % This is the range of values resulting.
windw = 1 + windw*hmag_pc/(100*wrnge);

% --- Plot the window function. 
figure(1); clf;                   % Use the full plot space of figure 1.
plot(tvec/nhrs,windw);  grid on; hold on;
plot(tvec/nhrs,windw*0+max(windw),'k'); 
plot(tvec/nhrs,windw*0+min(windw),'k'); hold off;
xlabel(' Time (hrs) -> ');
ylabel(' The multiplier -> ');
title(' The <Window> function applied to the repeating data ')
Demand2 = Demand1.*windw;

% --- Step #4. Add some random noise
scl_nois  = 1.5;                     % Scale factor for unsmoothed noise.
randm_ns1 = rand(nhrs,1)*scl_nois;   % Half of 1GW
%                                    % Now some smoothed noise (2-averages)
tx        = rand(nhrs,1)*scl_nois;   % Before smoothing.
ty        = (tx(1)+tx(end))/2;
randm_ns2 = [ty; (tx(1:end-1)+tx(2:end))/2];   % Smoothed.
%                                    % Now some smoothed noise (3-averages)
tx        = rand(nhrs,1)*scl_nois;   % Before smoothing.
ty        = (tx(1)+tx(2)+tx(end))/3;
tz        = (tx(1)+tx(end-1)+tx(end))/3;
randm_ns3 = [ty; (tx(1:end-2)+tx(2:end-1)+tx(3:end))/3; tz];   % Smoothed.
Demand3    = Demand2 + randm_ns1 + randm_ns2 + randm_ns3;

% --- Step #4. Next, scale demand to have desired size.
fprintf('\n Now we will scale the demand data suitably \n');
sumD2 = sum(Demand3);
D2pyr_TWh = sumD2/37E3;
mn_TWh_p_yr = input(' Select the desired average demand (TWh/yr) :');
Dscal = mn_TWh_p_yr/D2pyr_TWh;
Demand = Demand3*Dscal;
sumD  = sum(Demand);
fprintf(' The final demand trajectory has %7.2f (TWh/yr) \n',sumD/(37E3));

% --- Step #5.  Now scale Supply to match Demand (i.e. "perfect storage")
Supply = Supply_N*sumD / sum(Supply_N);

% --- Store the data and clear all variables. ---
save TimeSeries_SD Supply Demand
clear                               % Just to prove that we have saved.
load TimeSeries_SD  
nhrs = size(Demand,1);              % Re-establish the number of hours.
tvec  = (1:nhrs).';                 % This is a vector of times.

% --- Now plot the Supply and Demand. ---
figure(2);
subplot(2,1,1);
plot(tvec,Supply); grid on;
title(' Supply (GW) vs time (hrs) ');
xlabel(' Time -> (hrs) ');
ylabel(' Supply (GW) -> ');
subplot(2,1,2);
plot(tvec,Demand); grid on;
title(' Demand (GW) vs time (hrs) ');
xlabel(' Time -> (hrs) ');
ylabel(' Demand (GW) -> ');
