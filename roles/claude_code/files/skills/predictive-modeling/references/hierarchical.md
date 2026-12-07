# Hierarchical and Multi-Level Predictions

## When this applies

- Predictions are needed at several levels that should be consistent: totals must
  equal the sum of their parts (region → store → product), or rates at a lower level
  should relate to the level above (sector → organisation → team).
- Some units have little data of their own and should borrow strength from a coarser
  level, such as public statistics for the same sector or region.

## Coherence: making levels add up

Forecast each level independently and the numbers will not add up. Options:

- **Bottom-up**: forecast the lowest level, sum upward. Simple; noisy when low-level
  data is sparse.
- **Top-down**: forecast the total, split by historical proportions. Stable; misses
  local changes.
- **Reconciliation (e.g. MinT)**: forecast every level, then adjust all forecasts
  together so they are coherent. Usually most accurate when there is enough history.

```bash
uv add hierarchicalforecast    # bottom-up, top-down, and MinT reconciliation
```

Evaluate at every level the user cares about, not just the top. Report which method
was chosen and why.

## Borrowing strength: sparse local data

Small units produce extreme rates by chance (one long case in a team of five). Pull
them toward a more reliable reference:

- **Shrinkage / partial pooling**: estimate each unit as a weighted mix of its own rate
  and the parent level's rate, weighted by how much data the unit has. Small units stay
  close to the parent; large units follow their own data.
- **Reference as a feature or offset**: use the parent-level value (e.g. a published
  sector average) as an input or baseline, and let the model learn the unit's deviation
  from it.
- **Mixed-effects models**: random effects per unit within a group give partial pooling
  directly.

Always compare against the reference level itself as a baseline: if the unit model
can't beat "use the parent's rate", ship the parent's rate.

## Mismatched sources

Combining a coarse public source with fine-grained private data needs explicit choices:

- Align definitions: the same measure, the same population, the same period.
- Align frequency: aggregate fine data up, or disaggregate coarse data with a stated
  assumption — never silently.
- Publication lag differs per source; use only what was available at the forecast
  origin (see `forecasting.md` if it applies).
- Record each alignment decision in the model card.
