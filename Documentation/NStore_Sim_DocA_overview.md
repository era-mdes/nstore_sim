***NStore_sim V2.2***

*Multi-Store Simulation of (single-node) energy systems.*

*Overview:* Seamus Garvey, November, 2023.

**[§0 About the notation here:]{.underline}** *NStore_sim* is the name
of the suite of software. In the descriptions below, filenames
representing blocks of code are presented between chevrons. Examples
might include \<*find_SFmin.m*\> and \<*scale_CA.m*\>. Data-files are
denoted similarly except that those end with the suffix \<*.mat*\>
rather than with \<*.m*\>.

**[§1 Background and Introduction:]{.underline}** *NStore_sim* provides
the capability to model single-node energy systems having multiple
different (electricity-in-electricity-out) energy storage provisions.
The term *single-node* implies that we do not concern ourselves about
distribution of energy throughout the energy system but we are focused,
instead, on the collective quantities of generation, demand and storage
inputs and outputs used within that system as a function of time.
*NStore_sim* is aimed primarily at supporting the design of future
systems that may have multiple different storage provisions.

Many different possible objectives can be served by the modelling of a
system containing multiple energy stores and it is not the intention to
try to anticipate all of those purposes. For that reason, *NStore_sim*
is not presented as a single program but instead it is a set of useful
functions.

**[§2 The Core Capability:]{.underline}** The single most important
function provided within *NStore_sim* is named \<*NStore_sim.m\>*. This
function steps through a known trajectory of both supply and demand
(both presented in the form of long vectors of hourly power data) and it
operates a set of stores in a near-optimal way to try to reconcile
supply with demand. The set of stores is defined as having set input
powers, set output powers and set capacities. Those quantities are
variable. There are also some constant parameters for the various stores
-- including turnaround efficiency and characteristic times.

The stores start with specified energy fill levels. Occasions may occur
when it is not possible to meet demand and the unmet demand is recorded
at each hour. Usually, the unmet demand is zero for most hours. Most
hours should have some "slack" (i.e. the system could have output more
electrical power within those hours) and the available slack at each
hour is also recorded.

This core function is capable of operating with or without foresight and
with or without "cross-charging" being enabled. Further details are
given later on those.

**[§3 Determining minimum over-genn. factor:]{.underline}** When vectors
of supply and demand have been loaded, we "normalise" the supply vector
such that the sum of all entries in the supply vector is identical to
the sum of all entries in the demand vector. If energy storage was free
and had 100% turnaround efficiency, then the "normalised" supply vector
would be adequate to represent the supply needed to meet all demand.
When demand exceeded supply, energy would be drawn from storage and when
supply exceeded demand, energy would be directed into storage. The
normalised supply vector corresponds to an *over-generation factor* of
unity.

In all real cases, we require an over-generation factor greater than
unity because some energy is invariably lost in real round-trips in
energy stores and some energy is curtailed when all stores are
constrained either by being over-full or by having limited input power
capabilities. When all other aspects of a possible system design have
been fixed, the minimum viable *over-generation factor* is found by
using the function \<*find_SFmin.m*\>. The minimum viable
*over-generation factor* can be defined in either of two different ways
-- either by setting an acceptable total unmet demand or by setting a
minimum slack level that must be present at all hours (in which case
there could not be any unmet demand).

**[§4 Calculating system cost:]{.underline}** Once we have established
the minimum over-generation factor associated with a particular set of
storage system parameters and the known vectors of supply and demand,
the full system cost is computed using the function
\<*SysCost_Eval.m*\>. The main output from this function is an
equivalent NPV for the system cost. This function requires to know all
of the storage parameters along with their corresponding costs.

