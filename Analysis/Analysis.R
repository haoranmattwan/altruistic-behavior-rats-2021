# Preliminaries ---------------------------------------------------------------

library(cmdstanr)

analysis_dir <- if (dir.exists("Analysis/stan")) "Analysis" else "."
data_file <- Sys.getenv("RATSHARING_DATA", file.path(analysis_dir, "Raw_data.csv"))

fit_model <- function(file, data, seed) {
  model <- cmdstan_model(file.path(analysis_dir, "stan", file), dir = tempdir())
  model$sample(
    data = data, seed = seed, chains = 4, parallel_chains = 4,
    iter_warmup = 3000, iter_sampling = 3000,
    adapt_delta = 0.99, max_treedepth = 15, refresh = 500
  )
}

# Summarize the observed conditions for each outcome
condition_labels <- function(outcome, observed = 1:7) {
  ifelse(1:7 %in% observed, paste(outcome, 1:7), NA_character_)
}
model_summary <- function(fit, labels, inverse_link) {
  draws <- fit$draws(variables = "gamma", format = "matrix")
  index <- which(!is.na(labels))
  values <- inverse_link(draws[, sprintf("gamma[%d]", index), drop = FALSE])
  intervals <- apply(values, 2, quantile, probs = c(.025, .10, .50, .90, .975))
  estimates <- cbind(Mean = colMeans(values), t(intervals))
  rownames(estimates) <- labels[index]
  print(round(estimates, 3))
  print(fit$diagnostic_summary(quiet = TRUE))
}

# Data Preparation ------------------------------------------------------------

if (!file.exists(data_file)) {
  stop("Download Raw_data.csv from https://osf.io/qrbzj/ into Analysis/.")
}
dat <- read.csv(data_file, fileEncoding = "UTF-8-BOM", colClasses = "integer")
required <- c("Rat", "Condition", "FoodAmmt", "Food", "Social", "Sharing", "PelletsLeft")
stopifnot(all(required %in% names(dat)), nrow(dat) == 145, !anyNA(dat[required]))

social_conditions <- c(1:4, 6:7)
stopifnot(
  identical(sort(unique(dat$Rat)), c(4L, 6L, 8L)),
  identical(sort(unique(dat$Condition)), 1:7),
  all(dat$Food >= 0), all(dat$FoodAmmt == c(1, 2, 4, 4, 5, 5, 5)[dat$Condition]),
  all(ifelse(dat$Condition == 5, dat$Social == -1, dat$Social >= 0)),
  all(ifelse(dat$Condition == 5, dat$Sharing == -1, dat$Sharing >= 0)),
  all(ifelse(dat$Condition %in% c(5, 7), dat$PelletsLeft >= 0, dat$PelletsLeft == -1))
)
dat$Subject <- as.integer(factor(dat$Rat))

model_data <- function(d) {
  list(N = nrow(d), S = length(unique(d$Subject)), subID = d$Subject,
       C = length(unique(d$Condition)), condID = as.integer(factor(d$Condition)))
}

# Food and Social Choice ------------------------------------------------------

choice <- subset(dat, Condition %in% social_conditions)
choice_data <- c(model_data(choice), list(
  choice = choice$Food + choice$Social, food = choice$Food
))

choice_fit <- fit_model("pair_multilevel_model.stan", choice_data, 20210622)
model_summary(choice_fit, paste("Food choice", social_conditions), plogis)

# Food and Social Response Rates ---------------------------------------------

response_data <- c(model_data(dat), list(FC = dat$Food, SC = dat$Social))
response_fit <- fit_model("resp_rate_multilevel_model.stan", response_data, 20210623)

response_labels <- c(condition_labels("Food"), condition_labels("Social", social_conditions))
model_summary(response_fit, response_labels, exp)

# Pellet Allocation -----------------------------------------------------------

pellet_data <- c(model_data(dat), list(
  CP = dat$Food * dat$FoodAmmt, LP = dat$PelletsLeft, SP = dat$Sharing
))
pellet_fit <- fit_model("intake_multilevel_model.stan", pellet_data, 20210624)

pellet_labels <- c(condition_labels("CP"), condition_labels("LP", c(5, 7)),
                   condition_labels("SP", social_conditions))
model_summary(pellet_fit, pellet_labels, exp)
