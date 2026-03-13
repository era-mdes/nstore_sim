/*
 * NStore_sim_c.c  --  Full C MEX translation of NStore_sim.m
 *
 * Implements the complete NStore_sim simulation loop in C, including all
 * sub-functions: get_attrctvnss, calc_powrs_c, calc_powrs_d,
 * calc_powrs_xc, get_x_futr, and check_xlims.
 *
 * Build (from the mex_extensions directory):
 *   mkoctfile --mex NStore_sim_c.c -lm
 *
 * Calling convention - identical to NStore_sim.m:
 *   [Xmat, Pmat, Lmat, Dmat, Uvec, Cvec, Svec] = ...
 *       NStore_sim_c(Supply_CA, Demand_CA, Storz, NSSm_opts)
 *
 * Inputs:
 *   Supply_CA  : cell array. {1} = full-res supply (nhrs x 1).
 *                {k+1} = downsampled supply for store k (for foresight).
 *   Demand_CA  : same structure as Supply_CA for demand.
 *   Storz      : nsto x 10 double matrix (column-major).
 *                col 1  rated input power  (GW)
 *                col 2  rated output power (GW)
 *                col 3  storage capacity   (GWh)
 *                col 4  round-trip efficiency
 *                col 5  self-discharge rate (/hr)
 *                col 6  at  -- lower ND-fill threshold for attractiveness
 *                col 7  bt  -- upper ND-fill threshold for attractiveness
 *                col 8  initial fill fraction
 *                col 9  foresight priority (proportionate duty)
 *                col 10 down-sampling ratio
 *   NSSm_opts  : struct with fields:
 *                XC_OK    - cross-charging enabled (0/1)
 *                FST_DS   - foresight steps (0 = no foresight)
 *                Rept_Int - progress reporting interval (hours)
 *
 * Outputs:
 *   Xmat  nhrs x nsto  store fill levels at end of each hour (GWh)
 *   Pmat  nhrs x nsto  power into each store (GW)
 *   Lmat  nhrs x nsto  input losses (GW)
 *   Dmat  nhrs x nsto  self-discharge losses (GW)
 *   Uvec  nhrs x 1     unmet demand (GW)
 *   Cvec  nhrs x 1     curtailed power (GW)
 *   Svec  nhrs x 1     system slack (GW)
 *
 * -------------------------------------------------------------------------
 * Correspondence with original M source:
 *   NStore_sim.m        --> mexFunction (main loop)
 *   get_attrctvnss.m    --> get_attrctvnss_vec()
 *   calc_powrs_c.m      --> do_charging()
 *   calc_powrs_d.m      --> do_discharging()
 *   calc_powrs_xc.m     --> do_cross_charging()
 *   get_x_futr.m        --> get_x_futr_c()
 *   check_xlims.m       --> check_xlims_c()   (no pause; prints warning)
 *   backspac.m          --> progress via \r
 * -------------------------------------------------------------------------
 */

#include "mex.h"
#include <math.h>
#include <stdlib.h>
#include <string.h>
#include <stdio.h>

/* =========================================================================
 * Convenience: read a scalar double field from a struct mxArray.
 * Returns defval if field is absent or empty.
 * ========================================================================= */
static double get_struct_scalar(const mxArray *s, const char *field, double defval)
{
    mxArray *f = mxGetField(s, 0, field);
    if (!f || mxIsEmpty(f)) return defval;
    return mxGetScalar(f);
}

/* =========================================================================
 * get_attrctvnss_vec  --  mirrors get_attrctvnss.m
 *
 * For each store i, computes a scalar "attractiveness" from the
 * non-dimensionalised fill level xt[i], with thresholds rtv[i] (at)
 * and stv[i] (bt).
 *
 *   xt in [0, rtv]   -> value > 1  (encourages charging)
 *   xt in [rtv, stv] -> value = 1  (neutral)
 *   xt in [stv, 1]   -> value in [0,1)  (discourages charging)
 * ========================================================================= */
