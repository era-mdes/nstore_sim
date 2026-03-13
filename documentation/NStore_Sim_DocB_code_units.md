***NStore_sim V2.2***

*Multi-Store Simulation of (single-node) energy systems.*

*Code Units.* Seamus Garvey, November, 2023.

**[Introduction:]{.underline}** *NStore_sim* comprises a number of
separate code units (scripts and functions) -- all written in MATLAB.
This file provides individual guidance to each one. Note that each one
of those program units contains an approximate description in comment
form at the top. This file provides slightly fuller descriptions and
this file may be more convenient to find which code file does what. The
scripts and functions are described here in alphabetical order.

In the following descriptions of scripts and functions, *N* represents
the number of stores being modelled and *M* represents the number of
hours in the full trajectory of supply and demand information. These
descriptions cover all code units that reside in the main folder. Some
other scripts and functions are required to cause any meaningful
analysis to take place but these other code units are specific to the
task that we are trying to complete and they depend on how many
different store types we mean to examine. For this reason, the
descriptions of those other code units are gathered together at the end
of this document.

**\<*backspac.m*\>** [Function.]{.underline} This simple function prints
a specific number of "backspace" characters (\\b). This enables us to
over-write a line on the screen without advancing down one line. The
main use for this function is to enable the user to see that a
computation is progressing through \<*NStore_Sim*\> without scrolling
all useful information off the screen. Running \<*NStore_Sim*\> just one
time takes \>10s so a user might despair that anything was happening if
no signs of progress were being given.

**\<*calc_cost.m*\>** [Function.]{.underline} This function computes the
NPV cost of the system. One default parameter enables the user to see a
printout of the different cost components of the system if the "display"
flag is set. In addition to the main output (NPV of total system cost)
this function returns the equivalent cost-per-MWh and a matrix called
*StoCostMat* which contains details of the cost of input-power,
output-power and storage-capacity.

**\<*calc_powers.m*\>** [Function.]{.underline} This function is called
directly by function \<*NStore_sim.m*\> and it handles the main logic to
power \<*NStore_sim.m*\> by determining what should be the power into
(or out of) each store at any one time. This function calls three slave
functions -- described immediately below. \<*calc_powers.m*\> is called
once for every single hour in the trajectory each time that
\<*NStore_sim.m*\>. This function handles most of the computational
effort in the suite. This function first establishes the set of
eligibility values for charging/discharging and then calls either
\<*calc_powrs_c.m*\> or \<*calc_powrs_d.m*\> depending on whether power
must be put into storage or drawn out of storage. Finally, if
cross-charging is permitted, it calls \<*calc_powrs_xc.m*\> to determine
whether any cross-charging should take place.

**\<*calc_powrs_c.m*\>** [Function.]{.underline} This function is also
one of three slave functions called by \<*calc_powers.m*\>. This
function is called whenever the (scaled) supply exceeds demand. In those
circumstances, this function determines what power should be flowing
into each one of the stores. It passes through the stores in order of
eligibility-to-be-charged and directs as much power to each one as
possible before then progressing to the next one.

**\<*calc_powrs_d.m*\>** [Function.]{.underline} This function is the
third of three slave functions called by \<*calc_powers.m*\>. This
function is called whenever the (scaled) supply falls short of meeting
demand. In those circumstances, this function determines what power
should be drawn from each one of the stores. It passes through the
stores in order of eligibility-to-be-discharged and draws as much power
to each one as possible before then progressing to the next one.

**\<*calc_powrs_xc.m*\>** [Function.]{.underline} This function is one
of three slave functions called by \<*calc_powers.m*\>. This function
determine what cross-charging powers should be added on top the
already-determined set of store powers (determined by one of the two
functions immediately below). \<*calc_powrs_xc.m*\> is called only when
cross-charging is permitted. Cross-charging makes only small changes and
it makes sense only to enable this after an initial optimisation without
cross-charging has already got close to the true optimum.

