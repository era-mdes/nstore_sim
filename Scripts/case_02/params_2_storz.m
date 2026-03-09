function StorzT = params_2_storz( Storz, ParamVec )
% --- params_2_storz ---
% This function uses a set of parameters held in vector <ParamVec>
% to overwrite entries in the array <Storz> to produce new array <StorzT>.
% This function is very specific to the particular case being solved.
% For example, if a 3-store problem is being solved and a characteristic
% of the first store is that output power rating is 1.4 x input power
% rating, then only 2 parameters define that store and 3 parameters are
% needed for the other stores.
%
% Making this small piece of functionality case-specific enables us to use
% common code for almost everything else. 
%
% StorzT = params_2_storz( Storz, ParamVec )
% 
% -------------------------------------------------------------------------

% --- Copy <Storz> array. ---
StorzT = Storz;
% --- Set the variable entries in StorzT. ---
StorzT(1,1) = exp(ParamVec(1));      % Entry 1 determines Input Power #1
StorzT(1,2) = exp(ParamVec(2));      % Entry 2 determines Output Power #1
StorzT(1,3) = exp(ParamVec(3));      % Entry 3 determines Storage Cap. #1
StorzT(2,1) = exp(ParamVec(4));      % Entry 4 determines Input Power #2
StorzT(2,2) = exp(ParamVec(5));      % Entry 5 determines Output Power #2
StorzT(2,3) = exp(ParamVec(6));      % Entry 6 determines Storage Cap. #2

end