static void get_attrctvnss_vec(const double *xt, const double *rtv,
                                const double *stv, double *values, int n)
{
    static const double epsilo = 1e-4;
    int i;
    for (i = 0; i < n; i++) {
        double x = xt[i], r = rtv[i], s = stv[i];
        if (x < r) {
            double ratio = (r > 0.0) ? (r - x) / r : 0.0;
            double f_xt  = 1.0 - ratio * ratio;
            values[i]    = (1.0 + epsilo) / (epsilo + f_xt);
        } else if (x > s) {
            double denom = 1.0 - s;
            double t     = (denom != 0.0) ? (x - s) / denom : 0.0;
            values[i]    = 1.0 - t * t;
        } else {
            values[i] = 1.0;
        }
    }
}

/* =========================================================================
 * Insertion-sort helpers.  nsto is always very small (1-10 typically).
 *
 * argsort_desc: prio[0] is index of largest value  (charging priority)
 * argsort_asc:  prio[0] is index of smallest value (discharging priority)
 * ========================================================================= */
static void argsort_desc(const double *vals, int *prio, int n)
{
    int i, j, ki;
    for (i = 0; i < n; i++) prio[i] = i;
    for (i = 1; i < n; i++) {
        ki = prio[i];
        double kv = vals[ki];
        j = i - 1;
        while (j >= 0 && vals[prio[j]] < kv) { prio[j+1] = prio[j]; j--; }
        prio[j+1] = ki;
    }
}

static void argsort_asc(const double *vals, int *prio, int n)
{
    int i, j, ki;
    for (i = 0; i < n; i++) prio[i] = i;
    for (i = 1; i < n; i++) {
        ki = prio[i];
        double kv = vals[ki];
        j = i - 1;
        while (j >= 0 && vals[prio[j]] > kv) { prio[j+1] = prio[j]; j--; }
        prio[j+1] = ki;
    }
}

/* =========================================================================
 * do_charging  --  mirrors calc_powrs_c.m
 *
 * Distributes Pnet (> 0) among stores in priority order prio_c[].
 * headroom = (capacity - fill) / efficiency  (power-equivalent space left)
 * Each store takes min(rated_input, headroom, P_remaining).
 * ========================================================================= */
static void do_charging(double Pnet, const double *xvec_tmp,
                        const double *SCvec, const double *PIvec,
                        const double *effvec, const int *prio_c,
                        int nsto, double *powers)
{
    double P_rem = Pnet;
    int i;
    for (i = 0; i < nsto && P_rem > 0.0; i++) {
        int    s        = prio_c[i];
        double headroom = (effvec[s] > 0.0)
                          ? (SCvec[s] - xvec_tmp[s]) / effvec[s] : 0.0;
        double pt = PIvec[s];
        if (headroom < pt) pt = headroom;
        if (P_rem    < pt) pt = P_rem;
        if (pt < 0.0)      pt = 0.0;
        powers[s] = pt;
        P_rem    -= pt;
    }
}

/* =========================================================================
 * do_discharging  --  mirrors calc_powrs_d.m
 *
 * Distributes the deficit (-Pnet, > 0) among stores in priority order.
 * Each store supplies min(rated_output, fill, P_remaining); power returned
 * is negative (power flowing out of store into grid).
 * ========================================================================= */
static void do_discharging(double Pnet, const double *xvec_tmp,
                            const double *POvec, const int *prio_d,
                            int nsto, double *powers)
{
    double P_rem = -Pnet;   /* positive: deficit to be met */
    int i;
    for (i = 0; i < nsto && P_rem > 0.0; i++) {
        int    s  = prio_d[i];
        double pt = POvec[s];
        if (xvec_tmp[s] < pt) pt = xvec_tmp[s];
        if (P_rem        < pt) pt = P_rem;
        if (pt < 0.0)          pt = 0.0;
        powers[s] = -pt;
        P_rem    -= pt;
    }
}

/* =========================================================================
 * do_cross_charging  --  mirrors calc_powrs_xc.m
 *
 * After primary charge/discharge, moves energy between stores when that
 * increases total value (attractiveness gain on receiver > loss on donor).
 * powers_xc accumulates the cross-charge power increments.
 * ========================================================================= */