**\<*check_trajs.m*\>** [Function.]{.underline} This function performs
(*N*+2) checks for each one of *M* hours in a set of trajectories. In
effect, this function verifies that \<*NStore_sim.m*\> has run
correctly. For any given hour, this verifies that the energy balancing
operation has been executed correctly for each one of *N* stores and
then it verifies that the sum of storage powers is identical to the net
supply. It also checks that the total losses being retained for each
energy store are correct.

**\<*check_xlims.m*\>** [Function.]{.underline} This function makes a
very simple check to ensure that all stores have a fill level that is
between 0 and the maximum possible value for that store. A small
tolerance is allowed so that limitations on numerical precision are not
picked-up as real errors.

**\<*condns_stocsts.m*\>** [Function.]{.underline} This function
condenses information about the costs of different storage types from an
initial form into a compact form. Each energy store has separate
components of cost allocated for input power, output power and storage
capacity. All of these ratings are expressed in terms of electrical
energy/power and storage capacity is quantified in terms of output
energy. Initially, the cost basis for each one of these three components
for any given store is described by specifying the capital cost (CapEx),
the annual operating costs (OpEx) as a percentage of the original CapEx
and the lifetime of the asset. When the relevant discount rate is known,
these costs are combined together to produce a single NPV cost for each
element of each store that is applicable for the lifetime of that asset.
This is then scaled (according to NPV) to the equivalent NPV cost for
the asset if its lifetime was identical to the period of interest in the
data given for Supply and Demand -- such that the annualised cost would
be identical.

**\<*energy_thru.m*\>** [Function.]{.underline} This function
post-processes results from a single simulation. The simulation is
re-run within \<*energy_thru.m*\> because (a) it takes only a few tens
of seconds to run a single simulation and (b) we do not store the full
details of every single simulation that has been called-up within the
optimisation processes. It discovers the total energy that has passed
into each individual store and the total energy that has been drawn out
of each one. These two calculations are completely independent.

**\<*equiv_NPV.m*\>** [Function.]{.underline} This function determines
the NPV of N equal payments at the ends of periods where the discount
rate (in percent) is specified per period. For example, equiv_NPV(20,6)
will tell us the equivalent NPV of 20 payments or £1 made at the ends of
periods 1-20 if the discount rate is 6% per period. The answer in this
case is £11.47.

**\<*find_SFmin.m*\>** [Function.]{.underline} This function plays a
crucial role in a system optimisation process by finding the minimum
"Scaling Factor" (SF) required in order that the
criterion-for-acceptability of the energy system is met. That
criterion-for-acceptability may sometimes take the form of a
specification for how much unmet demand is tolerable over the entire
period of the data record. At other times, that
criterion-for-acceptability may take the form of a minimum level of
"slack" at every hour. For example, we might determine that we want for
there to be 3GW of "slack" at every single hour and in that case,
increasing demand by up to 3GW for any one hour should not lead to a
failure of the system to meet demand at every hour. Function
\<*find_SFmin.m*\> uses one of two different slave functions --
depending on which criterion-for-acceptability is to be applied. These
two slave functions are explained below.

**\<*find_SFmin0.m*\>** [Function.]{.underline} This function is a slave
function to \<*find_SFmin.m*\> and it uses an interval-halving approach
to produces a set of (typically about 14) (*x,y*) data-points for its
"parent" function that are concentrated close to the root *y*=0. In this
function, the *x*-values are each candidate values of over-generation
factor and the *y*-values are differences between the actual unmet
demand and the target maximum acceptable unmet demand. For example, we
might have a case where a 1200 GWh was considered an acceptable level of
total unmet demand over the long period (e.g. 37 years) during which the
data vectors are defined. Then any one (*x,y*) pair would tell you the
scaling factor applied to supply and the corresponding level of
(unmet-demand less the target). \<*find_SFmin0.m*\> is very similar in
nature to \<*find_SFmin1.m*\>. However, the function whose root is
sought in \<*find_SFmin0.m*\> should reduce fairly monotonically as the
over-generation factor increases. The function whose roots are sought is
different for \<*find_SFmin1.m*\>.

