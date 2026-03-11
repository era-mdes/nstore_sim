/*
 * calc_powers_c.c  --  MEX/oct implementation of calc_powers.m
 *
 * Translates the core logic of calc_powers.m into C for speed.
 * Implements the FST_DS==0, XC_OK==0 case (no foresight, no cross-charging).
 * If NStore_sim detects FST_DS>0 or XC_OK>0 it falls back to the M version.
 *
 * Build (from the mex_extensions directory):
 *   mex calc_powers_c.c -lm          % produces calc_powers_c.mex
 *   mkoctfile --mex calc_powers_c.c  % alternative for Octave
 *
 * Calling convention (identical to calc_powers.m):
 *   [powers, powers_xc] = calc_powers_c(Supply_CA, Demand_CA, ihrs, xvec, Storz, NSSm_opts)
 *
 *   Supply_CA  : cell array of supply vectors  (first cell = full-res)
 *   Demand_CA  : cell array of demand vectors  (first cell = full-res)
 *   ihrs       : current hour index (1-based, Octave convention)
 *   xvec       : current fill levels, column vector (nsto x 1)
 *   Storz      : store parameter matrix (nsto x 10)
 *                col 1  rated input power  (GW)
 *                col 2  rated output power (GW)
 *                col 3  storage capacity   (GWh)
 *                col 4  round-trip efficiency
 *                col 5  self-discharge rate (hr^-1)
 *                col 6  at  -- lower NDfill threshold
 *                col 7  bt  -- upper NDfill threshold
 *                cols 8-10 not used here
 *   NSSm_opts  : options struct (accepted for interface compatibility; not read)
 *
 *   powers     : power into each store, column vector (nsto x 1)
 *   powers_xc  : cross-charging powers, always zero (not implemented in C)
 *
 * --------------------------------------------------------------------------
 * Correspondence with M source files:
 *   get_attrctvnss.m  -->  get_attrctvnss() below
 *   calc_powrs_c.m    -->  do_charging()    below
 *   calc_powrs_d.m    -->  do_discharging() below
 * --------------------------------------------------------------------------
 */

#include "mex.h"
#include <math.h>
#include <stdlib.h>
#include <string.h>

/* =========================================================================
 * get_attrctvnss
 *
 * Computes the "attractiveness" scalar for each store from its
 * non-dimensionalised fill level xt[i], with thresholds rtv[i] (at) and
 * stv[i] (bt).  Mirrors get_attrctvnss.m exactly.
 *
 *   xt  in [0, rtv]     -> value > 1   (store wants charging)
 *   xt  in [rtv, stv]   -> value = 1   (neutral)
 *   xt  in [stv, 1]     -> value in [0,1) (store resists charging)
 * ========================================================================= */
static void get_attrctvnss(const double *xt,
                            const double *rtv,
                            const double *stv,
                            double       *values,
                            int           n)
{
    const double epsilo = 1e-4;
    int i;
    for (i = 0; i < n; i++) {
        double x = xt[i];
        double r = rtv[i];
        double s = stv[i];
        if (x < r) {
            /* quadratic: f_xt = 1 - ((r-x)/r)^2,  value = (1+eps)/(eps+f_xt) */
            double ratio = (r > 0.0) ? ((r - x) / r) : 0.0;
            double f_xt  = 1.0 - ratio * ratio;
            values[i]    = (1.0 + epsilo) / (epsilo + f_xt);
        } else if (x > s) {
            /* quadratic: vec3 = 1 - ((x-s)/(1-s))^2 */
            double denom = 1.0 - s;
            double t     = (denom != 0.0) ? ((x - s) / denom) : 0.0;
            values[i]    = 1.0 - t * t;
        } else {
            values[i] = 1.0;
        }
    }
}

/* =========================================================================
 * argsort helpers  (insertion sort -- nsto is always very small)
 *
 * argsort_desc: prio[0] has index of the LARGEST value  (charging order)
 * argsort_asc:  prio[0] has index of the SMALLEST value (discharging order)
 * ========================================================================= */
