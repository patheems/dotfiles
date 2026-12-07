# Forecasting (Time-Dependent Targets)

## Framing

- Fix the forecast origin (when the forecast is made), horizon (how far ahead), and
  frequency (day, week, month, quarter). Different horizons may need different models.
- Every feature must be known at the forecast origin. Lagged values are fine; values of
  the target period are not. Calendar features (month, holidays, school breaks) are
  known in advance and safe. Future values of external drivers (weather, epidemics)
  are not — use their forecasts or lagged values, and say which.
- Watch for publication lag: an external series for March may only be published in
  May. Use it as it was available at the origin, not as it is today.

## Baselines

- Naive: last observed value.
- Seasonal naive: value from the same period one season ago.
- Moving or seasonal average.
- A published reference series for the same quantity, when one exists.

## Evaluation: backtesting

- Never shuffle. Use a rolling-origin backtest: train on data up to origin t, forecast
  the horizon, move the origin forward, repeat. Report the average and spread of errors
  across origins.
- Leave a gap between training end and test start equal to any lag in the target's
  availability.
- In scikit-learn, `TimeSeriesSplit(n_splits=..., test_size=..., gap=...)` implements
  this for a single series.
- Prefer scale-free metrics when comparing series of different sizes: MASE (error
  relative to the seasonal naive) is easy to explain — below 1 means it beats the
  baseline.

## Models, simple to complex

1. Statistical per-series models: ETS, ARIMA, Theta.
2. Global machine-learning models across many series with lag, rolling, and calendar
   features (gradient boosting). Usually strongest when there are many related series.
3. Deep learning only with lots of series and a clear gain over 1–2.

```bash
uv add statsforecast    # ETS/ARIMA/Theta and fast seasonal baselines
uv add lightgbm         # global gradient-boosting models (optional)
```

## Intervals

- Report prediction intervals per horizon; they should widen as the horizon grows.
- Check coverage in the backtest: an 80% interval should contain roughly 80% of actuals.
- Options: model-native intervals (ETS/ARIMA), quantile loss in gradient boosting, or
  conformal prediction on backtest residuals.

## Structural changes

- Mark known breaks (definition changes, policy changes, pandemics) and decide per
  break: exclude the period, add an indicator feature, or train only on data after it.
- Monitor errors after deployment; a sustained rise means retrain or re-frame.
