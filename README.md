# Physics-Informed Spatio-Temporal Transformers for Renewable Forecasting & Battery Arbitrage

Research/simulation platform: data engine → baselines (persistence, quantile GBM, Transformer) → Physics-Informed
Spatio-Temporal Transformer (Q10/Q50/Q90) → physics validation → stochastic-MPC battery simulation → evaluation,
ablation, reports → FastAPI backend → React dashboard. **Not** connected to real batteries or grid infrastructure.

## Honest build status (read this first)
This package was assembled in a sandbox with **no internet and no PyTorch / CVXPY / LightGBM / FastAPI installed**.

| Component | Status |
|---|---|
| Data engine (ingest, validate, clean, split, normalise), physics, persistence, quantile GBM (LightGBM, falls back to scikit-learn), MPC (SciPy/HiGHS), backtest, metrics, Excel/PDF reports, CLI pipeline | **Run and unit-tested** (19 tests pass) |
| PyTorch models (`spatiotemporal.py`, `physics_loss.py`, `trainer.py`), ablation of 4 variants | Written, **NOT executed** here. Tests exist and auto-run once torch is installed |
| CVXPY/CLARABEL backend in `stochastic_mpc.py` | Written, **NOT executed** (SciPy backend is the tested one; same LP) |
| FastAPI app, SQLAlchemy, background jobs | Written, syntax-checked, **NOT executed**; API test auto-runs once fastapi+httpx installed |
| React/Tailwind dashboard, Dockerfiles, compose | Written, **NOT built or run** |
| Trained checkpoints | **None shipped** (cannot train neural models here). `artifacts/runs/` holds one real baseline run on SYNTHETIC data |
| Real datasets (OPSD/ENTSO-E/NREL/NASA/Grid-India) | Not downloaded. OPSD connector needs an explicit file URL; others: export CSV and upload |

First thing to do on your machine: `pip install -r requirements.txt && python -m unittest discover -s tests -v`
and fix anything that fails before trusting results.

## Install & run
```bash
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
python scripts/make_sample_data.py                         # SYNTHETIC sample (labelled)
python scripts/run_pipeline.py data/sample/synthetic_sample.csv --epochs 10   # full CLI run
uvicorn backend.main:app --reload --port 8000              # API docs: http://localhost:8000/docs
cd frontend && npm install && npm run dev                  # dashboard: http://localhost:5173
```
Docker: `docker compose up --build` (dashboard :8080, API :8000).

## Using real data
Upload a CSV/Excel in the dashboard (or `POST /api/datasets/upload`). Columns are auto-detected, e.g. OPSD style
`DE_solar_generation_actual`, `DE_wind_generation_actual`, `DE_load_actual_entsoe_transparency`, `DE_price_day_ahead`, or
`<NODE>_solar_mw`, plus timestamp (`utc_timestamp`, `timestamp`, ...; naive timestamps are assumed UTC).
Set `target_node`, `lat`, `lon`, and ideally `capacity_mw` / `ramp_limit_mw_per_h` in the config; otherwise capacity and
ramp limit are **estimated from the training period** and labelled as estimates. No price column ⇒ the battery backtest is
refused (prices are never invented).

## Key design decisions
* Chronological 70/15/15 split with purging (no row shared between splits); normalisation fitted on train rows only.
* Quantile head `q50=a, q10=a-softplus(b), q90=a+softplus(c)` ⇒ no quantile crossing by construction.
* Loss `L = pinball + λ1·nonneg + λ2·solar_bound + λ3·wind_bound + λ4·ramp`, in fractions of capacity.
* Solar bound = geometric plausibility bound (`1.3·cos zenith`), **not** a validated clear-sky model; swap in pvlib for publication.
* Violations are *measured* on test forecasts, raw and after clip-to-[0,bound] projection; zero is never assumed.
* Scenarios for stochastic MPC: inverse-CDF interpolation of Q10/Q50/Q90 at levels 0.1/0.3/0.5/0.7/0.9, equal weights,
  comonotonic in time (documented simplification). Commitment + imbalance-penalty recourse makes scenarios matter.
* Terminal value on final SoC plus a SoC-adjusted profit column prevent profit from emptying the battery.
* Backtests use ACTUAL prices (perfect price foresight) to isolate forecast value; this is not a price forecast.
* CRPS is a coarse 3-quantile approximation. Emission factor (0.40 tCO2/MWh) is illustrative and configurable.
* Model selection uses validation pinball only; ablation covers the 4 required variants.

## API (see /docs)
`POST /api/datasets/upload|connect`, `GET /api/datasets`, `POST /api/datasets/process|/train|/pipeline|/backtest|/reports`
(background jobs → `GET /api/jobs/{id}` with progress, logs, errors), `GET /api/runs`, `/api/runs/{id}/summary|forecast|schedule|files`,
`GET /api/exports/{run}/{file}`. The dashboard only shows backend responses; success appears only after a job reports `succeeded`.

## Before any real deployment
Independent validation on real plant data, cyber-security review, authentication/authorisation on the API, market-rule and
regulatory review, real degradation model, price forecasting. Do not describe results as grid-certified or industry-ready.
