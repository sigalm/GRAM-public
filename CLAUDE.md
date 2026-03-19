# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

GRAM (GBHI Resource Allocation Model) is an R-based microsimulation model for cognitive impairment progression and health economic evaluation in aging populations. It simulates individual trajectories through: **Healthy → MCI → Mild/Moderate/Severe Dementia → Death**.

## Running the Model

There is no build system. Execution is done by sourcing R files in order:

```r
# Open GRAM.Rproj in RStudio (auto-sets working directory), or:
setwd("<path-to-GRAM>")

# Source in order
source("model/setup.R")              # Loads l.inputs parameter list
source("model/helpers/source_all.R") # Loads all modules & helpers via glob
source("model/simulation.R")         # Loads simulation functions

# Run a simulation
microdata <- readRDS("data/acs_data/acs_age50_RACE-revised.RDS")
results <- f.wrap_run(l.inputs, microdata = microdata)
```

`source_all.R` auto-sources all `*_helpers.R`, `module_*.R`, and `*_config.R` files — no manual sourcing of individual modules needed.

## Dependencies

```r
install.packages(c("tidyverse", "scales"))           # required
install.packages(c("flextable", "patchwork"))         # optional (output/plots)
```

## Architecture

### Central Data Structures

- **`l.inputs`**: Named list holding all model parameters, settings, and attribute definitions. Defined in `setup.R` and passed to every function.
- **`a.out`**: 3D array `[time cycles × attributes × individuals]` — the full simulation state.
- **`a.random`**: 3D array of pre-generated random numbers for reproducibility. Both arrays are created by `f.initialize()` in `module_init.R`.

### 34 Tracked Attributes (defined in `setup.R`)

Key attribute groups:
- **Demographics**: TIME, ALIVE, AGE, SEX, EDU, RACEETH, INCOME, MEDBUR, APOE4, HCARE
- **True health** (unobserved): SYN (0=healthy/1=impaired), SEV (0=MCI/1=mild/2=mod/3=severe), CDR, MEMLOSS
- **Observed health**: DX, BHA, CDR_obs, SEV_obs, COGCON, PCP, PET, NP
- **Interventions**: TX (disease-modifying therapy), TX2 (symptomatic), LTC (long-term care)
- **Economics**: QALY, COST_test, COST_fu, COST_tx, COST_care, COST_tx2

### Simulation Loop (`simulation.R` → `f.run()`)

Each cycle calls modules in sequence, each updating specific attributes:

1. `f.module_mortality()` — updates ALIVE
2. `f.module_socdem()` — updates AGE, HCARE (fixed: SEX, EDU, RACEETH, INCOME)
3. `f.module_true_health()` — updates MEDBUR, APOE4, SYN, MEMLOSS, CDR, SEV
4. `f.module_medical_record()` — updates COGCON, BHA, CDR_obs, SEV_obs, DX, PCP, PET, NP
5. `f.module_treatment()` — updates TX, TX2, LTC, QALY, costs

Module functions are pure: they take state vectors as input and return updated vectors. All random draws use pre-generated values from `a.random`.

### Entry Points (`helpers/run_wrappers.R`)

- **`f.wrap_run(l.inputs, microdata)`** — runs a single strategy, returns aggregated results + figures
- **`f.out_summary(strat1, strat2)`** — compares two strategies, calculates ICER (incremental cost-effectiveness ratio)

### Key Helpers

- `generic_helpers.R`: `f.adjustprobability()` (time/risk-ratio adjusted probabilities), `f.qcat()` (categorical sampling using pre-generated randoms)
- `epi_helpers.R`: Epidemiological utility functions
- `output_formatters.R`, `plotting_helpers.R`: Results formatting and visualization

## Code Conventions

- **2-space indentation**, UTF-8 encoding (per `GRAM.Rproj`)
- Functions prefixed with `f.` (e.g., `f.update_ALIVE`, `f.wrap_run`)
- Module wrapper functions prefixed with `f.module_` (e.g., `f.module_mortality`)
- Attribute update functions prefixed with `f.update_` (e.g., `f.update_SYN`)
- Parameters/lists prefixed with `l.` (e.g., `l.inputs`), arrays with `a.` (e.g., `a.out`)
- Vectors prefixed with `v.`, matrices with `m.`

## Key Documentation

| File | Contents |
|------|----------|
| `model/modules/MODULES.md` | Function signatures and purpose for each module |
| `docs/model_parameters.Rmd` | Parameter definitions, data sources, and rationale |
| `data/README.md` | Data provenance and instructions for regenerating input files |