static void do_cross_charging(const double *powers_in, const double *xvec_upd,
                               const double *Storz, int nsto,
                               const double *mrg_vals_c, const double *mrg_vals_d,
                               const int *prio_c, const int *prio_d,
                               double *powers_xc)
{
    /* working copies that get modified during the XC search */
    double *powerz = (double*)mxMalloc(nsto * sizeof(double));
    double *xvcz   = (double*)mxMalloc(nsto * sizeof(double));
    double *mvct   = (double*)mxMalloc(nsto * sizeof(double));
    double *mvdt   = (double*)mxMalloc(nsto * sizeof(double));

    memcpy(powerz, powers_in,  nsto * sizeof(double));
    memcpy(xvcz,   xvec_upd,   nsto * sizeof(double));
    memcpy(mvct,   mrg_vals_c, nsto * sizeof(double));
    memcpy(mvdt,   mrg_vals_d, nsto * sizeof(double));
    memset(powers_xc, 0, nsto * sizeof(double));

    /* "xbig" -- a marginal value that is deliberately very large */
    double xbig = 0.0;
    int i;
    for (i = 0; i < nsto; i++) if (mvct[i] > xbig) xbig = mvct[i];
    xbig *= 2.0;

    /* Storz column pointers (0-based columns) */
    const double *PIvec  = Storz + 0 * nsto;   /* col 1: rated input power  */
    const double *POvec  = Storz + 1 * nsto;   /* col 2: rated output power */
    const double *SCvec  = Storz + 2 * nsto;   /* col 3: capacity           */
    const double *effvec = Storz + 3 * nsto;   /* col 4: round-trip eff.    */

    int idx_c = 0, idx_d = 0;
    int jdx_c = prio_c[0], jdx_d = prio_d[0];

    while (mvct[jdx_c] > mvdt[jdx_d]) {
        /* charging-side limit */
        double hr_Ec = (effvec[jdx_c] > 0.0)
                       ? (SCvec[jdx_c] - xvcz[jdx_c]) / effvec[jdx_c] : 0.0;
        double hr_Pc = PIvec[jdx_c] - powerz[jdx_c];
        double pt_c  = hr_Ec < hr_Pc ? hr_Ec : hr_Pc;
        if (pt_c < 0.0) pt_c = 0.0;

        /* discharging-side limit */
        double hr_Ed = xvcz[jdx_d];
        double hr_Pd = POvec[jdx_d] + powerz[jdx_d];
        double pt_d  = hr_Ed < hr_Pd ? hr_Ed : hr_Pd;
        if (pt_d < 0.0) pt_d = 0.0;

        double pt;
        if (pt_c < pt_d) {              /* charging side is the bottleneck */
            pt = pt_c;
            mvct[jdx_c] = 0.0;         /* store no longer attractive for charging */
            idx_c++;
            if (idx_c >= nsto) idx_c = nsto - 1;
        } else {                        /* discharging side is the bottleneck */
            pt = pt_d;
            mvdt[jdx_d] = xbig;        /* store no longer attractive for discharging */
            idx_d++;
            if (idx_d >= nsto) idx_d = nsto - 1;
        }

        /* apply the cross-charge increment */
        xvcz[jdx_c]      += pt * effvec[jdx_c];
        xvcz[jdx_d]      -= pt;
        powerz[jdx_c]    += pt;
        powerz[jdx_d]    -= pt;
        powers_xc[jdx_c] += pt;
        powers_xc[jdx_d] -= pt;

        jdx_c = prio_c[idx_c];
        jdx_d = prio_d[idx_d];
    }

    mxFree(powerz); mxFree(xvcz); mxFree(mvct); mxFree(mvdt);
}

/* =========================================================================
 * get_x_futr_c  --  mirrors get_x_futr.m
 *
 * Computes the projected future fill level of store iSto0 (0-based) given
 * an expected energy differential Delta_E over the next DS_rat hours.
 * Used only when FST_DS > 0.
 * ========================================================================= */
