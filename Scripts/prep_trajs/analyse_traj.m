% --- analyse_traj ---
% This script analyses the trajectories of supply and demand.
% It picks out the first "N" harmonics of each one.
% ------------------------------------------------------------------------

if (exist('TimeSeries_SD.mat','file')>0)
   fprintf(' Found <TimeSeries_SD.mat> in this folder. Loading this. \n');
   load TimeSeries_SD.mat              % Load the data
   is_good = 1;                        % Confirm that we have data.
elseif (exist('..\TimeSeries_SD.mat','file')>0)
   fprintf(' Found <TimeSeries_SD.mat> in <\..>. Loading this. \n');
   cd ..;                              % Jump up one folder level
   load TimeSeries_SD.mat              % Load the data
   cd prep_trajs                       % Jump back down 
   is_good = 1;                        % Confirm that we have data.
else
   fprintf(' File <TimeSeries_SD.mat> not found. \n');
   is_good = 0;                        % Confirm that we have data.
end

if (is_good)
   nhrs = size(Demand,1);
   fprintf(' The number of hours in the demand signal is %d \n',nhrs);
   nyrs = round(nhrs/8766);
   fprintf(' The number of years in the demand signal is %d \n',nyrs);
   nharm = input(' How many harmonics to analyse (not including 0)? ');
   indx  = (1:nhrs).';                 % A set of hour numbers.
   anglz = (indx-0.5)*2*pi/nhrs;       % A set of angles.
   Fourier_Data_D = zeros(nharm+1,3);  % Array for demand
   Fourier_Data_D(1,:) = [1 0 1]*mean(Demand);   % Write in 0th harmonic 
   Fourier_Data_S = zeros(nharm+1,3);  % Array for supply
   Fourier_Data_S(1,:) = [1 0 1]*mean(Supply);   % Write in 0th harmonic 
   for iharm=1:nharm
      cs_vec = cos(anglz*iharm);
      sn_vec = sin(anglz*iharm);
      coeff_c = (cs_vec.'*Demand)/(cs_vec.'*cs_vec);
      coeff_s = (sn_vec.'*Demand)/(sn_vec.'*sn_vec);
      coeff_m = sqrt( coeff_c^2 + coeff_s^2 );
      Fourier_Data_D(iharm+1,:) = [ coeff_c  coeff_s  coeff_m ];
      coeff_c = (cs_vec.'*Supply)/(cs_vec.'*cs_vec);
      coeff_s = (sn_vec.'*Supply)/(sn_vec.'*sn_vec);
      coeff_m = sqrt( coeff_c^2 + coeff_s^2 );
      Fourier_Data_S(iharm+1,:) = [ coeff_c  coeff_s  coeff_m ];
   end
end

Magnitudes = [ (0:nharm).'  Fourier_Data_D(:,3) Fourier_Data_S(:,3) ]