**\<*find_SFmin1.m*\>** [Function.]{.underline} This function is a
close-relative of \<*find_SFmin0.m*\>. Both serve the same purpose in
that both use an interval-halving approach to produce a set of
(typically about 14) (*x,y*) data-points for its "parent" function,
\<*find_SFmin.m*\>, that are concentrated close to the root *y*=0. In
this function, the *x*-values are each candidate values of
over-generation factor and the *y*-values are differences between the
actual minimum slack that was available at each hour and the target for
that minimum. For example, we might have a case where a 3 GWh was
considered an acceptable level of slack to have been present at every
hour over the long period (e.g. 37 years) during which the
supply-and-demand data vectors are defined. Then any one (*x,y*) pair
would tell you the scaling factor applied to supply and the
corresponding level of (actual-slack- less the target minimum slack).

**\<*get_attrctvnss.m*\>** [Function.]{.underline} This function is
called within \<calc_powers.m\> and its purpose is to establish a
central "attractiveness value" for each one of the *N* stores. When
these numbers are scaled up by $\left( \frac{1}{\sqrt{\eta}} \right)$
for the respective scores, the resulting set of values determines the
order of "eligibility-to-be-charged". High values are most eligible and
low values are least eligible. Similarly, when those numbers are scaled
by $\sqrt{\eta}$, the resulting set of values determines the order of
"eligibility-to-be-discharged". Then low values are most eligible to be
discharged and high values are least eligible. The values of store fill
levels supplied into this function may involve some foresight. This is
the mechanism by how foresight is applied. Function
\<*get_attrctvnss.m*\> is called by \<*NStore_sim.m*\>.

**\<*get_SD_data.m*\>** [Function.]{.underline} This function serves to
drawn data about supply and demand. Once both of these vectors have been
loaded, the supply vector is *normalised* such that the sum of all
entries in that vector is identical to the sum of all entries in the
demand vector. With that scaling, the supply could meet demand if
perfect storage (negligible cost with 100% efficiency) could be
utilised. This function will be modified by users who wish to use
different supply and demand data.

**\<*get_x_futr.m*\>** [Function.]{.underline} The vector *x* represents
that current state of change of each one of the *N* energy stores at any
one time. The purpose of this function is to make an estimate of *x* in
the future. This function is used in conjunction with forecasting. If no
forecasting is used, this function is not needed. The future value of
vector *x* has only one purpose -- to help to set priority (eligibility)
for charging/discharging. Function \<*get_x_futr.m*\> is called by
\<*calc_powers.m*\> as one of its earliest actions.

**\<*make_DS_arrays.m*\>** [Function.]{.underline} This function
generates "down-sampled" versions of both demand and supply vectors.
Several different levels of "down-sampling" are applied -- one per
store, in fact. The purpose of the down-sampling is to solve the
computational effort problem that would arise otherwise. Each store has
a characteristic "indicative time-constant" that is calculated based on
the values of rated input power, rated output power and energy storage
capacity (see the description of \<*xpand_storz*\> below). Stores with
short indicative time-constants are not down-sampled by much but those
with long indicative time-constants are down-sampled substantially. The
core idea is that in applying foresight, any one store will look forward
for a few "characteristic periods" only. For fast stores, those
characteristic periods will be short. For slow stores, they will be
long. The outcome from this function is a pair of cell-arrays -- one for
supply and on for demand. Cell arrays allow us to keep multiple vectors
of different lengths in a single object. The "zeroth" vector held in the
cell array for supply is the original supply vector. The subsequent *N*
vectors in the cell array for supply represent down-sampled versions of
the original cell array.

**\<*monitor.m*\>** [Script.]{.underline} This small program enables the
user to keep track of the progress of any one optimisation problem.
Typically \<*monitor*\> is called from one instance of MATLAB whilst the
optimisation is running in another instance of MATLAB. The other
instance of MATLAB may well be running on another machine and this
presents no problem as long as both machines are accessing the same
directory on OneDrive or GoogleDrive or whatever.

As an optimisation problem progresses, it calls the function
\<*SysCost_Eval.m*\> multiple times. Each time that \<*SysCost_Eval.m*\>
is called, it reads in data from the file \<*NStoSim_reco.mat*\> and
then updates that file with findings that it has just made. The program
called \<*monitor.m*\> reads that file and processes the results. It
tells the user how many times the function \<*SysCost_Eval.m*\> has been
called

