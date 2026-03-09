function Storz_X  = xpand_storz( Storz_O,  Init_Fill, iopt)
% --- xpand_storz ---
% This function expands the initial 7 columns of information present
% within <Storz_O> about the independent stores to become 10 columns.
% The initial 7 columns (in <Storz_O>) comprise:
% 1.  Rated Input Power:        (GW)
% 2.  Rated Output Power:       (GW)
% 3.  Store capacity:           (GWh)
% 4.  Round-trip efficiency:    (   )   NB. Not "percentage"!
% 5.  Self-discharge rate       (/hr)   
% 6.  Fraction of fill below which we elevate "marginal value" above 1: ( )
% 7.  Fraction of fill above which we reduce "marginal value" below 1:  ( )
%
% The columns added (in <Storz_X>) comprise:
% 8.  Fraction of fill at the start of simulation.
% 9.  Relative priorities in filling/emptying for forecasts.
% 10. The down-sampling ratio applicable for each store
%
% Column vector <Init_Fill> provides proportionate initial fill levels 
% for each one of the stores. 
%
% Optional input argument <iopt> can cause this function to display the
% characteristic storage times. 
% 
% The down-sampling vector informs what an appropriate down-sampling ratio 
% is for each store. Here that is the closest integer to 10% of the 
% "indicative storage time" for the fastest store.
% The stores are reordered to have the fastest-acting stores first.
%
%   Storz_X  = xpand_storz( Storz_O,  Init_Fill, iopt)
%
% ------------------------------------------------------------------------

% --- Set <iopt> if it has not been supplied. (No reporting).
if (nargin<3)
   iopt=0;
end

% --- Set <Init_Fill> if it has not been supplied.
if (nargin<2)
   Init_Fill = Storz_0(:,1)*0.0+0.6;   % Default to 0.6 for all stores. 
end

% Deduce the priority mix for foresight (fast stores - high priority)
Pows_avrg = (Storz_O(:,1).*Storz_O(:,4) + Storz_O(:,2))/2; 
ISTs_strz = Storz_O(:,3)./Pows_avrg;      % Indicative storage times.
DS_Vec    = round( ISTs_strz/10 );        % Choose the down-sampling ratios
DS_Vec    = DS_Vec+(DS_Vec==0).*(DS_Vec*0+1);  % Push all zeros up to 1!
tx        = 1.0./ISTs_strz;               % A convenient temp. variable.
FST_prios = tx/sum(tx);                   % Normalise for affine combinatn.
Storz_X   = [ Storz_O,  Init_Fill, FST_prios, DS_Vec]; % Create output.
NSto      = size(Storz_O,1);              % How many stores?

% Now reorder the stores information if needed (shortest stores first).
[~,iordr] = sort(ISTs_strz);              % Indicative storage times.
Storz_X   = Storz_X(iordr,:);             % Reorder the store data.

if (iopt==1)
  fprintf(' Indicative storage times and foresight priorities\n');
  for iSto=1:NSto
    fprintf(' Store #%2d has indicative storage time %8.2f (hrs)',...
           iSto, ISTs_strz(iSto));
    fprintf(' and priority (for foresight) .. %6.2f ( ) \n',...
           FST_prios(iSto));
  end
end

end