static void argsort_desc(const double *vals, int *prio, int n)
{
    int i, j, ki;
    double kv;
    for (i = 0; i < n; i++) prio[i] = i;
    for (i = 1; i < n; i++) {
        ki = prio[i]; kv = vals[ki];
        j  = i - 1;
        while (j >= 0 && vals[prio[j]] < kv) { prio[j+1] = prio[j]; j--; }
        prio[j+1] = ki;
    }
}

static void argsort_asc(const double *vals, int *prio, int n)
{
    int i, j, ki;
    double kv;
    for (i = 0; i < n; i++) prio[i] = i;
    for (i = 1; i < n; i++) {
        ki = prio[i]; kv = vals[ki];
        j  = i - 1;
        while (j >= 0 && vals[prio[j]] > kv) { prio[j+1] = prio[j]; j--; }
        prio[j+1] = ki;
    }
}

/* =========================================================================
 * do_charging  --  mirrors calc_powrs_c.m
 *
 * Distributes Pnet (>0) among stores in priority order (prio_c).
 * Each store takes as much as its input-power rating and headroom allow.
 * headroom = (capacity - fill) / efficiency  (power equivalent of space left)
 * ========================================================================= */
static void do_charging(double        Pnet,
                        const double *xvec_tmp,
                        const double *SCvec,
                        const double *PIvec,
                        const double *effvec,
                        const int    *prio_c,
                        int           nsto,
                        double       *powers)
{
    double P_rem = Pnet;
    int i;
    for (i = 0; i < nsto && P_rem > 0.0; i++) {
        int    s        = prio_c[i];
        double headroom = (effvec[s] > 0.0)
                          ? ((SCvec[s] - xvec_tmp[s]) / effvec[s])
                          : 0.0;
        double pt = PIvec[s];
        if (headroom < pt) pt = headroom;
        if (P_rem    < pt) pt = P_rem;
        if (pt < 0.0)      pt = 0.0;
        powers[s]  = pt;
        P_rem     -= pt;
    }
}

/* =========================================================================
 * do_discharging  --  mirrors calc_powrs_d.m
 *
 * Distributes the power deficit (-Pnet, >0) among stores in priority order.
 * Each store supplies as much as its output-power rating and fill allow.
 * ========================================================================= */
static void do_discharging(double        Pnet,
                           const double *xvec_tmp,
                           const double *POvec,
                           const int    *prio_d,
                           int           nsto,
                           double       *powers)
{
    double P_rem = -Pnet;   /* positive: power deficit to be met */
    int i;
    for (i = 0; i < nsto && P_rem > 0.0; i++) {
        int    s  = prio_d[i];
        double pt = POvec[s];
        if (xvec_tmp[s] < pt) pt = xvec_tmp[s];
        if (P_rem        < pt) pt = P_rem;
        if (pt < 0.0)          pt = 0.0;
        powers[s]  = -pt;
        P_rem     -= pt;
    }
}

/* =========================================================================
 * mexFunction  --  entry point
 * ========================================================================= */