static double get_x_futr_c(const double *xvec_tmp, const double *Storz,
                             int iSto0, double DS_rat, double Delta_E, int nsto)
{
    const double *PIvec  = Storz + 0 * nsto;   /* col 1 */
    const double *POvec  = Storz + 1 * nsto;   /* col 2 */
    const double *SCvec  = Storz + 2 * nsto;   /* col 3 */
    const double *effvec = Storz + 3 * nsto;   /* col 4 */
    const double *propcd = Storz + 8 * nsto;   /* col 9: foresight priority */

    double x_i = xvec_tmp[iSto0];

    /* tt = propcd[iSto0] / sum(propcd[iSto0 .. nsto-1]) */
    double sum_prop = 0.0;
    int i;
    for (i = iSto0; i < nsto; i++) sum_prop += propcd[i];
    double tt = (sum_prop > 0.0) ? propcd[iSto0] / sum_prop : 0.0;

    if (Delta_E > 0.0) {
        double tx = DS_rat * PIvec[iSto0];
        double ty = (effvec[iSto0] > 0.0)
                    ? (SCvec[iSto0] - x_i) / effvec[iSto0] : 0.0;
        double tz = Delta_E * tt;
        double tw = tx; if (ty < tw) tw = ty; if (tz < tw) tw = tz;
        x_i += tw * effvec[iSto0];
    } else {
        double tx = DS_rat * POvec[iSto0];
        double ty = x_i;
        double tz = -Delta_E * tt;
        double tw = tx; if (ty < tw) tw = ty; if (tz < tw) tw = tz;
        x_i -= tw;
    }
    return x_i;
}

/* =========================================================================
 * check_xlims_c  --  mirrors check_xlims.m
 *
 * Checks that no store fill level is outside [0, capacity].
 * Prints a warning (but does not pause) if a violation is found.
 * Returns the count of violations (0 = all OK).
 * ========================================================================= */
static int check_xlims_c(int ihrs1, const double *xvec, const double *SCvec,
                           int nsto)
{
    static const double tol = 1e-12;
    int iok = 0, i;
    for (i = 0; i < nsto; i++) {
        if (xvec[i] < -SCvec[i] * tol || xvec[i] > SCvec[i] * (1.0 + tol))
            iok++;
    }
    if (iok > 0)
        mexPrintf(" <NStore_sim_c>: out-of-bounds fill at hr #%d (%d violation(s))\n",
                  ihrs1, iok);
    return iok;
}

/* =========================================================================
 * mexFunction  --  entry point
 * ========================================================================= */
