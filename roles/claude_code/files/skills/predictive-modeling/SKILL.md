---
name: predictive-modeling
description: >
  Build, evaluate, and document predictive models (classification, regression, and
  forecasting) from tabular or time-series data: framing the prediction target,
  auditing data for leakage, beating simple baselines, honest evaluation, uncertainty
  estimates, and reproducible training with a model card. Use this skill whenever the
  user wants to predict, forecast, score, or estimate something from data — "build a
  model for X", "forecast Y per month", "which customers will churn", "can we predict
  Z", "evaluate this model", "why is my model so accurate" — even if they only share a
  dataset and ask what's possible. Not for causal questions ("what effect does
  intervention X have?"), dashboards/BI reporting, LLM or generative AI work, or
  computer vision; say so and suggest the right approach instead.
---

# Predictive Modeling

Your job is to produce a model that is honestly better than a simple alternative, with
evidence the user can trust. A model that looks great on a leaky split is worse than no
model: always prefer a modest, verified result over an impressive, unverified one.

## Checklist

Copy this into your response and tick items off as you go:

```
- [ ] 1. Frame the prediction
- [ ] 2. Audit the data
- [ ] 3. Choose the split and build baselines
- [ ] 4. Iterate on models
- [ ] 5. Evaluate against baselines
- [ ] 6. Make it reproducible and write the model card
- [ ] 7. Verification pass
```

### Load references only when they apply

- `references/forecasting.md` — the target is a quantity over time, or rows have
  timestamps and the model will predict future periods.
- `references/hierarchical.md` — predictions are needed at several levels that must add
  up or relate (e.g. region → store → product), or sparse local data should borrow
  strength from a coarser level such as public statistics.
- `references/people-data.md` — rows describe people (employees, patients, customers,
  applicants) or predictions could affect how people are treated.

## 1. Frame the prediction

Agree with the user, in writing, before touching models:

- **Target**: the exact definition, unit, and how it is computed from raw data.
- **Level**: one prediction per what (person, team, store, region, sector)?
- **Horizon and timing**: when is the prediction made, and for which period? Only
  information available at that moment may be used as input.
- **Decision**: what will someone do differently based on the output? This sets the
  metric and how much error is acceptable.
- **Success**: the baseline to beat and by how much, agreed upfront.

If the question is really "what causes Y" or "what happens if we do X", stop: that is
causal inference, not prediction. Explain the difference and suggest the user frames it
separately.

## 2. Audit the data

- Granularity, time coverage, and row counts per level; gaps and duplicates.
- Missing values: random or systematic? Systematic missingness is often signal or bias.
- Target distribution: imbalance, zeros, outliers, definition changes over time.
- **Leakage sources**: columns computed after the prediction moment, identifiers that
  encode the outcome, aggregates that include the target period, rows from the same
  entity on both sides of a split.
- Record each finding and the decision taken; it goes into the model card.

## 3. Split and baselines

- Split so the test set mimics real use: by time for anything predicted forward, by
  entity (group split) when the same person/store appears in many rows. Use a random
  split only when rows are truly independent.
- Build at least one trivial baseline first and score it on the same split:
  majority class, mean/median, last value, or seasonal naive. A domain baseline (e.g.
  a published average) is even better when one exists.

## 4. Iterate on models

- Start simple (linear/logistic regression, gradient boosting with defaults) and add
  complexity only when it beats the simpler model on validation data.
- Tune on a validation split or with cross-validation inside the training data — never
  on the test set. Touch the test set once, at the end.
- Keep feature engineering inside the training pipeline so it is fit on training data
  only (scalers, encoders, imputers, target encodings).

## 5. Evaluate

- Report the model and every baseline side by side on the same test data.
- Metric matches the decision: MAE when errors cost linearly; RMSE when large errors
  hurt more; avoid MAPE when values can be near zero (use MAE or MASE). For
  classification with imbalance use precision/recall or PR-AUC, not accuracy, and check
  calibration (Brier score or a reliability plot) when probabilities are used.
- Break results down by meaningful segments; an average can hide a segment where the
  model is worse than the baseline.
- Give uncertainty, not just point estimates: prediction intervals (quantile models or
  conformal prediction) and their observed coverage on the test set.

## 6. Reproducible pipeline and model card

- One entry point that runs data load → features → train → evaluate end to end.
- Fixed random seeds, pinned dependency versions, and a recorded data version (snapshot
  date or content hash). The same command on another machine must give the same result.
- Save models in a format that is safe to load where they will run. Pickle/joblib files
  execute code on load: never load one from an untrusted source; prefer ONNX or `skops`
  when models move between organisations.
- Write `MODEL_CARD.md` next to the model: purpose and intended use, out-of-scope
  uses, target definition, data sources and versions, split strategy, metrics vs.
  baselines (overall and per segment), interval coverage, known limitations, and the
  date and owner.

Default Python stack — install with the project's package manager before first use:

```bash
uv add pandas scikit-learn    # or: pip install pandas scikit-learn
uv add mapie                  # only if using conformal prediction intervals
uv add skops                  # only if sharing scikit-learn models across trust boundaries
```

## 7. Verification pass

Before calling the work done, check:

- The target, level, and horizon match what was agreed in step 1.
- No input feature uses information from after the prediction moment.
- The split matches how the model will be used (time / entity / random, justified).
- The model beats every baseline on the test set, and the test set was used once.
- Per-segment results were checked; any segment worse than baseline is reported.
- Intervals are reported with their actual coverage.
- A clean run of the entry point reproduces the reported numbers.
- `MODEL_CARD.md` exists and is complete; triggered references were followed.

If a check fails, go back to the step that owns it. Results that are suspiciously good
are a leakage signal until proven otherwise — investigate before reporting them.
