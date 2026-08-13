# AI Strategy Specification

## 1. Purpose

This document defines the Artificial Intelligence strategy for the Kano
Delivery Platform.

AI is treated as an optimization and intelligence layer on top of the
transactional logistics platform.

AI must not replace deterministic business rules for critical operations such
as payments, authentication, delivery state transitions, or financial
transactions.

The initial platform should operate correctly without AI.

AI capabilities will be introduced progressively as sufficient operational
data becomes available.

---

# 2. AI Design Philosophy

The platform follows five principles:

1. AI must solve a measurable business problem.
2. AI recommendations must be explainable where operationally important.
3. Deterministic business rules remain the final authority.
4. AI failures must have safe non-AI fallbacks.
5. Operational data must be collected before complex models are deployed.

AI should improve:

- delivery speed
- rider utilization
- ETA accuracy
- customer experience
- operational efficiency
- fraud prevention
- pricing intelligence

---

# 3. AI Feature Roadmap

AI capabilities are divided into three stages.

## Stage 1: AI-Assisted MVP

Initial AI features:

- ETA prediction
- intelligent rider matching
- customer support assistant

These features provide visible differentiation without requiring a massive
training dataset.

---

## Stage 2: Operational Intelligence

After sufficient delivery data is collected:

- demand forecasting
- delivery-time prediction
- cancellation prediction
- anomaly detection
- rider performance intelligence

---

## Stage 3: Advanced Optimization

After the platform reaches meaningful operational scale:

- dynamic dispatch optimization
- route optimization
- intelligent pricing recommendations
- fraud risk scoring
- multi-order delivery optimization

---

# 4. AI Architecture

The AI system is separated from the transactional backend.

