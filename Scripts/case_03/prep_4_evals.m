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
  ParmVec0 = [log((Storz(1,1)+Storz(1,2)/1.4)/2);  % From (1,1) & (1,2)
              log(Storz(1,3)) ;
              log(Storz(2,1)) ;
              log(Storz(2,2)) ;
              log(Storz(2,3)) ;
              log(Storz(3,1)) ;
              log(Storz(3,2)) ;
              log(Storz(3,3)) ];
else             % Set up the entries of ParmVec0 at a "good" start.
   ParmVec0 = [ log(24.10) ; 
                log(1350) ;
                log( 7.40) ;
                log( 7.10) ;
                log(840.0) ;  
                log(48.50) ;
                log(70.00) ;
                log(45420) ];  
   % --- I am trying a "safe combination" first. 
   ParmVec0 = [ log(40.10) ; 
                log(2350) ;
                log(27.40) ;
                log(27.10) ;
                log(2840.0) ;  
                log(68.50) ;
                log(90.00) ;
                log(85420) ];  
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