void mexFunction(int nlhs,       mxArray *plhs[],
                 int nrhs, const mxArray *prhs[])
{
    /* ----- argument checks ----- */
    if (nrhs != 6)
        mexErrMsgIdAndTxt("calc_powers_c:nargin",
                          "calc_powers_c requires exactly 6 inputs.");
    if (nlhs > 2)
        mexErrMsgIdAndTxt("calc_powers_c:nargout",
                          "calc_powers_c returns at most 2 outputs.");

    /* ----- ihrs: 1-based Octave index -> 0-based C index ----- */
    int ihrs0 = (int)mxGetScalar(prhs[2]) - 1;

    /* ----- Supply/Demand: first cell element (full-resolution) ----- */
    const mxArray *sup_cell = mxGetCell(prhs[0], 0);
    const mxArray *dem_cell = mxGetCell(prhs[1], 0);
    if (!sup_cell || !dem_cell)
        mexErrMsgIdAndTxt("calc_powers_c:cellaccess",
                          "Supply_CA or Demand_CA first cell is empty.");
    const double *Supply1 = mxGetPr(sup_cell);
    const double *Demand1 = mxGetPr(dem_cell);
    double Pnet = Supply1[ihrs0] - Demand1[ihrs0];

    /* ----- xvec (nsto x 1) ----- */
    const double *xvec = mxGetPr(prhs[3]);
    int nsto = (int)mxGetM(prhs[3]);

    /* ----- Storz (nsto x 10), column-major storage ----- */
    /* element [row r, col c] (0-based) lives at index c*nsto + r        */
    const double *Storz = mxGetPr(prhs[4]);
    const double *PIvec  = Storz + 0*nsto;   /* col 1: rated input power  */
    const double *POvec  = Storz + 1*nsto;   /* col 2: rated output power */
    const double *SCvec  = Storz + 2*nsto;   /* col 3: capacity           */
    const double *effvec = Storz + 3*nsto;   /* col 4: round-trip eff.    */
    const double *dschrt = Storz + 4*nsto;   /* col 5: self-discharge rate*/
    const double *atvec  = Storz + 5*nsto;   /* col 6: lower ND threshold */
    const double *btvec  = Storz + 6*nsto;   /* col 7: upper ND threshold */
    /* cols 8-10 (init fill, foresight priority, downsample) not needed   */

    /* ----- temporaries ----- */
    double *xvec_tmp   = (double*)mxMalloc(nsto * sizeof(double));
    double *NDFills    = (double*)mxMalloc(nsto * sizeof(double));
    double *attrctvnss = (double*)mxMalloc(nsto * sizeof(double));
    double *rtevec     = (double*)mxMalloc(nsto * sizeof(double));
    double *mvchg      = (double*)mxMalloc(nsto * sizeof(double));
    double *mvdchg     = (double*)mxMalloc(nsto * sizeof(double));
    int    *prio_c     = (int*)   mxMalloc(nsto * sizeof(int));
    int    *prio_d     = (int*)   mxMalloc(nsto * sizeof(int));

    int i;

    /* xvec_tmp = xvec .* (1 - dschrt)  -- self-discharge adjustment     */
    /* rtevec   = sqrt(effvec)                                            */
    for (i = 0; i < nsto; i++) {
        xvec_tmp[i] = xvec[i] * (1.0 - dschrt[i]);
        rtevec[i]   = sqrt(effvec[i]);
    }

    /* NDFills = xvec_tmp ./ SCvec  -- non-dimensionalised fill levels    */
    /* (xvec_F == xvec_tmp because FST_DS == 0: no foresight adjustment)  */
    for (i = 0; i < nsto; i++)
        NDFills[i] = (SCvec[i] > 0.0) ? (xvec_tmp[i] / SCvec[i]) : 0.0;

    /* attractiveness values */
    get_attrctvnss(NDFills, atvec, btvec, attrctvnss, nsto);

    /* marginal values for charging and discharging */
    for (i = 0; i < nsto; i++) {
        mvchg[i]  = attrctvnss[i] * rtevec[i];   /* marg_vals_chg  */
        mvdchg[i] = attrctvnss[i] / rtevec[i];   /* marg_vals_dchg */
    }

    /* sorting priorities:
     *   prio_c: sort(1000 - mvchg) ascending  =>  mvchg descending
     *           (most attractive for charging comes first)
     *   prio_d: sort(mvdchg) ascending
     *           (fullest stores, lowest marginal value, discharge first)
     */
    argsort_desc(mvchg,  prio_c, nsto);
    argsort_asc (mvdchg, prio_d, nsto);

    /* ----- create output arrays (zero-initialised) ----- */
    plhs[0] = mxCreateDoubleMatrix(nsto, 1, mxREAL);
    double *powers = mxGetPr(plhs[0]);

    if (nlhs > 1) {
        /* powers_xc is zero: cross-charging not implemented in C version */
        plhs[1] = mxCreateDoubleMatrix(nsto, 1, mxREAL);
    }

    /* ----- dispatch ----- */
    if (Pnet > 0.0)
        do_charging   (Pnet, xvec_tmp, SCvec, PIvec, effvec, prio_c, nsto, powers);
    else if (Pnet < 0.0)
        do_discharging(Pnet, xvec_tmp, POvec, prio_d, nsto, powers);
    /* Pnet == 0.0: powers remain zero */

    /* ----- free temporaries ----- */
    mxFree(xvec_tmp);
    mxFree(NDFills);
    mxFree(attrctvnss);
    mxFree(rtevec);
    mxFree(mvchg);
    mxFree(mvdchg);
    mxFree(prio_c);
    mxFree(prio_d);
}