**\<*NSSm_fun.m*\>** [Function.]{.underline} This function is used to
relate a parameter to a physical value. It is based on the arctan
function and it maps the entire real axis onto the interval \[0,1\].
This is highly useful when we want to restrict a physical value to lying
within a known interval. This function is (probably) only ever used
inside \<params_2_storz.m\> (specific to particular cases).

**\<*NSSm_fun_inv.m*\>** [Function.]{.underline} This function is the
exact inverse function of \<*NSSm_fun.m*\> which is used to relate a
parameter to a physical value. This function maps numbers from the
interval \[0,1\] onto points on the real axis that may be positive or
negative. This function is (probably) only ever used inside
\<*prep_4_evals.m*\> (specific to particular cases).

**\<*prep_costs.m*\>** [Function.]{.underline} This function generates a
struct containing all necessary cost information required by
\<SysCost_Eval\>. Within this struct is one entry called \<*StoCosts*\>
which contains three numbers for each store: (i) the cost per kW of
input power, (ii) the cost per kW of output power and (iii) the cost per
kWh of energy storage capacity (assessed in terms of how much electrical
energy can be output). Other elements within the struct are *RE_unit*
(the cost for 1 MWh of generation) and *RE_dvlf* (a dimensionless
devaluation factor for average energy generated). The struct also
contains *totsupp* (the sum of all GWh of generation).

**\<*prob_intro.m*\>** [Function.]{.underline} This function performs
some initial checks on the input data in arrays representing supply and
demand. It ensures that these are the same length and then ensures that
the supply array is scaled such that it has the same sum as demand. The
function also outputs some information about the problem to the user on
the screen. This function is normally called very early in a program
setting up an optimisation problem.

**\<*report_2_xls.m*\>** [Script.]{.underline} This script enables the
user to output the full detail of a case to an EXCEL file. The EXCEL
file is first copied from \<*Report_Blank.xlsx*\> in the main
\<Scripts\> directory and then the numerical values are written in. The
EXCEL file has four different tabs: (1) Store Parameters, (2) Store Fill
levels, (3) Store Power levels and (4) Other vectors (which include
unmet demand, summed losses at inputs to store, curtailed power and
slack).

**\<*restart_optim.m*\>** [Script.]{.underline} This script enables the
user to re-start an optimisation run having stopped it (using
\<Ctrl-C\>). This is a very rudimentary script that reads arrays from
the record file \<*NStoSim_reco.mat*\> extends those arrays and saves
them back to the same file before calling upon the optimisation to
resume. The re-starts cause the optimisation to "look wide" again and
sometimes this can result in the optimiser finding its way into a "well"
of lower minimum cost than the well from which it escaped.

**\<*scale_CA.m*\>** [Function.]{.underline} This function scales all
entries in a cell array by a constant factor to produce a new, scaled,
cell array. This is used to apply an over-generation factor to the
normalised supply to obtain the actual supply. The scaling is applied
not only to the original supply vector but also to the down-sampled
versions of that supply vector.

**\<*SysCost_Eval.m*\>** [Function.]{.underline} This is the function
called by any optimisation algorithm to determine system cost given a
particular parameter vector. This function calls another function,
\<*params_2_storz.m*\> that is not provided within the main set of
functions (see the final section of this document). \<*params_2_storz.m*
\> operates on a vector of independent parameters and uses the
information in that vector to set values of the available energy stores
within the array that describes the stores. Typically, it sets the input
power rating, output power rating and energy storage capacity for each
one of the stores. Function \<*SysCost_Eval.m*\> operates four main
actions: (i) create an array describing the actual set of stores to be
considered (using \<*params_2_storz.m*\>), (ii) call \<*find_SFmin.m*\>
to determine what level of over-generation is required in order for the
system performance to be acceptable, (iii) call \<*calc_cost.m*\> to
determine what the overall system cost is and then (iv) load data from
\<*NStoSim_reco.mat*\>, append to that data and then store the updated
data back in \<*NStoSim_reco.mat*\> so that another process (usually
\<*monitor.m*\>) can be used to track progress of an optimisation.

