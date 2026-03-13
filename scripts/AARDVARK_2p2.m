% --- AARDVARK_2p2 ---
% This is a set of notes prepared whilst generating version 2.2
% The main change in version 2.2 is that self-discharge of the stores is
% now enabled. This prompted the introduction of a new column within the
% array called <Storz>. That new column was added between columns 4 & 5
% of the previous array and it represents self-discharge rates.
% The energy loss in each store during a given hour is equal to the 
% self-discharge rate multiplied by the energy content in the store at 
% the start of that hour.
%
% A change made that was not essential was to change <calc_powers_xc.m> to
% <calc_powrs_xc.m>.
%
% A change made that was not essential was to change <get_mrg_vals.m> to
% <get_attrctvnss.m>.
% ------------------------------------------------------------------------

%  Progressing through the code units one by one.
%  backspac.m      ... no action
%  calc_cost.m     ... done. No significant changes. 
%  calc_powers.m   ... done. Important changes. 
%  calc_powrs_c.m  ... done. No changes needed. Cols >4 of Storz not used. 
%  calc_powrs_d.m  ... done. No changes needed. Cols >4 of Storz not used. 
%  calc_powrs_xc.m ... done. No changes needed. Cols >4 of Storz not used.
%  check_trajs.m   ... done. One instance of changing "7" to "8" for initln
%  check_xlims.m   ... done. No changes needed. Cols >4 of Storz not used.
%  condns_stocsts  ... no action
%  energy_thru.m   ... done. One instance of changing "7" to "8" for initln
%  equiv_NPV.m     ... no action
%  find_SF         ... done. One instance of changing "7" to "8" for initln
%  find_SF0        ... done. 3 instances of changing "7" to "8" for initlsn
%  find_SF1        ... done. 3 instances of changing "7" to "8" for initlsn
%  get_attrctvnss  ... no action
%  get_SD_data     ... no action
%  get_x_futr      ... done. 2 instances of changing "8" to "9" (apprtning)
%  make_DS_arrays  ... no action
%  monitor         ... no action
%  NSSm_fun        ... no action
%  NSSm_fun_inv    ... no action
%  NStore_sim      ... done. 1 instance of changing "7" to "8" for initln
%                      Adjusted to include self-discharge loss in outputs
%  prep_costs      ... no action
%  prob_intro      ... no action
%  report_2_xls    ... Modified to write out the discharge rates also. 
%  Report_Blank.xls  ... Tab#1 modified to include an additional column.
%  restart_optim   ... no action
%  scale_CA        ... no action
%  traj_plots      ... Adjusted to include Dmat as an input
%  xpand_storz     ... done. Only required to change some commentary.


% CHECKED ... modify check_trajs to account for self-discharge

% CHECKED ... Search for <make_DS_arrays> in future main programs
%                    The array <DS_vec> must be drawn from Storz(:,10).

% CHECKED ... Check all calls to NStore_sim (to include Dmat)

% CHECKED ... Check all calls to energy_thru (to include Dmat)

% CHECKED ... Check all calls to traj_plots (to include Dmat input)

% Still to do ... each main program has the line <Storz_Indep>



