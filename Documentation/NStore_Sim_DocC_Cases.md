***NStore_sim v2.2***

*Multi-Store Simulation of (single-node) energy systems.*

*Examples in release version.* Seamus Garvey, November 2023*\
*

**[§1 Introduction to the examples:]{.underline}** In order to
illustrate the operation of the code effectively, a number of example
cases are presented. All of these examples are based on the same set of
data for demand and (normalised) supply. At present, the data being used
for demand and (normalised) supply is identical to that used in the
study about largescale long-duration energy storage led by Prof. Sir
Chris Llewellyn Smith and published by the Royal Society[^1]. This data
comprises a record of length 37 years (324,360 hours). The demand data
is made up of 37 identical years of demand whilst the supply data uses
real historical data (sourced from Ninja Renewables -- full details are
in the Royal Society report^1^).

The examples fall into two categories: (i) Partial analyses that simply
illustrate aspects of the operation of the \[*NStore_sim*\] code and
(ii) Full optimisations that produce (near) minimum-cost solutions given
details about what storage technologies are available for use and what
cost and performance properties those have.

Maintaining consistency with the other documentation, the suite of code
is referred to as \[*NStore_sim*\] and filenames representing blocks of
code are presented between chevrons. Examples of these filenames include
\<*find_SFmin.m*\> and \<*scale_CA.m*\>. Data-files are denoted
similarly except that those end with the suffix \<*.mat*\> rather than
with \<*.m*\>. Folders are also denoted similarly and these can be
distinguished by the fact that no suffix is present.

All of the partial analyses are held in a single folder called
\<*Demos*\> and each one of these partial analyses employs the same
basic set of store data. Each one of the separate full optimisations is
given its own folder and these are named \<*Case_01*\> \<*Case_02*\>,
\<*Case_03*\>, ... etc.

**[§2 The Partial Analyses (*Demonstrations*):]{.underline}** As noted
above, each one of these is represented within the folder called
\<*Demos*\> and each one begins in the same way -- by preparing the data
for supply and demand and for describing the three stores. Since all of
the partial analyses start in the same way, a separate small script
called \<*prep_demo.m*\> is present that sets up the problem.

At this time, three separate demonstrations are present.

**\<*demo_00.m* \>** This introduces some of the lowest level
functionality within \[*NStore_sim*\]. The script sets up the
information describing the demand and (normalised) supply trajectories
and describing a specific set of stores. The rated input power, rated
output power and energy storage capacity are pre-set for each one of
these stores and these do not change. The script loops through a large
set of over-generation factors varying from $x = 1.0$ to $x = 1.5$ and
for each separate value, it plots the trajectory of store fill levels
for each of three stores. At each separate over-generation factor, we
record the total unmet demand, the total amount of energy curtailed, the
minimum "slack" available at every hour and the total amount of energy
disposed of in losses.

A slight variation of \<*demo_00.m*\> creates a "movie" of the fill
levels that can be played at a meaningful refresh-rate and this "movie"
shows how the trajectories of fill level change from being predominantly
empty (at the low levels of over-generation) to predominantly full (at
higher levels of over-generation). Certain aspects of the behaviour of
the scheduling algorithm are evident from this movie. The code for
creating the movie is not present in \<*demo_00.m*\> - but the movie
itself is present in AVI format as \<*demo_00_movie.avi*\>.

**\<*demo_01.m*\>** This script introduces the usage of function
\<*find_SFmin.m*\> for determining the minimum level of over-generation
(sometimes referred to in the code as the *supply factor*) that provides
an energy system that "works". Script \<*demo_01.m*\> makes clear that
\[*NStore_sim*\] caters for two different possible criteria for what it
means for the system to "work". One criterion is that the total unmet
demand does not exceed a specified threshold value (100GWh is used for
that threshold value in that case). The second criterion is that a
minimum level of "slack" should be available at every single hour (2GW
is the level required).

The script shows that we obtain a slightly higher estimate of the
over-generation factor for the second criterion than we obtain for the
first -- as we would expect. \<*demo_01.m*\> also makes it plain how the
calculation works. The calculation works in the same way irrespective of
which criterion is being applied and it has two main phases: (a) it
first uses interval-bisection to capture a set of (x-y) data-points and
then (b) a cubic polynomial function is fitted to that data (with a
strong weighting towards the points that are close to where the solution
will lie). Then one suitable root of that cubic polynomial is found and
this produces the answer. \<*demo_01.m*\> plots the data-points and also
plots the cubic function. The reason for not simply relying on
interval-bisection is that there is some jitteriness in the (x-y)
data-points because of the way that that the scheduling algorithm works
(it contains "if statements").

