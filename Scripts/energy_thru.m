function [InE,OutE,Del_Fill, Xmat,Pmat,Lmat,Dmat, Uvec,Cvec,Svec] = ... 
       energy_thru( Supply_CA, Demand_CA, Storz, NSSm_opts)
% --- energy_thru ---
% This function examines a specific case to determine what amount of
% energy has gone into each store and how much has come out.
% Supply_CA   : Cell array for the supply information
% Demand_CA   : Cell array for the demand information
% Storz       : Array describing attributes of the stores
% NSsm_opts   : Struct containing different scalars defining options
% 
% InE         : Total energy values input to each of N stores
% OutE        : Total electrical energy values output from each of N stores
% Del_Fill    : Reductions in fill levels (GWh) for each of N stores
% Xmat        : Matrix of fill states of stores
% Pmat        : Matrix of powers for each store
% Lmat        : Matrix of input losses for each store
% Dmat        : Matrix of self-discharge losses for each store
% Uvec        : Vector of unmet demand values
% Cvec        : Vector of curtailment values
% Svec        : Vector of slack values
%
% [InE, OutE, Del_Fill, Xmat, Pmat, Lmat, Dmat, Uvec, Cvec, Svec] = ... 
%             energy_thru(Supply_CA,Demand_CA,Storz,NSSm_Opt)
%
% ----------------------------------------------------------------------

[Xmat, Pmat, Lmat, Dmat, Uvec, Cvec, Svec] = ... 
                     NStore_sim(Supply_CA, Demand_CA, Storz, NSSm_opts);
                 
% --- Now determine the input and output energies for each store. ---
NSto = size(Storz,1);             % Determine how many stores.
InE  = zeros(NSto,1);             % Initialise array for Input energies.
OutE = zeros(NSto,1);             % Initialise array for Output energies.
for iSto=1:NSto                   % Step through the stores
   Pvec = Pmat(:,iSto);           % Extract power vector for store <iSto>
   PPos = Pvec>0;                 % Flag when power is positive (input)
   PNeg = Pvec<0;                 % Flag when power is negative (output)
   InE(iSto)   = sum(PPos.*Pvec);   % Sum up the input energy packets
   OutE(iSto)  = 0-sum(PNeg.*Pvec); % Sum up the output energy packets
end
Del_Fill = (Storz(:,3).*Storz(:,8))-(Xmat(end,:)).';

end