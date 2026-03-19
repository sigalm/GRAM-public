######################################## GRAM SHINY WEB APP ########################################
# Single-file Shiny app for running GRAM microsimulations and visualizing results.

# ---- Startup: source model files once at top level (before shinyApp()) ----
library(shiny)

GRAM_ROOT <- "/Users/alkinsen/gram/GRAM-public"
setwd(GRAM_ROOT)

source("model/setup.R")               # wipes env, creates l.inputs; also loads tidyverse/scales/flextable/patchwork
source("model/helpers/source_all.R")  # loads all helpers, modules, configs
source("model/simulation.R")          # loads f.run(), f.qaly_cost(), f.out_aggregate()
source("paper1_model_development/calibration/benchmarking_helpers.R")  # benchmark data + compare_* plot functions

microdata     <- readRDS("data/acs_data/acs_age50_RACE-revised.RDS")
l.inputs_base <- l.inputs             # snapshot baseline — never mutate this


# ---- Helper: build l.inputs from base + widget values ----
build_inputs <- function(base, n_ind, n_cycle, seed, r_disc_qaly, r_disc_cost, tx, rr_tx_mci) {
  li <- base
  li[["n.ind"]]            <- n_ind
  li[["n.cycle"]]          <- n_cycle
  li[["seed_stochastic"]]  <- seed
  li[["r.discount_QALY"]]  <- r_disc_qaly
  li[["r.discount_COST"]]  <- r_disc_cost
  li[["Tx"]]               <- tx
  li[["rr.Tx_mci"]]        <- rr_tx_mci
  li
}


# ---- Helper: format currency ----
fmt_dollar <- function(x) {
  paste0("$", formatC(round(x, 0), format = "f", digits = 0, big.mark = ","))
}


