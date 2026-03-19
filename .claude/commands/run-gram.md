Run the GRAM microsimulation model or launch its Shiny app. User arguments: $ARGUMENTS

The GRAM project root is the directory containing this `.claude/` folder.

## If the user asks to run the Shiny app (e.g. "run the shiny app", "launch the app", "rerun the app")

Run this command in the background and wait ~5 seconds, then tail the output to confirm it started:

```bash
Rscript -e "shiny::runApp('shiny/app.R', launch.browser = TRUE)"
```

Report the URL printed in the output (e.g. `Listening on http://127.0.0.1:<port>`).

## Otherwise: run a batch simulation

Steps:
1. Parse any arguments the user provided:
   - `n=<number>` — override n.ind (number of individuals, default 10000)
   - `cycles=<number>` — override n.cycle (default 50)
   - `compare` — run both strategies and report ICER via f.out_summary()

2. Write `/tmp/gram_run.R` with the following structure:
   ```r
   setwd("<absolute path to GRAM project root>")
   source("model/setup.R")
   source("model/helpers/source_all.R")
   source("model/simulation.R")

   # Apply any overrides from user arguments
   # l.inputs[["n.ind"]] <- <n>
   # l.inputs[["n.cycle"]] <- <cycles>

   microdata <- readRDS("data/acs_data/acs_age50_RACE-revised.RDS")

   # If compare: run f.out_summary() on both strategies
   # Otherwise:
   results <- f.wrap_run(l.inputs, microdata = microdata)
   ```

3. Run it: `Rscript /tmp/gram_run.R`

4. Report the output to the user. On error, read the relevant source file to diagnose before suggesting a fix.