**\<*demo_02.m*\>** This script shows how \[*NStore_sim*\] can do a
sweep over a 2-D space of parameters (input power and storage capacity
for a hydrogen store) and discover the minimum over-generation factor
for each combination of factors in that space. This produces a figure
similar to Figure 12 in the R-S report.

**[§3 The Example Cases:]{.underline}** Eighteen different example cases
are presently prepared. These are described individually below.

**\<*case_01.m*\>** This script sets up and solves the problem of
optimising the system design for a system comprising only one storage
facility -- based on hydrogen. Once the process has begun, the progress
can be monitored by another instance of MATLAB running either on the
same computer or on a different machine using the script called
\<*monitor.m*\>. The cost of renewables for this example was set at
£45/MWh.

**\<*case_02.m*\>** This script sets up and solves the problem of
optimising the system design for a system comprising two storage
facilities -- one based on hydrogen and the second based on ACAES. Once
the process has begun, the progress can be monitored by another instance
of MATLAB running either on the same computer or on a different machine
using the script called \<*monitor.m*\>. The cost of renewables for this
example is set at £45/MWh.

**\<*case_03.m*\>** This script sets up and solves the problem of
optimising the system design for a system comprising three storage
facilities; (i) one based on hydrogen, (ii) one based on ACAES and (iii)
one based on Wind Integrated Storage. Once the process has begun, the
progress can be monitored by another instance of MATLAB running either
on the same computer or on a different machine using the script called
\<*monitor.m*\>. The cost of renewables for this example is set at
£45/MWh.

**\<*case_04.m*\>** This script sets up and solves the problem of
optimising the system design for a system comprising four storage
facilities; (i) one based on hydrogen, (ii) one based on ACAES, (iii)
one based on Wind Integrated Storage and (iv) one based on batteries.
Once the process has begun, the progress can be monitored by another
instance of MATLAB running either on the same computer or on a different
machine using the script called \<*monitor.m*\>. The cost of renewables
for this example is set at £45/MWh.

**\<*case_05.m*\>** This script sets up and solves the problem of
optimising the system design for a system comprising only one storage
facility -- based on ACAES (adiabatic compressed air energy storage).
Once the process has begun, the progress can be monitored by another
instance of MATLAB running either on the same computer or on a different
machine using the script called \<*monitor.m*\>. The cost of renewables
for this example was set at £45/MWh.

**\<*case_06.m*\>** This script sets up and solves the problem of
optimising the system design for a system comprising one storage
facility (based on storing hydrogen) and one *dispatchable generation*
provision. The hydrogen store has three parameters (input power, output
power and storage capacity) and the *dispatchable generation* provision
has only two parameters (output power and roundtrip efficiency). The
*dispatchable generation* has zero input power so it may seem strange at
first that we would be interested in parameterising the roundtrip
efficiency. The reason for this is that the roundtrip efficiency
determines at what stage priority for discharging shifts between the
different possible sources (the hydrogen storage unit or the
dispatchable generation in this case). A very low value of roundtrip
efficiency causes the dispatchable generation to be treated as the
source of last resort. Once the process has begun, the progress can be
monitored by another instance of MATLAB running either on the same
computer or on a different machine using the script called
\<*monitor.m*\>. The cost of renewables for this example was set at
£45/MWh.

**\<*case_11.m*\>** This script sets up and solves the problem of
optimising the system design for a system comprising only one storage
facility -- based on hydrogen. Once the process has begun, the progress
can be monitored by another instance of MATLAB running either on the
same computer or on a different machine using the script called
\<*monitor.m*\>. The cost of renewables for this example was set at
£40/MWh.

**\<*case_12.m*\>** This script sets up and solves the problem of
optimising the system design for a system comprising two storage
facilities -- one based on hydrogen and the second based on ACAES. Once
the process has begun, the progress can be monitored by another instance
of MATLAB running either on the same computer or on a different machine
using the script called \<*monitor.m*\>. The cost of renewables for this
example is set at £40/MWh.

**\<*case_13.m*\>** This script sets up and solves the problem of
optimising the system design for a system comprising three storage
facilities; (i) one based on hydrogen, (ii) one based on ACAES and (iii)
one based on Wind Integrated Storage. Once the process has begun, the
progress can be monitored by another instance of MATLAB running either
on the same computer or on a different machine using the script called
\<*monitor.m*\>. The cost of renewables for this example is set at
£40/MWh.