**[§5 Applying optimisation:]{.underline}** Overall, system cost is the
metric to be minimised. If two different "solutions" both satisfy the
system needs, then the preferable one is the one having lowest system
cost (NPV). With the ability to calculate overall system cost already
implemented, it is clearly possible to call a general-purpose
optimisation algorithm (such as the algorithm called \<*fminsearch.m*\>)
to try to explore the available space to find a design point that has
low/lowest cost. Note that any optimisation approach could be applied
but the "function evaluations" (i.e. the calls to the function
\<*SysCost_Eval.m*\>) are quite expensive here so the approaches
preferred will tend to be sequential ones unless the problem can be
farmed out over a collection of different computational cores. For the
sequential optimisations, it is always necessary to start somewhere. The
function \<*prep_4_evals.m*\> generates the initial set of parameters
and this function is specific to separate cases.

At any one point in the optimisation (on a single core), there is one
current vector of parameters and we must determine the corresponding
system cost. The sequence of operations is as follows:

1.  Use the parameters within the parameter vector to set up the rated
    input power, rated output power and storage capacities for each one
    of the stores. This is done by calling \<*params_2_storz.m*\>. Note
    that this particular function may be quite different for different
    problems whilst most of the functions and scripts within
    *NStore_sim* are commonly applicable to most if not all problems.

2.  Call \<*find_SFmin.m*\> to determine what the minimum viable value
    of overgeneration is for this particular set of store parameters.

3.  Calculate the cost -- which determines how close to optimal the
    present design point is.

4.  Record, in a saved file, what has been the progress.

**[§6 Monitoring progress:]{.underline}** If an optimisation problem is
running, the function \<*SysCost_Eval.m*\> loads up a small data-file
each time it is called and appends further information to the arrays
within that data-file. This means that a completely separate instance of
MATLAB (or possibly some other facility) that can access the same folder
can also load up the array and monitor the progress (almost) up to date.
The process of loading a relatively small amount of data from file, then
extending that data and writing the extended data back to the original
file presents a very small computational overhead relative to the task
of evaluating the function in full.

The script called \<*monitor.m*\> seeks a local file named
\<*NStoSim_reco.mat*\> and loads this. This file contains the
information provided at the end of each run of \<*SysCost_Eval.m*\>
since the start of an optimisation. Another file, \<*base_data.mat*\>,
is also read in. That file contains information that defines the problem
being solved.

**[§7 Running Separate Cases:]{.underline}** The *NStore_Sim* suite of
code is arranged as a single top-level folder with several sub-folders
beneath that. Each sub-folder can be used to address a separate case. If
multiple instances of MATLAB are run on the same computer, the computer
is normally able to assign one core to each instance and one may have at
least 4 processes running simultaneously on one machine without noticing
any one of those processes being slower than it might otherwise have
been.

**[§8 Validating trajectories:]{.underline}** When the main simulation
function, \<*NStore_sim.m\>*, has been run, it produces a set of arrays
that describe in full what has happened in the simulation. Those arrays
contain the instantaneous electrical power values being fed into (or
emerging from) each one of the stores during each one-hour period, the
states of fill of the stores at the end of each one-hour period and a
full record of how much demand was unmet, how much slack there was in
each individual hour and how much power was being lost at the input to
each store.

A separate script called \<*check_trajs.m*\> is available to confirm
that the trajectories produced are reported. This script confirms that:

-   The change in fill level in each store during each hour is
    consistent with the power input to that store

-   The sum of all powers being fed into storage is identical to the net
    input power

-   The sum of all storage input losses has been recorded correctly.

**[§9 How we describe energy storage systems:]{.underline}** Each energy
storage provision is characterised by four main parameters:

-   *Input power rating* (i.e. maximum input power)

-   *Output power rating* (i.e. maximum output power)

-   *Energy release capacity* (expressed in terms of electrical energy
    out)

-   *Turnaround Efficiency*

Turnaround efficiency is a characteristic and cannot be changed for any
particular type of store. The other three quantities can be increased or
decreased. For storage provision \#$i$, these four quantities are
denoted $\left\{ \ {PR}_{I,i},{PR}_{O,i},\ {SC}_{i},\eta_{i} \right\}$
respectively.

