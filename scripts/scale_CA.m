function Scaled_CA = scale_CA(Orig_CA, scal_fctr)
% --- scale_CA ---
% This function applies the scaling factor, <scal_fctr>, to all
% elements of the cell-array <Orig_CA>
% 
%     Scaled_CA = scale_CA(Orig_CA, scal_fctr)
% -------------------------------------------------------------------------

Ncell = max(size(Orig_CA));
Scaled_CA = Orig_CA;           % First copy the cell array (initialisation)
for icell = 1:Ncell            % Step through each one and scale it.
   Scaled_CA{icell} = Orig_CA{icell} * scal_fctr;  % The scaling.
end

end