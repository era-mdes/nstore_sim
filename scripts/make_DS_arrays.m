function CellArr = make_DS_arrays(Orig_TS, DS_Vec, idisplay);
% --- make_DS_arrays ---
%  This function starts with an original "full-length" time-series 
%  held in the column vector called <Orig_TS> and generates one down-
%  sampled version of this for each entry in the column-vector, <DS_Vec>. 
%  DS_Vec contains the "down-sampling ratios".
%  The resulting cell array, <CellArr>, contains the original time-series 
%  as well as the new down-sampled vectors.
%  If the (optional) flag <idisplay> is set to 1, a plot is generated 
%  for the data. 
% 
%   CellArr = make_DS_arrays(Orig_TS, DS_Vec, idisplay);
% 
% -------------------------------------------------------------------------

if (nargin<3)
   idisplay = 0;
end

Ncell = size(DS_Vec,1);
N_hr  = size(Orig_TS,1);

CellArr = cell(Ncell+1,1);
CellArr{1} = Orig_TS;          % Install the original array.
for icell=1:Ncell
    N_ds = round(DS_Vec(icell));  % How many orig samples per down-sample
    M_ds = ceil(N_hr/N_ds);    % How many down-samples in total
    irng = (1:N_ds).';         % Set the 1st "range" of data to down-sample
    DS_TS = zeros(M_ds,1);     % Set up the new array for down-sampled data
    for i_ds=1:M_ds-1;         % Fill the first (M_ds-1) entries.
       DS_TS(i_ds) = mean(Orig_TS(irng)); % Find the average of N_ds values
       irng = irng+N_ds;       % Increment the "range"
    end
    % --- Now attend to the final section (which may not have size N_ds)
    jjt  = max(irng)+1;        % A temporary variable. 
    if (jjt < N_hr)            % If TRUE, then there is more data.
       jrng = (jjt:N_hr).';    % This is the range for remaining data.
       DS_TS(M_ds) = mean(Orig_TS(jrng)); % Average of remaining values
    end
    CellArr{icell+1} = DS_TS;  
end


% --- Now do the plot? ---
if (idisplay==1)
   indx = (1:N_hr).';
   plot(indx,Orig_TS,'k');    grid on;  hold on;
   colorset = ['r','b','g','m','y'];% This is the array of colours to cycle
   New_TS = Orig_TS;                % initialise a new array.
   for icell=1:Ncell
      jcell = rem((icell-1),5)+1;   % This is the cycling index.
      N_ds = round(DS_Vec(icell));  % How many orig samples per down-sample
      M_ds = ceil(N_hr/N_ds);       % How many down-samples in total
      irng = (1:N_ds).';            % 1st "range" of data to down-sample
      for i_ds=1:M_ds-1;            % Fill the first (M_ds-1) bands.
        New_TS(irng) = ones(N_ds,1)*mean(Orig_TS(irng)); % Avrg of N_ds vls
        irng = irng+N_ds;           % Increment the "range"
      end
      jjt  = max(irng)+1;           % A temporary variable. 
      if (jjt < N_hr)               % If TRUE, then there is more data.
         jrng = (jjt:N_hr).';       % This is the range for remaining data.
         New_TS(irng) = ones(N_ds,1)*mean(Orig_TS(jrng)); % Avrg remaining
      end
      plot(indx,New_TS,colorset(jcell));    
   end
   hold off;
end

end