**\<*traj_plots.m*\>** [Function.]{.underline} This function provides a
neat way for the user to examine the trajectories produced. This is
presently called only from within \<*monitor.m*\>. \<*monitor.m*\>has
already had to compute the entire trajectory (just once, because we know
the required over-generation factor) in order to see how much energy has
passed through each one of the different storage types. It feeds this
information into \<*traj_plots.m*\> which provides the user with the
option to see plots of power & energy for any one store or to see:\
(i) losses in storage across all stores (option 1001),\
(ii) unmet demand (option 1002),\
(iii) curtailed energy (option 1003)\
(iv) slack (hour by hour) (option 1004)

**\<*xpand_storz*\>** [Function.]{.underline} This function expands a
basic set of information provided about stores to add additional columns
into the matrix describing the stores. Three further columns are added:
(i) the starting fraction of fill in each store, (ii) the relative
priorities for filling/emptying (this is for the purposes of
forecasting) and (iii) the down-sampling ratio for each store. The
"initial fill" information can be provided as an input argument.

**[\
]{.underline}**

**[Other Code Units:]{.underline}** The code units described above
reside in the main folder for \<*NStore_Sim*\> and they are applicable
to all cases. Some case-specific programming is needed to achieve
particular objectives. These case-specific pieces of code are held in
subfolder representing a different optimisation case. One subfolder
named \<*demos*\> contains code that simply demonstrates parts of the
functionality. A separate document is dedicated to explaining what the
existing demonstrations do.

Another subfolder named \<*prep_trajs.m*\> contains a simple code for
constructing some supply and demand data based on a rudimentary starting
point. This folder contains one ".mat" file (called \<*BaseData.mat*\>)
that forms the main basis of the new demand vector and one script that
enables the user to form a new, customised profile for demand.

The only other remaining subfolders are named \<*case_01*\>,
\<*case_02*\>, \<*case_03*\>, ... etc. and each one of those is
dedicated to a different optimisation. Each one of those optimisations
must call \<*SysCost_Eval.m*\> many times and for that reason, each one
must have two specific functions explained below. Other case-specific
functions may also be included. Each one also contains one dedicated
"main program".

**\<*prep_4_evals*\>** [Function.]{.underline} This function prepares a
starting vector of parameters for the optimisation and it also
initialises the file \<*NStoSim_reco.mat*\>. Note that data that may
have been present in that file is lost after this function has run. This
function should always be called prior to the first call of
\<*SysCost_Eval.m*\> and not again.

**\<*params_2_storz*\>** [Function.]{.underline} This function is
central to the operation \<*SysCost_Eval.m*\>. It inserts data from the
vector of parameters into the array describing the energy stores. Some
skill is sometimes required in the writing of this function. Quite
often, there will be fewer than 3*N* entries in the parameter vector but
we must set 3*N* entries in the array describing the energy stores
(input-power, output-power and storage-capacity for each one of *N*
stores). Secondly, any constraints that should be imposed on the 3*N*
values must be embodied in function \<*params_2_storz*\>. The most
obvious and most frequently-applied constraint is that all of the 3*N*
values describing the store ratings should be positive. For this reason,
it will normally be the case that each parameter represents the natural
log of a quantity

When we address a problem in which we also consider *dispatchable
generation* using \[*NStore_sim*\], there are only two parameters for
that dispatchable generation. Those are (i) the output power level and
(ii) the turnaround efficiency. The reason why turnaround efficiency
becomes a non-pre-fixed parameter is that turnaround efficiency affects
the way in which the dispatchable generation gets used. If this value is
set extremely low (i.e. 1E-6, then the dispatchable generation is
invariably the output source of last resort. However this may not be the
best way to use it. Efficiency is parameterised using an arctan function
...
$\eta = \left( \frac{1}{\pi} \right) \times \tan^{- 1}(x) + \left( \frac{1}{2} \right)$
