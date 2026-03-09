function ParmVec0 = prep_4_evals( Storz );
% --- prep_4_evals ---
% This function does two things:
% (a) It initialises a vector of parameters for evaluation and 
% (b) It initialises a set of arrays updated each evaluation.
% We allow for 10000 possible function evaluations.
% (Memory is cheap and this avoids re-allocating large arrays).
% If "Storz" is provided, it might use that to provide values in place
% of the default starting vector. However, usually, it will not take any 
% account of the array Storz.
%
% This function is specific to particular cases. 
%
% ParmVec0 = prep_4_evals( Storz );
% 
% ------------------------------------------------------------------------

if (nargin>0)   % Set up the entries based on the array Storz.
  eta_2  = Storz(2,4);              % Give a name to RTE for store 2
  ParmVec0 = [log(Storz(1,1)) ;       % Input power for store #1
              log(Storz(1,2)) ;       % Output power for store #1
              log(Storz(1,3)) ;       % Storage capacity for store #1
              log(Storz(2,2)) ;       % Output power for store #2
              tan(pi*(eta_2-0.5)) ];% Roundtrip efficiency for store #1
else             % Set up the entries of ParmVec0 at a "good" start.
   eta_2  = 0.09560;
   ParmVec0 = [ log(77.00) ;
                log(66.00) ;
                log(50500) ;  
                log(26.00) ;
                tan(pi*(eta_2-0.5)) ];  
end


evno = 0;                      % Initialise the evalutation number;
npar = size(ParmVec0,1);       % How many parameters;
ParmVecx = zeros(10000,npar);  % Record all different parameter vecs
Supp_Facx= zeros(10000,1);     % Record all over-genn. factors.
CostRecs = zeros(10000,1);     % Record all cost values computed.
TimsTakn = zeros(10000,1);     % Record all times taken
tt       = clock();            % What time is it?
TimeSecs = tt(3)*(24*3600)+tt(4)*3600+tt(5)*60+tt(6);
save -mat NStoSim_reco.mat evno CostRecs ParmVecx Supp_Facx TimsTakn TimeSecs

end