**[§10 Units:]{.underline}** *NStore_sim* is designed primarily to model
country-level behaviour. For this reason, the units for power are GW and
the units for energy are GWh. Time-series data is presented in hourly
intervals. Turnaround efficiency is obviously dimensionless. Obviously,
*NStore_sim* can be applied for any consistent set of units where the
time intervals used to present time-series data are constant and where
the unit of energy is equal to one unit of power multiplied by one unit
of time. However, the commentary within the scripts implicitly assume
that power and energy have units of GW and GWh respectively.

**[§11 The variables that change with time:]{.underline}** Within
*NStore_sim*, we assume that power quantities are constant within a
given time period. This means that any power signal is not even *C~0~
continuous*. On one hand, this seems like a crude approach but it is
sufficiently accurate for the purposes of system design for which this
code is intended.

Although it is obviously possible to allow much more smooth variations
(for example, allowing linear or quadratic or cubic variations in power
with time over any individual period) the marginal benefits of doing
this are not substantial given that the option always exists simply to
use large numbers of samples.

Because time, $t$, is an integer number of hours, any power quantity
defined remains constant over any one-hour period. Energy quantities are
defined at the end of a period. Thus the 5^th^ value of energy recorded
in for any one storage provision in a given simulation represents the
quantity of energy available in that store at the end of the 5^th^
period.

**[§12 The state of any one energy storage provision:]{.underline}**
*Store_sim* operates by doing simple time-stepping "integrations".
Because we are restricting all periods to be the same length (1 hour)
and because we insist that each power is constant over such periods, the
"integration" reduces simply to a direct summation of contributions.

The state of any one energy storage provision at any one time, $t$, is
encapsulated in a single number -- the fill level. For storage provision
\#$i$, the fill level is denoted $x_{i}(t)$ and this number represents
the amount of energy that could be output from store \#$i$ (at the end
of time-period \#$i$) without any further charging.

**[§13 Inefficiencies are applied at the input of a
store:]{.underline}** The total amount of energy that emerges from any
storage provision over any period of time will be smaller than the total
amount of energy that has been put into that storage provision if the
fill level of that store at the end of the time period is identical to
the fill level at the start. This is obviously because the turnaround
efficiency cannot exceed unity. In reality, there are inefficiencies
within the input process and inefficiencies within the output process of
any actual energy storage system. The product of the input efficiency
and the output efficiency is equal to the turnaround efficiency. For any
given energy storage proposition with a given overall turnaround
efficiency, it is preferable that the losses should occur mostly at the
input side because this means that the same physical energy store can
output more energy.

Within *NStore_sim*, we do not distinguish between input efficiency and
output efficiency. If we did, we would have to specify both as well as
the store capacity. By defining the storage capacity in terms of output
(electrical) energy, we can use a single efficiency value and a single
storage capacity value.

Thus, for the modelling within *NStore_sim*, all losses are effectively
accounted-for at the input side and the value $x_{i}(t)$ signifies the
quantity of electricity that can be discharged from store $\# i$ at time
$t$.

**[§14 Other quantities tracked during a simulation:]{.underline}**
*NStore_sim* keeps track of some other energy quantities in addition to
the store fill measures, $x_{i}(t)$. These other measures include:

$l_{i}(t)$ : The total loss of energy that has occurred in store \#$i$

$u(t)$ : The total "unmet demand" during a simulation up to time, $t$.

$w(t)$ : The total "curtailed (wasted) energy" during a simulation up to
time, $t$.

$s(t)$ : The "slack" available at each time $t$. By this we mean how
much extra power\
could possibly have been put out at this one hour.

*NStore_sim* also records the powers, $p_{i}(t)$, that have been
directed into different stores at each time, $t$. Positive values of
$p_{i}(t)\ $ indicate that power is flowing INTO the stores and negative
powers indicate that power is returning from those stores.

For each store \#$i$, the following identities apply for every time $t$:

If $p_{i}(t) \geq$ 0,
$x_{i}(t) = x_{i}(t - 1) + \eta_{i} \times \ p_{i}(t)$

If $p_{i}(t)$ \< 0, $x_{i}(t) = x_{i}(t - 1) + p_{i}(t)$

