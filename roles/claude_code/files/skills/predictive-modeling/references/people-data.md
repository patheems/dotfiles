# Models on Data About People

Applies when rows describe people or predictions can affect how people are treated.
This is not legal advice; surface legal questions to the user rather than resolving
them yourself.

## Level of prediction

- Prefer the coarsest level that still supports the decision. Group-level predictions
  (team, department, region) carry far less risk than per-person scores.
- If the user asks for per-person predictions, ask what decision they support. Scores
  that influence employment, credit, insurance, education, or care are likely
  high-risk under the EU AI Act and carry extra obligations (risk management, human
  oversight, logging, documentation). Flag this early; don't build it silently.

## Minimum group size

- Never output results, metrics, or explanations for groups below a minimum size
  (agree a threshold with the user, e.g. 10 people). Suppress or merge small groups.
- Apply the threshold everywhere output appears: predictions, per-segment evaluation,
  feature importance by group, logs, and model cards.
- Watch for differencing: two allowed groups that differ by one person reveal that
  person.

## Features

- Data minimisation: use only features needed for the agreed target; drop direct
  identifiers before modelling.
- Special-category data (health, ethnicity, religion, union membership, etc.) needs a
  specific legal basis; don't add it as a feature on your own initiative.
- Proxies: postcode, part-time status, age, or job title can stand in for protected
  characteristics. Excluding the protected column does not make a model fair.

## Fairness checks

- Compare error rates and calibration across relevant groups (only where group sizes
  meet the threshold). Report gaps; don't average them away.
- Check whether the baseline itself is unequal: a model can inherit bias from
  historical decisions recorded in the target.
- Document known gaps and the intended mitigation in the model card.

## Explanations and oversight

- Users should be able to see the main drivers of a prediction at the level shown.
- Require human review for any decision about an individual.
- Log model version and inputs for each prediction that feeds a decision, retained per
  the agreed policy.

```bash
uv add fairlearn    # group metrics (MetricFrame) for fairness checks (optional)
```