void mexFunction(int nlhs, mxArray *plhs[], int nrhs, const mxArray *prhs[])
{
    /* ----- argument checks ----- */
    if (nrhs != 4)
        mexErrMsgIdAndTxt("NStore_sim_c:nargin",
                          "NStore_sim_c requires exactly 4 inputs.");
    if (nlhs > 7)
        mexErrMsgIdAndTxt("NStore_sim_c:nargout",
                          "NStore_sim_c returns at most 7 outputs.");

    /* ----- unpack NSSm_opts struct ----- */
    const mxArray *opts = prhs[3];
    int xc_ok    = (int)get_struct_scalar(opts, "XC_OK",    0.0);
    int fst_ds   = (int)get_struct_scalar(opts, "FST_DS",   0.0);
    int rept_int = (int)get_struct_scalar(opts, "Rept_Int", 40000.0);

    /* ----- unpack Supply_CA{1} and Demand_CA{1} (full-resolution vectors) ----- */
    const mxArray *sup_cell1 = mxGetCell(prhs[0], 0);
    const mxArray *dem_cell1 = mxGetCell(prhs[1], 0);
    if (!sup_cell1 || !dem_cell1)
        mexErrMsgIdAndTxt("NStore_sim_c:cellaccess",
                          "Supply_CA or Demand_CA first cell is empty.");
    const double *Supply1 = mxGetPr(sup_cell1);
    const double *Demand1 = mxGetPr(dem_cell1);
    int nhrs = (int)mxGetM(sup_cell1);

    /* ----- unpack Storz (nsto x 10, column-major) ----- */
    const double *Storz = mxGetPr(prhs[2]);
    int nsto = (int)mxGetM(prhs[2]);

    /* Storz column pointers (0-based columns = MATLAB col - 1) */
    const double *PIvec  = Storz + 0 * nsto;   /* col 1: rated input power  */
    const double *POvec  = Storz + 1 * nsto;   /* col 2: rated output power */
    const double *SCvec  = Storz + 2 * nsto;   /* col 3: capacity           */
    const double *effvec = Storz + 3 * nsto;   /* col 4: round-trip eff.    */
    const double *dschrt = Storz + 4 * nsto;   /* col 5: self-discharge rate*/
    const double *atvec  = Storz + 5 * nsto;   /* col 6: lower threshold    */
    const double *btvec  = Storz + 6 * nsto;   /* col 7: upper threshold    */
    const double *initfx = Storz + 7 * nsto;   /* col 8: initial fill frac  */
    /* col 9 (propcd) used inside get_x_futr_c via Storz pointer           */
    const double *ds_rat = Storz + 9 * nsto;   /* col 10: downsampling ratio*/

    /* ----- allocate output matrices (column-major, Octave convention) ----- */
    /* nhrs x nsto matrices: element [hr, store] at index hr + store*nhrs   */
    plhs[0] = mxCreateDoubleMatrix(nhrs, nsto, mxREAL); /* Xmat */
    plhs[1] = mxCreateDoubleMatrix(nhrs, nsto, mxREAL); /* Pmat */
    plhs[2] = mxCreateDoubleMatrix(nhrs, nsto, mxREAL); /* Lmat */
    plhs[3] = mxCreateDoubleMatrix(nhrs, nsto, mxREAL); /* Dmat */
    plhs[4] = mxCreateDoubleMatrix(nhrs, 1,    mxREAL); /* Uvec */
    plhs[5] = mxCreateDoubleMatrix(nhrs, 1,    mxREAL); /* Cvec */
    plhs[6] = mxCreateDoubleMatrix(nhrs, 1,    mxREAL); /* Svec */

    double *Xmat = mxGetPr(plhs[0]);
    double *Pmat = mxGetPr(plhs[1]);
    double *Lmat = mxGetPr(plhs[2]);
    double *Dmat = mxGetPr(plhs[3]);
    double *Uvec = mxGetPr(plhs[4]);
    double *Cvec = mxGetPr(plhs[5]);
    double *Svec = mxGetPr(plhs[6]);

    /* ----- working vectors (re-used every hour) ----- */
    double *xvec      = (double*)mxMalloc(nsto * sizeof(double));
    double *xvec_prev = (double*)mxMalloc(nsto * sizeof(double));
    double *xvec_tmp  = (double*)mxMalloc(nsto * sizeof(double));
    double *xvec_F    = (double*)mxMalloc(nsto * sizeof(double));
    double *NDFills   = (double*)mxMalloc(nsto * sizeof(double));
    double *attrct    = (double*)mxMalloc(nsto * sizeof(double));
    double *rtevec    = (double*)mxMalloc(nsto * sizeof(double));
    double *mvchg     = (double*)mxMalloc(nsto * sizeof(double));
    double *mvdchg    = (double*)mxMalloc(nsto * sizeof(double));
    double *powers    = (double*)mxMalloc(nsto * sizeof(double));
    double *powers_xc = (double*)mxMalloc(nsto * sizeof(double));
    int    *prio_c    = (int*)   mxMalloc(nsto * sizeof(int));
    int    *prio_d    = (int*)   mxMalloc(nsto * sizeof(int));
    /* pre-allocated per-iteration temporaries (avoids 648k alloc/free pairs) */
    double *xvec_c_adj  = (double*)mxCalloc(nsto, sizeof(double));
    double *xvec_d_adj  = (double*)mxCalloc(nsto, sizeof(double));
    double *xvec_updtd  = (double*)mxMalloc(nsto * sizeof(double));

    /* ----- initialise xvec = Storz(:,3) .* Storz(:,8) ----- */
    /* (capacity * initial fill fraction)                       */
    int s;
    for (s = 0; s < nsto; s++) {
        xvec[s]     = SCvec[s] * initfx[s];
        xvec_prev[s]= xvec[s];
        rtevec[s]   = sqrt(effvec[s]);
    }

    /* ----- main loop ----- */
    int ihrs;    /* 0-based hour index, 1-based in progress messages */
    for (ihrs = 0; ihrs < nhrs; ihrs++) {

        double Pnet = Supply1[ihrs] - Demand1[ihrs];

        /* ---- xvec_tmp = xvec .* (1 - dschrt)  (self-discharge adjusted fill) */
        for (s = 0; s < nsto; s++)
            xvec_tmp[s] = xvec[s] * (1.0 - dschrt[s]);

        /* ---- xvec_F: copy xvec_tmp, then apply foresight if FST_DS > 0 ---- */
        memcpy(xvec_F, xvec_tmp, nsto * sizeof(double));

        if (fst_ds > 0) {
            /* apply to all stores except the slowest (last after reordering) */
            int iSto0;
            for (iSto0 = 0; iSto0 < nsto - 1; iSto0++) {
                int DS_r = (int)(ds_rat[iSto0] + 0.5);
                if (DS_r < 1) DS_r = 1;

                /* intvl: which downsampled interval contains hour (ihrs+1) (1-based) */
                int intvl = (int)ceil((ihrs + 1) / (double)DS_r - 1e-9);
                int jntvl = DS_r * intvl - ihrs;    /* hours left in current interval */
                int kntvl = DS_r - jntvl;           /* hours elapsed in current interval */

                /* downsampled supply/demand arrays for this store */
                /* Supply_CA{iSto+1} in 1-based M = cell index iSto0+1 in 0-based C */
                const mxArray *ds_sup_cell = mxGetCell(prhs[0], iSto0 + 1);
                const mxArray *ds_dem_cell = mxGetCell(prhs[1], iSto0 + 1);
                if (!ds_sup_cell || !ds_dem_cell) continue;
                const double *ds_sup = mxGetPr(ds_sup_cell);
                const double *ds_dem = mxGetPr(ds_dem_cell);

                /* irng = (intvl : intvl+DS_r) in 1-based = [intvl-1 .. intvl+DS_r-1] 0-based */
                int base = intvl - 1;   /* 0-based start index into downsampled arrays */

                /* vMult weights: [jntvl/DS_r, 1, 1, ..., 1, kntvl/DS_r] (DS_r+1 entries) */
                /* Delta_E = DS_r * dot(vMult, Power_subr) */
                double Delta_E = 0.0;
                int k;
                Delta_E += (jntvl / (double)DS_r) * (ds_sup[base]        - ds_dem[base]);
                for (k = 1; k < DS_r; k++)
                    Delta_E          += (ds_sup[base + k]  - ds_dem[base + k]);
                Delta_E += (kntvl / (double)DS_r) * (ds_sup[base + DS_r] - ds_dem[base + DS_r]);
                Delta_E *= DS_r;

                xvec_F[iSto0] = get_x_futr_c(xvec_tmp, Storz, iSto0,
                                               (double)DS_r, Delta_E, nsto);
            }
        }

        /* ---- attractiveness and sort priorities (based on xvec_F) ---- */
        for (s = 0; s < nsto; s++)
            NDFills[s] = (SCvec[s] > 0.0) ? xvec_F[s] / SCvec[s] : 0.0;

        get_attrctvnss_vec(NDFills, atvec, btvec, attrct, nsto);

        for (s = 0; s < nsto; s++) {
            mvchg[s]  = attrct[s] * rtevec[s];   /* marg_vals_chg  */
            mvdchg[s] = attrct[s] / rtevec[s];   /* marg_vals_dchg */
        }
        /* prio_c: highest mvchg first (most attractive to charge) */
        argsort_desc(mvchg,  prio_c, nsto);
        /* prio_d: lowest mvdchg first (least valuable energy discharges first) */
        argsort_asc (mvdchg, prio_d, nsto);

        /* ---- dispatch charging or discharging ---- */
        memset(powers,    0, nsto * sizeof(double));
        memset(powers_xc, 0, nsto * sizeof(double));

        memset(xvec_c_adj, 0, nsto * sizeof(double));
        memset(xvec_d_adj, 0, nsto * sizeof(double));

        if (Pnet > 0.0) {
            do_charging(Pnet, xvec_tmp, SCvec, PIvec, effvec, prio_c, nsto, powers);
            for (s = 0; s < nsto; s++)
                xvec_c_adj[s] = powers[s] * effvec[s];
        } else if (Pnet < 0.0) {
            do_discharging(Pnet, xvec_tmp, POvec, prio_d, nsto, powers);
            for (s = 0; s < nsto; s++)
                xvec_d_adj[s] = powers[s];
        }

        /* ---- cross-charging (optional) ---- */
        if (xc_ok) {
            for (s = 0; s < nsto; s++)
                xvec_updtd[s] = xvec_tmp[s] + xvec_c_adj[s] + xvec_d_adj[s];
            do_cross_charging(powers, xvec_updtd, Storz, nsto,
                               mvchg, mvdchg, prio_c, prio_d, powers_xc);
        }

        /* ---- Pvec = powers + powers_xc ---- */
        double sumpvc   = 0.0;
        double sum_slak = 0.0;
        for (s = 0; s < nsto; s++) {
            double pv = powers[s] + powers_xc[s];
            sumpvc += pv;
            /* slack per store: min(rated_output, fill_level) */
            double slak_s = POvec[s] < xvec[s] ? POvec[s] : xvec[s];
            sum_slak += slak_s;
        }

        /* ---- curtailment / unmet demand ---- */
        if (Pnet > 0.0) {
            if (sumpvc < Pnet) Cvec[ihrs] = Pnet - sumpvc;
        } else {
            if (sumpvc > Pnet) Uvec[ihrs] = sumpvc - Pnet;
        }

        /* ---- slack ---- */
        double tx = Pnet + sum_slak;
        Svec[ihrs] = tx > 0.0 ? tx : 0.0;

        /* ---- update fill levels and record outputs ---- */
        for (s = 0; s < nsto; s++) {
            double pv       = powers[s] + powers_xc[s];
            int    charging = (pv > 0.0);
            double lvec_s   = charging ? pv * (1.0 - effvec[s]) : 0.0;
            double delta_x  = charging ? pv * effvec[s] : pv;

            xvec[s] = xvec[s] * (1.0 - dschrt[s]) + delta_x;

            Xmat[ihrs + s * nhrs] = xvec[s];
            Pmat[ihrs + s * nhrs] = pv;
            Lmat[ihrs + s * nhrs] = lvec_s;
            Dmat[ihrs + s * nhrs] = xvec[s] * dschrt[s];
        }

        /* ---- progress reporting (every rept_int hours) ---- */
        if (rept_int > 0 && ((ihrs + 1) % rept_int == 0)) {
            mexPrintf("\r <NStore_sim_c>::Completed hr#%7d of %7d ",
                      ihrs + 1, nhrs);
            mexEvalString("drawnow");
        }

        /* ---- bounds check ---- */
        check_xlims_c(ihrs + 1, xvec, SCvec, nsto);

        /* update xvec_prev (used only by check_xlims in the M version;
           kept here for symmetry) */
        memcpy(xvec_prev, xvec, nsto * sizeof(double));
    }

    /* final newline after progress output */
    mexPrintf("\r <NStore_sim_c>::Completed hr#%7d of %7d \n", nhrs, nhrs);

    /* ----- free working memory ----- */
    mxFree(xvec);      mxFree(xvec_prev); mxFree(xvec_tmp);
    mxFree(xvec_F);    mxFree(NDFills);   mxFree(attrct);
    mxFree(rtevec);    mxFree(mvchg);     mxFree(mvdchg);
    mxFree(powers);    mxFree(powers_xc); mxFree(prio_c);
    mxFree(prio_d);    mxFree(xvec_c_adj);mxFree(xvec_d_adj);
    mxFree(xvec_updtd);
}