The methods by which we determine $p_{i}(t)\ $ are explained later. They
are based on a methodology outlined by Zachary in \[1\]. That method
essentially involves assigning a single figure of "attractiveness",
$a_{i}\left( x(t) \right)$, for each store. In the terminology of \[1\],
that "attractiveness" is the *derivative of a value function*. The value
function itself has no direct significance -- only its derivatives
matter.

For any store whose non-dimensionalised fill level,
$\left( \frac{x_{i}(t)}{{SC}_{i}} \right),$ lies close to 0.5, (i.e.
$x_{i}(t)\ $calls close to $\frac{{SC}_{i}}{2}$), we have
$a_{i}\left( x(t) \right) \cong 1$. At low levels of fill,
$a_{i}\left( x(t) \right)$ increases sharply so that each store "tries
to avoid ever becoming empty". At high levels of fill,
$a_{i}\left( x(t) \right)$ decreases sharply so that each store "tries
to avoid ever becoming full".

When supply from generators falls short of demand, some stores should
discharge (if possible) and the prioritisation of stores to discharge is
based on values of $\left( a_{i}(t)/\sqrt{\eta_{i}} \right)$ and the
stores with the lowest values of this measure are discharged first. For
clarification, if two different stores, \#*i* and \#*j*, are both at
"mid-range" of their fill levels, then
$a_{i}\left( x(t) \right) \cong 1$ and
$a_{j}\left( x(t) \right) \cong 1$ also. Then the store with the higher
round-trip efficiency discharges first. The term
$\left( a_{i}(t)/\sqrt{\eta_{i}} \right)$ is described within
\[*NStore_sim*\] as the "marginal value for discharging".

When overall supply exceeds demand, then some stores should be charged
up (if possible) and the prioritisation of which store should fill first
is based on $\left( a_{i}(t) \times \sqrt{\eta_{i}} \right)$ and the
stores with the highest values of this measure are charged first. For
clarification, if two different stores, \#*i* and \#*j*, are both at
"mid-range" of their fill levels, then
$a_{i}\left( x(t) \right) \cong 1$ and
$a_{j}\left( x(t) \right) \cong 1$ also. Then the store with the higher
round-trip efficiency discharges first. The term
$\left( a_{i}(t) \times \sqrt{\eta_{i}} \right)$ is described within
\[*NStore_sim*\] as the "marginal value for charging".

The exact shape of the function $a_{i}(x)$ is probably not very
important . This is a matter still being investigated. The array used
within \[*NStore_sim*\] to define the energy stores contains two
separate parameters $\left\{ r_{i},s_{i} \right\}\ $for each individual
store, $i$, that influence this shape and the shape itself is programmed
within the function \<*get_attrctvnss.m*\>. At present, the following
shape is programmed (with $\epsilon = 1E - 4)$:

$f_{i}\left( x_{i} \right) = {1 - \left( \frac{{r_{i} - x}_{i}}{r_{i}} \right)}^{2},\ \ \ a_{i}\left( x_{i} \right) = \frac{1 + \epsilon}{f_{i}\left( x_{i} \right) + \epsilon}$
.. if \... $x_{i} \leq r_{i}$

$a_{i}\left( x_{i} \right) = 1$ \... if \...
$r_{i} \leq x_{i} \leq s_{i}$

$a_{i}\left( x_{i} \right) = 1 - \left( \frac{x_{i} - s_{i}}{1 - s_{i}} \right)^{2}$
.. if \... $x_{i} \geq s_{i}$

The figure below illustrates the marginal values for both charging and
discharging for a hydrogen store and a compressed air energy store where
$r_{i} = 0.1$ and $s_{i} = 0.9$ in both cases. Choosing values of
$r_{i}$ and $s_{i}$ closer to 0.5 would lead to the store becoming "more
conservative" in its attempts to stay away from the extremes of being
full or empty.

![A graph with numbers and lines Description automatically
generated](media/image1.png){width="6.268055555555556in"
height="2.776388888888889in"}

*\[1\] Zachary, S. Scheduling and dimensioning of heterogeneous energy
stores with application to future GB storage needs. In review.
<https://arxiv.org/abs/2112.00102>.*