```text
                    Flutter Apps
                         |
                         v
                   NestJS API
                         |
             +-----------+-----------+
             |                       |
             v                       v
       PostgreSQL                 Redis
             |
             v
      Operational Data
             |
             v
       AI Data Pipeline
             |
             v
       Python AI Service
             |
       +-----+-----+
       |     |     |
       v     v     v
      ETA  Match  Forecast
       |
       v
     ModelsNestJS remains responsible for the core application.

Python/FastAPI is responsible for AI inference and model-related workloads.

5. AI Service
Technology

Python

FastAPI

scikit-learn

Pandas

NumPy

Additional ML frameworks may be introduced only when justified by model
requirements.

The AI service exposes internal APIs to the NestJS backend.

Example:

POST /internal/ai/eta/predict

POST /internal/ai/rider-match/score

POST /internal/ai/demand/forecast

6. ETA Prediction
Objective

Predict the estimated time required to complete a delivery.

The system should eventually predict:

pickup arrival time
pickup waiting time
transit time
destination arrival time
total delivery duration
Initial Inputs

Potential features include:

pickup coordinates
destination coordinates
distance
time of day
day of week
rider historical performance
vehicle type
delivery priority
historical delivery duration
delivery zone
weather
traffic information when available
Initial Model

The first model should use a relatively simple regression approach.

Candidate models:

Linear Regression
Random Forest
Gradient Boosting
XGBoost

The final model should be selected using validation performance rather than
technology preference.

Output

Example:

{
"predictedMinutes": 27,
"confidence": 0.82,
"modelVersion": "eta-v1"
}

The confidence score must not be interpreted as a guaranteed probability unless
the model is explicitly calibrated.

7. Intelligent Rider Matching
Objective

Select the most suitable rider for a delivery.

The system should consider:

geographic distance
estimated rider arrival time
rider availability
vehicle type
delivery priority
rider acceptance history
current workload
historical performance
service zone
reliability
customer requirements
8. Matching Strategy

The first implementation should use a hybrid scoring system.

Example:

match_score =
    distance_score
  + eta_score
  + availability_score
  + reliability_score
  + workload_score

AI can later learn the optimal weighting.

9. AI Matching Workflow
Delivery Created
       |
       v
Find Eligible Riders
       |
       v
Apply Hard Constraints
       |
       v
Calculate Candidate Features
       |
       v
AI Scoring
       |
       v
Rank Candidates
       |
       v
Dispatch Engine
       |
       v
Offer Delivery
       |
       +---- rejected ----> next candidate
       |
       +---- accepted ----> rider assigned

AI must not recommend riders who violate hard operational constraints.

Examples:

suspended rider
offline rider
unverified rider
incompatible vehicle
rider outside service restrictions
10. Demand Forecasting
Objective

Predict delivery demand by:

location
time
day
service zone

Example:

Kano Central
08:00–09:00 → LOW
12:00–13:00 → MEDIUM
17:00–19:00 → HIGH
Required Data

The system should collect:

delivery timestamps
pickup zone
destination zone
delivery count
cancellation count
day of week
time of day
public holidays
weather
special events where available
11. Demand Forecast Output

Example:

{
"zone": "Kano Central",
"forecastWindow": "17:00-18:00",
"expectedDeliveries": 43,
"confidence": 0.78
}

Forecasts may be used by operations to:

prepare riders
position riders
identify busy zones
plan incentives
12. Intelligent Pricing

AI should NOT initially determine the final customer price.

Pricing must remain deterministic and auditable.

AI may initially provide a demand signal.

Example:

Demand Level = HIGH

The pricing engine may then apply a predefined business rule.

Later:

AI Demand Prediction
        |
        v
Pricing Engine
        |
        v
Business Constraints
        |
        v
Final Price

This prevents an opaque model from arbitrarily charging customers.

13. Fraud and Anomaly Detection

Future fraud detection may identify unusual patterns such as:

repeated failed payments
abnormal cancellation behaviour
suspicious account activity
unusual delivery patterns
repeated high-value transactions
rider location anomalies
impossible travel speeds

The initial system should use deterministic rules.

Machine learning should be introduced once sufficient historical data exists.

14. Customer Support AI

The platform may include an AI customer support assistant.

Potential capabilities:

delivery status questions
pricing explanation
rider arrival information
cancellation policy
payment assistance
account assistance
FAQ responses

The assistant must retrieve authoritative information from the backend.

It must not invent:

delivery status
prices
refunds
payment confirmations
rider information
15. Customer Support Architecture
Customer
   |
   v
AI Assistant
   |
   +---- Knowledge Base
   |
   +---- Backend API
   |
   +---- Delivery Data
   |
   v
Response

The AI assistant should use retrieval and controlled tool access.

It should not receive unrestricted database access.

16. AI Tool Calling

The support assistant may have controlled tools such as:

get_delivery_status()

get_delivery_eta()

get_payment_status()

get_customer_profile()

get_cancellation_policy()

create_support_ticket()

Each tool must enforce authorization independently.

The model does not receive unrestricted access to the system.

17. Local Language Support

A future differentiating feature is multilingual interaction.

Potential languages include:

English
Hausa

The system should eventually support customer interactions in Hausa.

This is particularly relevant to the Kano market.

The language layer must not alter transactional facts.

For example:

English:

"Your rider is 8 minutes away."

Hausa:

"Direban ka yana da kusan minti 8 ya iso."

Both responses must originate from the same backend delivery data.

18. AI Data Pipeline

Operational data should eventually flow into an analytical pipeline.

PostgreSQL
    |
    v
Data Extraction
    |
    v
Feature Engineering
    |
    v
Training Dataset
    |
    v
Model Training
    |
    v
Model Validation
    |
    v
Model Registry
    |
    v
Production Model

Training data should be separated from transactional application data.

19. Feature Store

A dedicated feature store is not required for the MVP.

Initially, features can be generated directly from analytical datasets.

A feature store may be introduced when:

model count increases
real-time inference becomes important
feature reuse becomes significant
model-serving complexity increases
20. Model Versioning

Every production model must have a version.

Example:

eta-v1

eta-v2

rider-match-v1

Each prediction should record the model version where appropriate.

This enables:

model comparison
rollback
debugging
performance monitoring
21. Model Evaluation

Models must be evaluated using measurable metrics.

ETA:

MAE
RMSE
percentile error
prediction bias

Demand forecasting:

MAE
RMSE
MAPE where appropriate

Matching:

rider acceptance rate
assignment time
delivery completion time
cancellation rate

Fraud:

precision
recall
false-positive rate

AI performance must be measured against business outcomes, not just model
accuracy.

22. AI Fallback Strategy

Every AI-powered operation must have a deterministic fallback.

Example:

AI ETA available
       |
       +---- YES ---> AI ETA
       |
       +---- NO ----> Rule-based ETA

For rider matching:

AI scoring available
       |
       +---- YES ---> AI ranking
       |
       +---- NO ----> distance/availability ranking

The platform must continue operating if the AI service becomes unavailable.

23. AI Service Failure

If the AI service:

times out
returns invalid output
becomes unavailable
produces unacceptable confidence
returns malformed data

the backend must reject the AI result and use a fallback.

AI failure must never prevent basic delivery operations.

24. AI Security

The AI service must not have direct unrestricted access to production
transactional tables.

Access should occur through:

controlled APIs
read-only analytical datasets
approved data pipelines

Sensitive data should be minimized.

Passwords, authentication tokens, payment credentials, and unnecessary
personal information must never be included in model training datasets.

25. AI Privacy

Training datasets should remove or minimize personally identifiable
information where it is not required.

Examples:

Instead of storing:

customer_name = "John Doe"

a training dataset may use:

customer_id_hash = "..."

Only information necessary for the model should be retained.

26. AI Observability

AI inference should record operational metrics such as:

latency
model version
request count
error count
fallback count
prediction confidence
model outcome where available

This enables monitoring of model degradation.

27. Human Oversight

AI recommendations should not automatically perform high-risk operations
without appropriate business controls.

Examples:

AI may recommend:

rider assignment
pricing adjustment
fraud risk
demand level

But business rules determine the final action.

28. MVP AI Scope

The first release should prioritize:

1. ETA prediction

Useful to customers and operations.

2. Intelligent rider matching

Useful to the core delivery operation.

3. AI customer support

Useful for customer experience and product differentiation.

4. Hausa language support

Useful for localization and market differentiation.

29. Deferred AI Features

The following should be postponed until sufficient data exists:

advanced dynamic pricing
fraud ML
demand forecasting
route optimization
multi-order optimization
predictive rider incentives
automated fleet positioning
30. Data Collection Before AI

From the first production delivery, the system should record:

request time
quote time
assignment time
rider offer time
rider response time
pickup arrival
pickup completion
destination arrival
delivery completion
cancellation
distance
location
zone
vehicle type
rider identity
delivery priority
weather where available

This data creates the foundation for future models.

31. AI Roadmap
Phase 1

Platform foundation.

No dependency on AI.

Phase 2

Collect operational data.

Deploy:

rule-based ETA
rule-based rider matching
Phase 3

Introduce AI-assisted:

ETA prediction
rider ranking
customer support
Phase 4

Introduce:

demand forecasting
anomaly detection
operational analytics
Phase 5

Introduce advanced optimization:

dynamic dispatch
route optimization
pricing intelligence
multi-order optimization
32. Core Principle

The Kano Delivery Platform is a logistics platform first and an AI platform
second.

AI exists to improve the logistics operation.

The system must remain useful, safe, and operational when every AI component
is unavailable.


### Our architecture is now taking shape

The full flow is:

```text
                    ┌─────────────────────┐
                    │    Flutter Apps     │
                    │ Customer / Rider    │
                    └──────────┬──────────┘
                               │
                               ▼
                    ┌─────────────────────┐
                    │     NestJS API      │
                    │ Auth / Delivery /   │
                    │ Payment / Dispatch  │
                    └───────┬───────┬─────┘
                            │       │
                 ┌──────────┘       └──────────┐
                 ▼                             ▼
       ┌─────────────────┐            ┌─────────────────┐
       │ PostgreSQL      │            │     Redis       │
       │ + PostGIS       │            │ Cache / Queue   │
       └────────┬────────┘            └─────────────────┘
                │
                │ operational data
                ▼
       ┌─────────────────────┐
       │    AI Service       │
       │ Python + FastAPI    │
       ├─────────────────────┤
       │ ETA                 │
       │ Rider Matching      │
       │ Forecasting         │
       │ Support Intelligence│
       └─────────────────────┘

And there is a crucial strategic principle here:

We are not going to build an "AI delivery app." We are building a delivery platform whose accumulated operational data eventually becomes a competitive moat.

That distinction matters enormously. The first version can be copied. A functioning dispatch network plus years of localized Kano delivery data is much harder to copy.

Commit it
git add docs/ai-strategy.md
git commit -m "docs: define AI strategy"
git push

Then we're done with the major architecture documentation.

Next step is no longer documentation. We start building.

The first implementation sequence should be:

1. Docker infrastructure
        ↓
2. PostgreSQL + PostGIS
        ↓
3. Redis
        ↓
4. NestJS backend
        ↓
5. Prisma
        ↓
6. Database migration
        ↓
7. Authentication
        ↓
8. Flutter application
        ↓
9. Basic delivery workflow