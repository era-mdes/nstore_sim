% --- demo_00 ---
% This demonstrates a basic aspect of [NStore_sim]. 
% 
% <demo_00> simply shows that one single simulation can run and it 
% establishes the minimum over-supply factor to meet all demand for one
% specific case by simply starting at over-supply factor = 1 and increasing
% gradually until all demand is met. 
% -------------------------------------------------------------------------

fprintf(' \n\n <demo_00>: Illustrates use of function <NStore_sim> \n\n');
path(path,'..');               % Add the folder above into the path search

% --- Call <prep_demo> to set up some data for us to use. ---
prep_demo;
fprintf('\n\n <demo_prep> has prepared a case of 3 stores ... \n');
fprintf('(1)                   WindTP                         \n');
fprintf('(2)       Compressed Air Energy Storage              \n');
fprintf('(3)     Electricity->Hydrogen->Electricity           \n');
fprintf('\n\n\n');

% --- Prepare the figure window.
H1 = figure(1); 
set(H1,'position',[20 50 800 400]);  pause(0.02);  % Reposition figure
oldtime = clock;              % Store the time at the start of this.

% --- Now explore a range of over-generation factors. 
Supply_factors  = (1:0.005:1.5).';  % Array of supply factors to explore.
min_x = min(Supply_factors);      % Store the minimum value of "x"
max_x = max(Supply_factors);      % Store the maximum value of "x"
nsf = max(size(Supply_factors));  % How many entries in this array
Unmet_dmnd_tots = zeros(nsf,1);   % Array for sums of unmet demand
Curtailmnt_tots = zeros(nsf,1);   % Array for sums of curtailment
Slack_reco      = zeros(nsf,1);   % Array for minimum slack
Times_takn      = zeros(nsf,1);   % Array for recording computation times
Times   = (1:nhrs).';             % Assemble a vector of times. 
fprintf('\n\n Now run a loop %4d times ... testing ',nsf);
fprintf(' over-genn. factor (x) from %6.3f to %6.3f\n\n',min_x,max_x);

for isf=1:nsf                     % Step through each supply factor.
   tic
   supply_fctr = Supply_factors(isf);              % Pick out supply factor
   Supply_CA1 = scale_CA(Supply_CA, supply_fctr);  % Scaled-up supply.

   % HERE IS THE MAIN COMPUTATION:
   % Xmat is array of fill levels for stores  (1 row per hour at END of hr)
   % Pmat is array of power levels for stores (1 row per hour. Chrging +ve)
   % Dmat ... Matrix of self-dischrg losses for N stores (1 row per hr).
   % Lmat is array of input losses for stores (1 row per hour)
   % Uvec is vector of unmet demand           (1 entry per hour)
   % Cvec is vector of curtailed supply       (1 entry per hour)
   % Svec is vector of remaining slack        (1 entry per hour)
   [Xmat, Pmat, Lmat, Dmat, Uvec, Cvec, Svec] = ... 
         NStore_sim(Supply_CA1, Demand_CA, Storz, NSSm_opts);

   plot(Times, 100*Xmat(:,1)/Storz(1,3),'g');  grid on;  hold on;
   plot(Times, 100*Xmat(:,2)/Storz(2,3),'r');  
   plot(Times, 100*Xmat(:,3)/Storz(3,3),'b');  hold off;
   xlabel(' Time (hours) -> ');
   ylabel(' Fill levels (%) -> ');
   titstr1 = sprintf('WindTP(g), ACAES(r), H2(b) fill levels (%%)');
   titstr2 = sprintf('for x=%8.4f (%%)',supply_fctr*100);
   title([titstr1 titstr2]);
   fprintf('Case #%3d done: (x=%6.4f).',isf,supply_fctr); 
   fprintf(' Unmet dmnd.=%7.3f(TWh),', sum(Uvec/1E3));
   fprintf(' Min. slack=%7.3f(GW)\n', min(Svec)); pause(0.2);

   % --- Now append the newly-acquired data. ---
   Unmet_dmnd_tots(isf) = sum(Uvec);   % Store the unmet demand
   Curtailmnt_tots(isf) = sum(Cvec);   % Store the sum of all curtailment
   Slack_reco(isf)      = min(Svec);   % Store the minimum slack values
   Times_takn(isf)      = toc;         % Store the compute time. 

end
endtime = clock;
tt4=round(endtime(4));
tt5=round(endtime(5));
tt6=round(endtime(6));
timtakn = (tt4-oldtime(4))*3600+(tt5-oldtime(5))*60+(tt6-oldtime(6));
fprintf(' Running the analyses took %7.2f (s) \n', timtakn);
fprintf(' Minimum time for one s.f. was %7.3f (s) \n', min(Times_takn));
fprintf(' Average time for one s.f. was %7.3f (s) \n', mean(Times_takn));
fprintf(' Maximum time for one s.f. was %7.3f (s) \n', max(Times_takn));

save demo_00_data Supply_factors Unmet_dmnd_tots Curtailmnt_tots Slack_reco

% --- Now we load the data again. This makes sense because this next
%     section of the code can be executed separately at any time.
load demo_00_data 

figure(2);
subplot(3,1,1);
plot(Supply_factors,Unmet_dmnd_tots*100/sum(Demand_CA{1}));
grid on;
xlabel(' Over-supply factor -> ');
ylabel(' Unmet demand -> (%) ');
title('Unmet demand vs. over-supply factor ');

subplot(3,1,2);
plot(Supply_factors,Curtailmnt_tots*100/sum(Demand_CA{1}));
grid on;
xlabel(' Over-supply factor -> ');
ylabel(' Unmet demand -> (%) ');
title('Curtailed energy vs. over-supply factor ');

subplot(3,1,3);
plot(Supply_factors,Slack_reco*100/mean(Demand_CA{1}));
grid on;
xlabel(' Over-supply factor -> ');
ylabel(' Minimum slack -> (as % of mean demand) ');
title('Minimum slack vs. over-supply factor ');

