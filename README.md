# Industrial Pump Predictive Maintenance & Fault Detection

An end to end **Process Systems Engineering (PSE)** data pipeline that transforms raw plant historian sensor logs into an early warning fault detection system for industrial rotating equipment.



## 1. Engineering Problem & Motivation
Unplanned pump failures in chemical plants can trigger cascading unit shutdowns and multi day outages. Using 1 minute multivariate sensor logs from an industrial pump (**220,320 rows** across 153 days), this project builds a data driven monitoring pipeline to:
* Diagnose historical downtime cycles and pre failure sensor drift using SQL.
* Train a machine learning classifier capable of handling severe class imbalance (99.9%+ normal operation).
* Implement control room **alert flagging logic** that maximizes failure detection (**Recall**) while suppressing false alarm fatigue (**Precision**).



## 2. Dataset & Pipeline Architecture

* **Source:** Kaggle Pump Sensor Data (`220,320` rows, `52` raw sensors, `machine_status` labels: `205,836 NORMAL`, `14,477 RECOVERING`, `7 BROKEN`).
* **Data Cleaning (`01_data_cleaning.ipynb`):**
  * Dropped `Unnamed: 0`, `sensor_15` (100% null), and `sensor_50` 
  (35% null).
  * Indexed chronologically by `timestamp` and imputed brief instrumentation dropouts using forward fill followed by backward fill (`ffill().bfill()`), resulting in `50` clean sensors with `0` missing values.
* **SQL Historian Analysis (`sql/pump_analysis.sql`):**
  * Loaded cleaned logs into a local SQLite database (`pump_sensors.db`).
  * Used CTEs and window functions (`LAG`/`LEAD`) to isolate state transitions, quantify unplanned downtime cycles (peaking at **139.85 hours**), and identify pre failure drift on key tags such as `sensor_04`.
* **EDA & Diagnostics (`02_eda_visuals.ipynb`):**
  * Visualized multi month sensor timelines against failure events and mapped sensor to sensor correlations, revealing strong multicollinearity across instrumentation clusters.
* **ML Modeling & Alert Logic (`03_ml_predictive_model.ipynb`):**
  * Engineered 15 minute and 60 minute rolling means and standard deviations (`62` total features).
  * Mapped `NORMAL` to `0` and abnormal states (`BROKEN`/`RECOVERING`) to `1`, using a strict **chronological 80/20 train/test split** (no shuffling) to prevent future data leakage.



## 3. Model Performance & Alert Flagging Logic

Because accuracy (`~1.00`) is misleading on heavily imbalanced plant data, all models were evaluated strictly on **Class 1 (`ABNORMAL`)** metrics on the unseen final 20% test timeline:

| Model / System Stage | Precision | Recall | F1-Score | Engineering Takeaway |
| :--- | :---: | :---: | :---: | :--- |
| **Logistic Regression** *(Baseline, Scaled)* | `0.39` | `0.78` | `0.52` | Linear baseline; high false-alarm rate. |
| **Random Forest** *(100 Trees, Default `0.50` Cutoff)* | **`0.94`** | `0.58` | `0.72` | Cut false alarms to just 3 across 77,016 normal minutes, but missed 32 abnormal minutes. |
| **Random Forest + Alert Logic** *(`>= 0.30` + 3-Min Rule)* | `0.74` | **`0.95`** | **`0.83`** | **Production system:** Catches 95% of abnormal minutes while filtering out single minute sensor spikes. |

### Control Room Alert Logic (De Bouncing)
Instead of relying on a hard coded `0.50` classification cutoff, raw failure probabilities were extracted via `.predict_proba()[:, 1]` and passed through a two-layer operational rule:
1. **Probability Threshold (`>= 0.30`):** Lowers the sensitivity cutoff to catch developing faults earlier.
2. **3 Minute Persistence (`rolling(3).sum() == 3`):** Requires the failure probability to remain above `0.30` for 3 consecutive minutes before raising an alert, eliminating isolated 1 minute sensor glitches.



## 4. Key Visual Diagnostics

### Model Confusion Matrix (Default Random Forest)
![Confusion Matrix](confusion_matrix.png)

### Top 10 Feature Importances
Engineered rolling features led by the **`sensor_00` 15-minute rolling mean** outperformed all raw single minute sensor readings, confirming that short term trend behavior is the strongest predictor of pump degradation.
![Feature Importance](feature_importance.png)

### Test Set Failure Probability & Alert Timeline
![Alert Timeline](alert_timeline.png)

---

## 5. Repository Structure

```text
pump_project/
├── 01_data_cleaning.ipynb        # Data inspection, scrubbing, and imputation
├── 02_eda_visuals.ipynb          # Sensor timelines and correlation heatmap
├── 03_ml_predictive_model.ipynb  # Rolling features, LR/RF models, and alert logic
├── sql/
│   └── pump_analysis.sql         # SQLite historian queries (downtime & pre-failure drift)
├── confusion_matrix.png          # Random Forest confusion matrix
├── feature_importance.png        # Top 10 predictive features
├── alert_timeline.png            # Actual vs. 3-minute de-bounced alerts
└── README.md

