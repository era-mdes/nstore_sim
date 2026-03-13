function [SysCost,Cost_p_MWh,StoCostMat]  = ... 
        calc_cost( Storz, CostElems, Supp_Fac, Del_Fill, idisp)
% --- calc_cost ---
% This function computes the NPV system cost as the sum of contributions 
% from individual storage costs and generation costs.
% Note that array <Storz> has power/energy units of GW/GWh respectively
% while <StoCosts1> uses power/energy units of kW/kWh respectively
% Storz     .. An array with 1 row per store.
%              Entries 1-3 of row are i/p power, o/p power & storage cap
%              The subsequent entries do not matter for present purposes.
% CostElems .. A struct containing 4 parts (see the code below)
% Supp_Fac  .. The multiplier applied to normalised supply
% Del_Fill  .. The reduction in fill levels for each store.
% idisp     .. A flag indicating whether printed output is required. 
%              (Defaults to 0).
%
% [SysCost,Cost_p_MWh,StoCostMat]  = ... 
%       calc_cost( Storz, CostElems, Supp_Fac, Del_Fill, idisp)
%
% -------------------------------------------------------------------------

if (nargin<5)
   idisp=0;
end

% --- Provide shortened names. 
StoCosts = CostElems.StoCosts;    % Cost elements for the stores
RE_unit  = CostElems.RE_unit;     % NPV of 1 unit of normalised supply
RE_dvlf  = CostElems.RE_dvlf;     % Devaluation factor for RE
totdmnd  = CostElems.totdmnd;     % Total energy consumed.

% --- Now calculate total costs. ---
StoCostMat = Storz(:,1:4)*0.0;    % Initialise the storage costs matrix
StoCostMat(:,1:3) = (Storz(:,1:3).*StoCosts(:,1:3))*1E6;  % Asset costs
StoCostMat(:,4)   = (Del_Fill.*StoCosts(:,4))*1E3;    % Deficit costs
SysCost    = sum(sum(StoCostMat)) + RE_unit*Supp_Fac; % System Cost
Cost_p_MWh = (SysCost/(1E3*totdmnd*RE_dvlf));

if (idisp==1)
   fprintf('\n Storage cost components (NPV) listed here \n');
   fprintf(' |---------+-------------+----------------+------------|\n');
   fprintf(' | Store # |  Element    |   Value        | Cost (£bn) |\n');
   fprintf(' |---------+-------------+----------------+------------|\n');
   NSto = size(Storz,1);
   for iSto=1:NSto
      % --- Output the input power and associated cost. ---
      fprintf(' |  %5d  | IP Power    | %8.2f (GW)  | %8.2f   |\n',...
          iSto,Storz(iSto,1),StoCostMat(iSto,1)/1E9);
      % --- Output the output power and associated cost. ---
      fprintf(' |  %5d  | OP Power    | %8.2f (GW)  | %8.2f   |\n',...
          iSto,Storz(iSto,2),StoCostMat(iSto,2)/1E9);
      % --- Output the storage capacity and associated cost. ---
      if (Storz(iSto,3)>1E3)   % Check large enough to warrant (TWh)
      fprintf(' |  %5d  | Energy Cap. | %8.2f (TWh) | %8.2f   |\n',...
          iSto,Storz(iSto,3)/1E3,StoCostMat(iSto,3)/1E9);
      else                          % Too small to warrant (TWh). Use (GWh)
      fprintf(' |  %5d  | Energy Cap. | %8.2f (GWh) | %8.2f   |\n',...
          iSto,Storz(iSto,3),StoCostMat(iSto,3)/1E9);
      end
      % --- Output the reduction in stored energy and associated cost. ---
      if (abs(Del_Fill(iSto))>1E3)  % Check large enough to warrant (TWh)
      fprintf(' |  %5d  | Enrgy Dfct. | %8.2f (TWh) | %8.2f   |\n',...
          iSto,Del_Fill(iSto)/1E3,StoCostMat(iSto,4)/1E9);
      else                          % Too small to warrant (TWh). Use (GWh)
      fprintf(' |  %5d  | Enrgy Dfct. | %8.2f (GWh) | %8.2f   |\n',...
          iSto,Del_Fill(iSto),StoCostMat(iSto,4)/1E9);
      end
   fprintf(' |---------+-------------+----------------+------------|\n');
   end
   fprintf('\n Generation costs given now \n');
   fprintf(' |-----------------------+----------------+------------|\n');
   fprintf(' |    Element            |   Value        | Cost (£bn) |\n');
   fprintf(' |-----------------------+----------------+------------|\n');
   fprintf(' | Genn. to meet demand  | %8.2f (TWh) | %8.2f   |\n',...
          totdmnd/1E3,RE_unit/1E9);
   tx = (Supp_Fac-1);
   fprintf(' | Losses & Curtailment  | %8.2f (TWh) | %8.2f   |\n',...
          totdmnd*tx/1E3,RE_unit*tx/1E9);
   fprintf(' |-----------------------+----------------+------------|\n');
   fprintf('\n\n Total system NPV cost here       = %8.3f (£bn) \n', ...
            SysCost/1E9);
   fprintf(' Equivalent constant cost per MWh = %8.3f (£/MWh) \n', ... 
           Cost_p_MWh);
end

end
