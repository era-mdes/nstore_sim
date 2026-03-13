# NStore_sim

**Multi-Store Simulation of single-node energy systems.**

NStore_sim is a suite of MATLAB/Octave code units (scripts and functions) whose
primary function is to support users in finding cost-effective solutions for the
top-level energy system design problem.

> Originally developed at the [Energy Research Accelerator (ERA)](https://www.era.ac.uk/)
> and described at <https://www.era.ac.uk/resources/nstore_sim/>.

---

## Overview

The task of designing a cost-effective future Net-Zero energy system is complex.
Renewables (mainly wind turbines and photovoltaic panels) can now produce
zero-carbon electrical energy at costs lower than any other source, and electricity
is becoming the main energy carrier of the future. NStore_sim addresses the
top-level challenge of balancing demand for electricity with the availability of
resources to supply electricity across an entire country or region.

NStore_sim provides:

- A model of a **single-node** energy system with multiple electricity-in /
  electricity-out storage provisions.
- The ability to step through hourly time-series trajectories of supply and demand
  and to operate a set of stores in a **near-optimal** way to reconcile supply with
  demand.
- Tools to find the **minimum over-generation factor** required for a given storage
  configuration to produce an "acceptable" system.
- Tools to **optimise the combination** of storage and flexible generation
  parameters to minimise overall system cost.

NStore_sim is intended to bring transparency and clarity to the problem of energy
system design. It provides a tool for policy-makers and proponents as well as for
the energy consumer, taxpayer, and voter alike.

**DISCLAIMER:** NStore_sim is a gift to the Energy Storage community that may
potentially be helpful in decision-making. Users must take full responsibility for
all aspects of their own decision making and for checking both results and input
data.

---

## Repository structure

```
documentation/          Markdown and Word documentation
  NStore_Sim_DocA_overview.md     Overview and background
  NStore_Sim_DocB_code_units.md   Description of every code unit
  NStore_Sim_DocC_Cases.md        Description of supplied cases

scripts/                MATLAB/Octave source files
  NStore_sim.m          Core simulation function
  NSSm_fun.m            Objective function wrapper
  NSSm_fun_inv.m        Inverse objective function
  SysCost_Eval.m        System cost evaluation
  find_SFmin.m          Find minimum over-generation factor
  calc_cost.m           Cost calculation
  calc_powers.m         Power dispatch calculation
  ...                   (further utility scripts)

  case_01/ … case_26/   Pre-configured study cases (main_NN.m entry points)

  mex_extensions/       C MEX accelerator (see below)
    NStore_sim_c.c          Full C translation of NStore_sim.m
    NStore_sim_c.mex        Compiled MEX binary (Octave)
    build_mex_extensions.m  Build script
    benchmark_NStore_sim.m  Speed benchmark (M vs C)
```

> **Note:** the top-level directory names `scripts/` and `documentation/` use
> lower case.  The original ERA release used `Scripts/` and `Documentation/`.

---

## Getting started

### Requirements

- MATLAB **or** GNU Octave (tested with Octave 8+).
- A C compiler accessible to `mex` / `mkoctfile` if you wish to build the
  MEX extension (optional but recommended for large runs).

### Running a case

1. Clone the repository and start MATLAB or Octave.
2. Navigate into `scripts/` and open the relevant case directory, e.g.
   `case_01/`.
3. Run the case entry-point script:

   ```matlab
   cd scripts/case_01
   main_01
   ```

---

## MEX acceleration

This repository adds a **C MEX extension** that reimplements the entire
`NStore_sim` simulation loop in C, providing a substantial speed-up for
large-scale or optimisation runs. The extension is located in
`scripts/mex_extensions/`.

### What is accelerated

`NStore_sim_c.c` is a complete, standalone C translation of `NStore_sim.m`,
including all sub-functions:

| MATLAB source       | C equivalent             |
|---------------------|--------------------------|
| `NStore_sim.m`      | `mexFunction` (main loop)|
| `get_attrctvnss.m`  | `get_attrctvnss_vec()`   |
| `calc_powrs_c.m`    | `do_charging()`          |
| `calc_powrs_d.m`    | `do_discharging()`       |
| `calc_powrs_xc.m`   | `do_cross_charging()`    |
| `get_x_futr.m`      | `get_x_futr_c()`         |
| `check_xlims.m`     | `check_xlims_c()`        |

The calling convention is identical to `NStore_sim.m`:

```matlab
[Xmat, Pmat, Lmat, Dmat, Uvec, Cvec, Svec] = ...
    NStore_sim_c(Supply_CA, Demand_CA, Storz, NSSm_opts)
```

### Building the MEX extension (Octave)

```matlab
cd scripts/mex_extensions
build_mex_extensions
```

This calls `mkoctfile --mex NStore_sim_c.c -lm` and produces
`NStore_sim_c.mex`. A pre-built binary is included in the repository.

### Enabling the C extension

Set `Use_MEX_full = 1` in the `NSSm_opts` struct before calling
`NStore_sim`. The function will automatically delegate to `NStore_sim_c`
when the compiled binary is on the path:

```matlab
NSSm_opts.Use_MEX_full = 1;
[Xmat, Pmat, Lmat, Dmat, Uvec, Cvec, Svec] = ...
    NStore_sim(Supply_CA, Demand_CA, Storz, NSSm_opts);
```

Add `scripts/mex_extensions` to the Octave/MATLAB path if the `.mex` file is
not already on it:

```matlab
addpath('scripts/mex_extensions')
```

### Benchmarking

A benchmark script is provided to compare pure-M and full-C-MEX performance
on the `case_01` dataset:

```matlab
cd scripts/mex_extensions
benchmark_NStore_sim
```

---

## Documentation

Full documentation is provided in `documentation/`:

- [NStore_Sim_DocA_overview.md](documentation/NStore_Sim_DocA_overview.md) —
  background, notation, and description of the core capability.
- [NStore_Sim_DocB_code_units.md](documentation/NStore_Sim_DocB_code_units.md) —
  detailed description of every code unit.
- [NStore_Sim_DocC_Cases.md](documentation/NStore_Sim_DocC_Cases.md) —
  description of the supplied study cases.

Additional resources (slides and videos) are available on the
[ERA NStore_sim page](https://www.era.ac.uk/resources/nstore_sim/).

---

## Licence

NStore_sim is made available as a gift to the energy storage community by the
[Energy Research Accelerator](https://www.era.ac.uk/). Please check the
disclaimer in `scripts/A_disclaimer_&_vrsn_2p2.docx` for full terms.