# ---- UI ----
ui <- navbarPage(
  title = "GRAM — Cognitive Impairment Microsimulation",

  # ================================================================
  # TAB 1: Single Run
  # ================================================================
  tabPanel(
    "Single Run",
    sidebarLayout(
      sidebarPanel(
        width = 3,
        h4("Simulation Settings"),
        numericInput("sr_n_ind",    "Individuals (n.ind)",       value = 1000, min = 100, max = 50000, step = 500),
        numericInput("sr_n_cycle",  "Cycles (n.cycle)",          value = 51,   min = 10,  max = 100),
        numericInput("sr_seed",     "Stochastic seed",           value = 20240202),
        sliderInput("sr_disc_qaly", "QALY discount rate",        min = 0, max = 0.10, value = 0.03, step = 0.01),
        sliderInput("sr_disc_cost", "Cost discount rate",        min = 0, max = 0.10, value = 0.03, step = 0.01),
        hr(),
        h4("Treatment"),
        radioButtons("sr_tx", "Disease-modifying therapy (Tx)",
                     choices = c("Off (control)" = "0", "On (intervention)" = "1"),
                     selected = "0"),
        conditionalPanel(
          condition = "input.sr_tx == '1'",
          sliderInput("sr_rr_tx_mci", "rr.Tx_mci (MCI progression RR under DMT)",
                      min = 0.50, max = 1.00, value = 0.70, step = 0.05)
        ),
        hr(),
        actionButton("single_run_btn", "Run Simulation",
                     class = "btn-primary btn-lg", width = "100%")
      ),
      mainPanel(
        width = 9,
        conditionalPanel(
          condition = "input.single_run_btn == 0",
          div(
            style = "margin-top: 80px; text-align: center; color: #888;",
            h3("Configure settings and click 'Run Simulation' to begin."),
            p("Results will appear here once the simulation completes.")
          )
        ),
        conditionalPanel(
          condition = "input.single_run_btn > 0",
          h4("Disease Progression"),
          plotOutput("single_plot", height = "420px"),
          hr(),
          h4("Summary Outcomes"),
          tableOutput("single_summary_table"),
          hr(),
          h4("Prevalence by Age Group (per 1,000)"),
          tableOutput("single_prev_table"),
          hr(),
          h4("Prevalence of Cognitive Impairment by Age"),
          plotOutput("prev_plot", height = "420px"),
          hr(),
          h4("Reside Time in MCI and Dementia by Age of Onset"),
          plotOutput("reside_plot", height = "420px"),
          hr(),
          h4("Mortality"),
          plotOutput("mortality_plot", height = "500px"),
          hr(),
          h4("Mean Age of MCI Onset"),
          plotOutput("age_onset_plot", height = "360px"),
          hr(),
          h4("Diagnosis Gap: True vs. Observed State"),
          plotOutput("diag_gap_plot", height = "480px"),
          hr(),
          h4("Costs Over Time by Component"),
          plotOutput("cost_trace_plot", height = "420px"),
          hr(),
          h4("MCI Incidence Rate by Age Group"),
          plotOutput("mci_incidence_plot", height = "360px"),
          hr(),
          h4("Racial/Ethnic Disparities in Prevalence"),
          plotOutput("raceeth_plot", height = "420px"),
          hr(),
          h4("Age at MCI Onset Distribution"),
          plotOutput("onset_hist_plot", height = "360px")
        )
      )
    )
  ),

  # ================================================================
  # TAB 2: Compare Strategies
  # ================================================================
  tabPanel(
    "Compare Strategies",
    sidebarLayout(
      sidebarPanel(
        width = 3,
        h4("Simulation Settings"),
        numericInput("cp_n_ind",    "Individuals (n.ind)",  value = 1000, min = 100, max = 50000, step = 500),
        numericInput("cp_n_cycle",  "Cycles (n.cycle)",     value = 51,   min = 10,  max = 100),
        numericInput("cp_seed",     "Stochastic seed",      value = 20240202),
        sliderInput("cp_disc_qaly", "QALY discount rate",   min = 0, max = 0.10, value = 0.03, step = 0.01),
        sliderInput("cp_disc_cost", "Cost discount rate",   min = 0, max = 0.10, value = 0.03, step = 0.01),
        hr(),
        h4("Intervention Parameters"),
        p("Strategy 1: Tx = 0 (control)"),
        p("Strategy 2: Tx = 1 (DMT)"),
        sliderInput("cp_rr_tx_mci", "rr.Tx_mci (MCI progression RR under DMT)",
                    min = 0.50, max = 1.00, value = 0.70, step = 0.05),
        hr(),
        actionButton("compare_run_btn", "Run Comparison",
                     class = "btn-primary btn-lg", width = "100%")
      ),
      mainPanel(
        width = 9,
        conditionalPanel(
          condition = "input.compare_run_btn == 0",
          div(
            style = "margin-top: 80px; text-align: center; color: #888;",
            h3("Configure settings and click 'Run Comparison' to begin."),
            p("Results will appear here once both simulations complete.")
          )
        ),
        conditionalPanel(
          condition = "input.compare_run_btn > 0",
          fluidRow(
            column(6,
                   h4("Strategy 1: Control (Tx = 0)"),
                   plotOutput("ctrl_plot", height = "360px")
            ),
            column(6,
                   h4("Strategy 2: Intervention (Tx = 1)"),
                   plotOutput("interv_plot", height = "360px")
            )
          ),
          hr(),
          h4("Cost-Effectiveness Summary"),
          tableOutput("icer_table"),
          hr(),
          h4("Incremental State Trace (Strategy 2 \u2212 Strategy 1)"),
          plotOutput("incr_trace_plot", height = "420px"),
          hr(),
          h4("Cumulative Incremental QALYs and Costs Over Time"),
          plotOutput("cumul_incr_plot", height = "420px")
        )
      )
    )
  ),

  # ================================================================
  # TAB 3: About
  # ================================================================
  tabPanel(
    "About",
    fluidRow(
      column(
        width = 8, offset = 2,
        br(),
        h3("GRAM — GBHI Resource Allocation Model"),
        p("GRAM is an R-based microsimulation model for cognitive impairment progression
          and health economic evaluation in aging populations."),
        p("It simulates individual trajectories through:"),
        tags$blockquote("Healthy → MCI → Mild → Moderate → Severe Dementia → Death"),
        h4("Key Features"),
        tags$ul(
          tags$li("Individual-level microsimulation with 34 tracked attributes"),
          tags$li("Disease-modifying therapy (DMT) scenarios"),
          tags$li("Full cost-effectiveness analysis (QALYs, ICERs)"),
          tags$li("Stratified by age, sex, race/ethnicity, education, income")
        ),
        h4("Usage"),
        tags$ul(
          tags$li(strong("Single Run:"), " configure parameters and run one scenario to explore natural
                  progression or DMT effects."),
          tags$li(strong("Compare Strategies:"), " run control vs. DMT side-by-side and compute the
                  incremental cost-effectiveness ratio (ICER).")
        ),
        h4("Note on Run Time"),
        p("With the default n = 1,000 individuals and 50 cycles, each run takes approximately
          10–60 seconds depending on hardware. Reduce n.ind for faster exploratory runs.")
      )
    )
  )
)


# ================================================================
# SERVER
# ================================================================
server <- function(input, output, session) {

  # ------ Single Run reactive ------
  single_result <- eventReactive(input$single_run_btn, {
    li <- build_inputs(
      base         = l.inputs_base,
      n_ind        = input$sr_n_ind,
      n_cycle      = input$sr_n_cycle,
      seed         = input$sr_seed,
      r_disc_qaly  = input$sr_disc_qaly,
      r_disc_cost  = input$sr_disc_cost,
      tx           = as.integer(input$sr_tx),
      rr_tx_mci    = if (input$sr_tx == "1") input$sr_rr_tx_mci else l.inputs_base[["rr.Tx_mci"]]
    )

    withProgress(
      message = "Running simulation...",
      detail  = "This may take 10–60 seconds.",
      value   = 0.15,
      {
        result <- tryCatch({
          a.out      <- f.run(l.inputs = li, microdata = microdata, printLevel = 0)
          a.out_qc   <- f.qaly_cost(a.out = a.out, l.inputs = li)
          l.out      <- f.out_aggregate(a.out = a.out_qc, l.inputs = li)
          fig        <- f.make_figures(l.out = l.out, l.inputs = li)
          sim        <- list(output = a.out_qc, aggregated_results_totpop = l.out)
          list(l.out = l.out, fig = fig, sim = sim, n = li[["n.ind"]], error = NULL)
        }, error = function(e) {
          list(error = conditionMessage(e))
        })
        setProgress(1.0)
        result
      }
    )
  })

  # ------ Single Run: progression plot ------
  output$single_plot <- renderPlot({
    res <- single_result()
    validate(need(is.null(res$error), paste("Simulation error:", res$error)))
    res$fig
  })

  # ------ Single Run: summary table ------
  output$single_summary_table <- renderTable({
    res <- single_result()
    validate(need(is.null(res$error), paste("Simulation error:", res$error)))
    ts <- res$l.out[["table_sum"]]

    data.frame(
      Metric = c(
        "Mean years alive (disc.)",
        "Mean years cognitively intact (disc.)",
        "Mean years in MCI (disc.)",
        "Mean years mild dementia (disc.)",
        "Mean years moderate dementia (disc.)",
        "Mean years severe dementia (disc.)",
        "Mean years on DMT",
        "QALYs (disc.)",
        "DMT cost per person (disc.)",
        "Care cost per person (disc.)",
        "Total cost per person (disc.)"
      ),
      Value = c(
        round(ts[, "mean_time_alive"],   2),
        round(ts[, "mean_time_healthy"], 2),
        round(ts[, "mean_time_MCI"],     2),
        round(ts[, "mean_time_SEV1"],    2),
        round(ts[, "mean_time_SEV2"],    2),
        round(ts[, "mean_time_SEV3"],    2),
        round(ts[, "mean_time_Tx"],      2),
        round(ts[, "QALY.dis.sum"],      3),
        fmt_dollar(ts[, "COST_tx.dis.sum"]),
        fmt_dollar(ts[, "COST_care.dis.sum"]),
        fmt_dollar(ts[, "COST_tot.dis.sum"])
      ),
      stringsAsFactors = FALSE
    )
  }, striped = TRUE, hover = TRUE, bordered = TRUE)

  # ------ Single Run: prevalence table ------
  output$single_prev_table <- renderTable({
    res <- single_result()
    validate(need(is.null(res$error), paste("Simulation error:", res$error)))
    prev <- res$l.out[["prevalence_by_age"]]

    data.frame(
      "Age Group"       = as.character(prev$age_group),
      "MCI (per 1k)"    = round(prev$avg_mci * 1000, 1),
      "Mild Dem (per 1k)"  = round(prev$avg_mil * 1000, 1),
      "Mod Dem (per 1k)"   = round(prev$avg_mod * 1000, 1),
      "Sev Dem (per 1k)"   = round(prev$avg_sev * 1000, 1),
      check.names = FALSE,
      stringsAsFactors = FALSE
    )
  }, striped = TRUE, hover = TRUE, bordered = TRUE)


  # ------ Single Run: prevalence vs benchmarks ------
  output$prev_plot <- renderPlot({
    res <- single_result()
    validate(need(is.null(res$error), paste("Simulation error:", res$error)))
    compare_prevalence(res$sim, description = "", n = res$n)$fig_prev_by_age
  })

  # ------ Single Run: reside time vs benchmarks ------
  output$reside_plot <- renderPlot({
    res <- single_result()
    validate(need(is.null(res$error), paste("Simulation error:", res$error)))
    compare_reside_time(res$sim, description = "", n = res$n)$fig_reside_time
  })

  # ------ Single Run: mortality vs benchmarks ------
  output$mortality_plot <- renderPlot({
    res <- single_result()
    validate(need(is.null(res$error), paste("Simulation error:", res$error)))
    compare_mortality(res$sim, description = "", n = res$n)$result_plot
  })

  # ------ Single Run: age of MCI onset vs benchmark ------
  output$age_onset_plot <- renderPlot({
    res <- single_result()
    validate(need(is.null(res$error), paste("Simulation error:", res$error)))
    compare_age_onset(res$sim, description = "", n = res$n)$fig_age_onset
  })


  # ------ Single Run: diagnosis gap ------
  output$diag_gap_plot <- renderPlot({
    res <- single_result()
    validate(need(is.null(res$error), paste("Simulation error:", res$error)))

    n_cycle  <- nrow(res$l.out$state_trace)
    age_vec  <- seq(l.inputs_base[["AGE_start_mean"]],
                    l.inputs_base[["AGE_start_mean"]] + n_cycle - 1)

    true_tr <- as.data.frame(res$l.out$state_trace)
    obs_tr  <- as.data.frame(res$l.out$state_trace_obs)

    df_mci <- data.frame(age = age_vec, true = true_tr$mci, obs = obs_tr$mci,
                         condition = "MCI")
    df_dem <- data.frame(age = age_vec,
                         true = true_tr$mil + true_tr$mod + true_tr$sev,
                         obs  = obs_tr$mil  + obs_tr$mod  + obs_tr$sev,
                         condition = "Dementia")
    df_all <- rbind(df_mci, df_dem)

    ggplot(df_all, aes(x = age)) +
      geom_ribbon(aes(ymin = obs, ymax = true, fill = "Undiagnosed gap"), alpha = 0.4) +
      geom_line(aes(y = true, color = "True"),               linewidth = 1) +
      geom_line(aes(y = obs,  color = "Observed/Diagnosed"), linewidth = 1) +
      facet_wrap(~condition, scales = "free_y") +
      scale_color_manual(values = c("True" = "#1f77b4", "Observed/Diagnosed" = "#ff7f0e")) +
      scale_fill_manual(values  = c("Undiagnosed gap" = "#aec7e8")) +
      scale_x_continuous(breaks = seq(50, 100, by = 5)) +
      labs(title = "Diagnosis Gap: True vs. Observed State",
           x = "Age", y = "Proportion of Population",
           color = NULL, fill = NULL) +
      theme_minimal(base_size = 13) +
      theme(legend.position = "bottom")
  })

  # ------ Single Run: costs over time by component ------
  output$cost_trace_plot <- renderPlot({
    res <- single_result()
    validate(need(is.null(res$error), paste("Simulation error:", res$error)))

    n_cycle <- nrow(res$l.out$state_trace)
    age_vec <- seq(l.inputs_base[["AGE_start_mean"]],
                   l.inputs_base[["AGE_start_mean"]] + n_cycle - 1)

    df_cost <- data.frame(
      age       = age_vec,
      DMT       = as.numeric(res$l.out$COST_tx),
      Care      = as.numeric(res$l.out$COST_care),
      Testing   = as.numeric(res$l.out$COST_test),
      Follow.up = as.numeric(res$l.out$COST_fu)
    ) %>%
      pivot_longer(cols = -age, names_to = "Component", values_to = "Cost") %>%
      mutate(Component = factor(Component,
                                levels = c("DMT", "Care", "Testing", "Follow.up"),
                                labels = c("DMT", "Care", "Testing", "Follow-up")))

    ggplot(df_cost, aes(x = age, y = Cost, fill = Component)) +
      geom_area(alpha = 0.85, position = "stack") +
      scale_x_continuous(breaks = seq(50, 100, by = 5)) +
      scale_y_continuous(labels = scales::dollar) +
      labs(title = "Mean Cost Per Person Per Cycle by Component",
           x = "Age", y = "Cost (USD)", fill = "Cost Component") +
      theme_minimal(base_size = 13)
  })

  # ------ Single Run: MCI incidence by age group ------
  output$mci_incidence_plot <- renderPlot({
    res <- single_result()
    validate(need(is.null(res$error), paste("Simulation error:", res$error)))

    inc <- as.data.frame(res$l.out$mci_incidence)
    inc$age_group <- factor(rownames(inc), levels = rownames(inc))

    ggplot(inc, aes(x = age_group, y = Incidence * 1000)) +
      geom_col(fill = "#4e79a7") +
      labs(title = "MCI Incidence Rate by Age Group",
           x = "Age Group", y = "Incidence Rate (per 1,000 person-years)") +
      theme_minimal(base_size = 13) +
      theme(axis.text.x = element_text(angle = 45, hjust = 1))
  })

  # ------ Single Run: racial/ethnic disparities ------
  output$raceeth_plot <- renderPlot({
    res <- single_result()
    validate(need(is.null(res$error), paste("Simulation error:", res$error)))

    n_cycle <- nrow(res$l.out$state_trace)
    age_vec <- seq(l.inputs_base[["AGE_start_mean"]],
                   l.inputs_base[["AGE_start_mean"]] + n_cycle - 1)
    pr      <- res$l.out$prevalence_by_raceeth

    race_labels <- c(NHW = "Non-Hispanic White", NHB = "Non-Hispanic Black", Hisp = "Hispanic")
    df_list <- lapply(c("NHW", "NHB", "Hisp"), function(r) {
      data.frame(
        age      = age_vec,
        race     = race_labels[r],
        MCI      = pr[, "mci", r],
        Dementia = pr[, "mil", r] + pr[, "mod", r] + pr[, "sev", r]
      )
    })
    df_race <- do.call(rbind, df_list) %>%
      pivot_longer(cols = c(MCI, Dementia), names_to = "Condition", values_to = "Prevalence")

    ggplot(df_race, aes(x = age, y = Prevalence, color = race, linetype = Condition)) +
      geom_line(linewidth = 1) +
      scale_x_continuous(breaks = seq(50, 100, by = 5)) +
      scale_y_continuous(labels = scales::percent) +
      labs(title = "Racial/Ethnic Disparities in Cognitive Impairment Prevalence",
           x = "Age", y = "Prevalence", color = "Race/Ethnicity", linetype = "Condition") +
      theme_minimal(base_size = 13) +
      theme(legend.position = "bottom")
  })

  # ------ Single Run: age at MCI onset histogram ------
  output$onset_hist_plot <- renderPlot({
    res <- single_result()
    validate(need(is.null(res$error), paste("Simulation error:", res$error)))

    onset <- res$l.out$age_at_onset
    f.make_histogram(onset[!is.na(onset)], "Age at MCI Onset")
  })


  # ------ Compare Strategies reactive ------
  compare_result <- eventReactive(input$compare_run_btn, {
    li_ctrl   <- build_inputs(
      base        = l.inputs_base,
      n_ind       = input$cp_n_ind,
      n_cycle     = input$cp_n_cycle,
      seed        = input$cp_seed,
      r_disc_qaly = input$cp_disc_qaly,
      r_disc_cost = input$cp_disc_cost,
      tx          = 0L,
      rr_tx_mci   = input$cp_rr_tx_mci
    )
    li_interv <- build_inputs(
      base        = l.inputs_base,
      n_ind       = input$cp_n_ind,
      n_cycle     = input$cp_n_cycle,
      seed        = input$cp_seed,
      r_disc_qaly = input$cp_disc_qaly,
      r_disc_cost = input$cp_disc_cost,
      tx          = 1L,
      rr_tx_mci   = input$cp_rr_tx_mci
    )

    withProgress(
      message = "Running comparison (2 strategies)...",
      detail  = "This may take 20–120 seconds.",
      value   = 0.10,
      {
        result <- tryCatch({
          res <- f.out_summary(l.inputs1 = li_ctrl, l.inputs2 = li_interv, printLevel = 0)
          list(res = res, error = NULL)
        }, error = function(e) {
          list(error = conditionMessage(e))
        })
        setProgress(1.0)
        result
      }
    )
  })

  # ------ Compare: control plot ------
  output$ctrl_plot <- renderPlot({
    res <- compare_result()
    validate(need(is.null(res$error), paste("Simulation error:", res$error)))
    res$res$fig_strat1
  })

  # ------ Compare: intervention plot ------
  output$interv_plot <- renderPlot({
    res <- compare_result()
    validate(need(is.null(res$error), paste("Simulation error:", res$error)))
    res$res$fig_strat2
  })

  # ------ Compare: ICER table ------
  output$icer_table <- renderTable({
    res <- compare_result()
    validate(need(is.null(res$error), paste("Simulation error:", res$error)))

    m <- res$res$m.out
    # Only rows 1, 2, 4 are populated (3 and 5 are NA)
    rows_use <- c(1, 2, 4)
    row_labels <- c("Control (Tx=0)", "Intervention (Tx=1)", "Incremental (S2-S1)")

    data.frame(
      Strategy                         = row_labels,
      "Yrs alive (disc.)"              = round(m[rows_use, "mean_time_alive"],   2),
      "Yrs healthy (disc.)"            = round(m[rows_use, "mean_time_healthy"], 2),
      "Yrs MCI (disc.)"                = round(m[rows_use, "mean_time_MCI"],     2),
      "Yrs mild dem (disc.)"           = round(m[rows_use, "mean_time_SEV1"],    2),
      "Yrs mod dem (disc.)"            = round(m[rows_use, "mean_time_SEV2"],    2),
      "Yrs sev dem (disc.)"            = round(m[rows_use, "mean_time_SEV3"],    2),
      "QALYs (disc.)"                  = round(m[rows_use, "QALY.dis.sum"],      3),
      "DMT cost (disc.)"               = fmt_dollar(m[rows_use, "COST_tx.dis.sum"]),
      "Care cost (disc.)"              = fmt_dollar(m[rows_use, "COST_care.dis.sum"]),
      "Total cost (disc.)"             = fmt_dollar(m[rows_use, "COST_tot.dis.sum"]),
      "ICER ($/QALY)"                  = ifelse(
        rows_use == 4,
        fmt_dollar(m[rows_use, "ICER.dis"]),
        ""
      ),
      check.names = FALSE,
      stringsAsFactors = FALSE
    )
  }, striped = TRUE, hover = TRUE, bordered = TRUE)

  # ------ Compare: incremental state trace ------
  output$incr_trace_plot <- renderPlot({
    res <- compare_result()
    validate(need(is.null(res$error), paste("Simulation error:", res$error)))

    n_cycle <- nrow(res$res$out_strat1$state_trace)
    age_vec <- seq(l.inputs_base[["AGE_start_mean"]],
                   l.inputs_base[["AGE_start_mean"]] + n_cycle - 1)

    diff_df <- as.data.frame(res$res$out_strat2$state_trace - res$res$out_strat1$state_trace)
    diff_df$age <- age_vec

    df_long <- diff_df %>%
      pivot_longer(cols = -age, names_to = "State", values_to = "Difference") %>%
      mutate(State = factor(State,
                            levels = c("healthy", "mci", "mil", "mod", "sev", "dth"),
                            labels = c("Healthy", "MCI", "Mild Dem.", "Mod. Dem.", "Sev. Dem.", "Death")))

    ggplot(df_long, aes(x = age, y = Difference, color = State)) +
      geom_line(linewidth = 1) +
      geom_hline(yintercept = 0, linetype = "dashed", color = "gray50") +
      scale_x_continuous(breaks = seq(50, 100, by = 5)) +
      labs(title = "Incremental State Trace (Intervention \u2212 Control)",
           x = "Age", y = "Difference in Proportion", color = "State") +
      theme_minimal(base_size = 13)
  })

  # ------ Compare: cumulative incremental QALYs and costs ------
  output$cumul_incr_plot <- renderPlot({
    res <- compare_result()
    validate(need(is.null(res$error), paste("Simulation error:", res$error)))

    n_cycle <- length(res$res$out_strat1$QALY.dis)
    age_vec <- seq(l.inputs_base[["AGE_start_mean"]],
                   l.inputs_base[["AGE_start_mean"]] + n_cycle - 1)

    cumul_qaly <- cumsum(as.numeric(res$res$out_strat2$QALY.dis))    -
                  cumsum(as.numeric(res$res$out_strat1$QALY.dis))
    cumul_cost <- cumsum(as.numeric(res$res$out_strat2$COST_tot.dis)) -
                  cumsum(as.numeric(res$res$out_strat1$COST_tot.dis))

    df_all <- rbind(
      data.frame(age = age_vec, value = cumul_qaly, metric = "Cumulative Incremental QALYs"),
      data.frame(age = age_vec, value = cumul_cost, metric = "Cumulative Incremental Costs (USD)")
    )

    ggplot(df_all, aes(x = age, y = value)) +
      geom_line(color = "#1f77b4", linewidth = 1) +
      geom_hline(yintercept = 0, linetype = "dashed", color = "gray50") +
      facet_wrap(~metric, scales = "free_y") +
      scale_x_continuous(breaks = seq(50, 100, by = 5)) +
      labs(title = "Cumulative Incremental QALYs and Costs Over Time",
           x = "Age", y = NULL) +
      theme_minimal(base_size = 13)
  })

}


shinyApp(ui = ui, server = server)