**\<*case_14.m*\>** This script sets up and solves the problem of
optimising the system design for a system comprising four storage
facilities; (i) one based on hydrogen, (ii) one based on ACAES, (iii)
one based on Wind Integrated Storage and (iv) one based on batteries.
Once the process has begun, the progress can be monitored by another
instance of MATLAB running either on the same computer or on a different
machine using the script called \<*monitor.m*\>. The cost of renewables
for this example is set at £40/MWh.

**\<*case_15.m*\>** This script sets up and solves the problem of
optimising the system design for a system comprising only one storage
facility -- based on ACAES (adiabatic compressed air energy storage).
Once the process has begun, the progress can be monitored by another
instance of MATLAB running either on the same computer or on a different
machine using the script called \<*monitor.m*\>. The cost of renewables
for this example was set at £40/MWh.

**\<*case_16.m*\>** This script sets up and solves the problem of
optimising the system design for a system comprising one storage
facility (based on storing hydrogen) and one *dispatchable generation*
provision. The hydrogen store has three parameters (input power, output
power and storage capacity) and the *dispatchable generation* provision
has only two parameters (output power and roundtrip efficiency). The
*dispatchable generation* has zero input power so it may seem strange at
first that we would be interested in parameterising the roundtrip
efficiency. The reason for this is that the roundtrip efficiency
determines at what stage priority for discharging shifts between the
different possible sources (the hydrogen storage unit or the
dispatchable generation in this case). A very low value of roundtrip
efficiency causes the dispatchable generation to be treated as the
source of last resort. Once the process has begun, the progress can be
monitored by another instance of MATLAB running either on the same
computer or on a different machine using the script called
\<*monitor.m*\>. The cost of renewables for this example was set at
£40/MWh.

**\<*case_21.m*\>** This script sets up and solves the problem of
optimising the system design for a system comprising only one storage
facility -- based on hydrogen. Once the process has begun, the progress
can be monitored by another instance of MATLAB running either on the
same computer or on a different machine using the script called
\<*monitor.m*\>. The cost of renewables for this example was set at
£40/MWh.

**\<*case_22.m*\>** This script sets up and solves the problem of
optimising the system design for a system comprising two storage
facilities -- one based on hydrogen and the second based on ACAES. Once
the process has begun, the progress can be monitored by another instance
of MATLAB running either on the same computer or on a different machine
using the script called \<*monitor.m*\>. The cost of renewables for this
example is set at £40/MWh.

**\<*case_23.m*\>** This script sets up and solves the problem of
optimising the system design for a system comprising three storage
facilities; (i) one based on hydrogen, (ii) one based on ACAES and (iii)
one based on Wind Integrated Storage. Once the process has begun, the
progress can be monitored by another instance of MATLAB running either
on the same computer or on a different machine using the script called
\<*monitor.m*\>. The cost of renewables for this example is set at
£40/MWh.

**\<*case_24.m*\>** This script sets up and solves the problem of
optimising the system design for a system comprising four storage
facilities; (i) one based on hydrogen, (ii) one based on ACAES, (iii)
one based on Wind Integrated Storage and (iv) one based on batteries.
Once the process has begun, the progress can be monitored by another
instance of MATLAB running either on the same computer or on a different
machine using the script called \<*monitor.m*\>. The cost of renewables
for this example is set at £40/MWh.

**\<*case_25.m*\>** This script sets up and solves the problem of
optimising the system design for a system comprising only one storage
facility -- based on ACAES (adiabatic compressed air energy storage).
Once the process has begun, the progress can be monitored by another
instance of MATLAB running either on the same computer or on a different
machine using the script called \<*monitor.m*\>. The cost of renewables
for this example was set at £35/MWh.

**\<*case_26.m*\>** This script sets up and solves the problem of
optimising the system design for a system comprising one storage
facility (based on storing hydrogen) and one *dispatchable generation*
provision. The hydrogen store has three parameters (input power, output
power and storage capacity) and the *dispatchable generation* provision
has only two parameters (output power and roundtrip efficiency). The
*dispatchable generation* has zero input power so it may seem strange at
first that we would be interested in parameterising the roundtrip
efficiency. The reason for this is that the roundtrip efficiency
determines at what stage priority for discharging shifts between the
different possible sources (the hydrogen storage unit or the
dispatchable generation in this case). A very low value of roundtrip
efficiency causes the dispatchable generation to be treated as the
source of last resort. Once the process has begun, the progress can be
monitored by another instance of MATLAB running either on the same
computer or on a different machine using the script called
\<*monitor.m*\>. The cost of renewables for this example was set at
£35/MWh.

[^1]: https://royalsociety.org/topics-policy/projects/low-carbon-energy-programme/large-scale-electricity-storage/
