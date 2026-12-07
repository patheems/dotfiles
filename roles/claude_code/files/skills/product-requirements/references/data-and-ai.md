# Data, Privacy, and AI Requirements

Prompts for products that process personal data or make predictions about people.
This is not legal advice — record obligations as requirements and list anything
uncertain as an open question for a privacy officer or lawyer.

## Data sources

- For each source: owner, licence and attribution terms, update frequency, granularity
  (individual, team, organisation, sector, region), and how it reaches the product.
- Public statistics (e.g. national statistics offices) are usually aggregated and
  lagging — state what freshness the product actually needs.
- Customer data: who uploads or connects it, minimum history needed, and what happens
  when a customer's data is too sparse to be useful.

## Personal data (GDPR)

- Which categories are processed? Health data — including sickness absence — is a
  special category with stricter rules; HR and financial data are sensitive too.
- Who is controller and who is processor in each delivery model? A data processing
  agreement is usually a Must for hosted delivery.
- Data minimisation: can the product work on aggregated or pseudonymised data? Prefer
  the coarsest granularity that still delivers the outcome.
- Is a data protection impact assessment (DPIA) likely required? Large-scale
  processing of special categories or systematic monitoring of employees usually is.
- Retention periods, data subject rights (access, deletion), and data export.
- Local rules may be stricter: national regulators can limit what employers may
  record (for example, not the medical cause of absence).

## Predictions and automated decisions

- At what level are predictions made: individual, team, organisation, sector? Each
  level up reduces privacy and ethical risk sharply — make the level an explicit
  requirement.
- What decisions will people take based on the output? Could it affect someone's
  job, pay, or treatment? If so, require meaningful human review.
- EU AI Act: AI systems used in employment to monitor, evaluate, or make decisions
  about workers are likely high-risk, with obligations on risk management, data
  governance, transparency, human oversight, and logging. Determine the expected risk
  class early; it can change scope significantly.
- Explainability: what must a user be able to see about why a prediction was made?
- Accuracy and fairness: how is quality measured, and against which groups is bias
  checked?
- Model lifecycle: retraining frequency, who approves a new model, and how it reaches
  customer-hosted installations.

## Stakeholders who can block launch

- Data protection officer.
- Employee representation (in the Netherlands, works council consent is typically
  required for systems that process employee data or monitor absence).
- Customer security or procurement reviews (questionnaires, certifications).
