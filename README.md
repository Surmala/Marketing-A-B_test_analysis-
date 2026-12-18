# Marketing A/B Test Analysis (SQL + Python + Power BI)

Did showing ads actually drive more purchases than showing a neutral public service announcement (PSA)? This project answers that with SQL (MySQL) for exploration and a chi-square test in Python for statistical validation.

**Tools:** MySQL, Python (SciPy), Power BI
**Dataset:** [Marketing A/B Testing (Kaggle)](https://www.kaggle.com/datasets/faviovaz/marketing-ab-testing) | ~588k users, no missing values

---

## 1. Overview

A marketing experiment split users into two groups: the **ad group** saw the advertisement, and the **PSA group** (control) saw a neutral public service announcement. The business question: **did the ads lift conversion, and when and how much exposure works best?**

| Column | Description |
|---|---|
| `user_id` | Unique user identifier |
| `test_group` | `ad` or `psa` |
| `converted` | 1- TRUE if the user bought the product, 0-FALSE if not |
| `total_ads` | Number of ads the user saw |
| `most_ads_day` | Day of the week the user saw the most ads |
| `most_ads_hour` | Hour of the day the user saw the most ads |

---

## 2. Approach

1. **Loaded and validated the data** in MySQL (row count, preview, column types).
2. **Checked group sizes first.** The split is highly imbalanced (~96% ad / ~4% PSA).
3. **Compared conversion rates** between the two groups.
4. **Segmented by ad exposure** (1-10, 11-50, 51-100, 100+ ads) to see how frequency relates to conversion.
5. **Analysed timing**: conversion by day of week and by hour of day.
6. **Validated with a chi-square test** in Python to confirm the lift is not due to chance.

### Key SQL

```sql
-- Group split
SELECT
    test_group,
    COUNT(*) AS users,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_total
FROM marketing_ab
GROUP BY test_group;

-- Conversion rate by group
SELECT
    test_group,
    COUNT(*) AS total_users,
    SUM(converted) AS converted_users,
    ROUND(SUM(converted) * 100.0 / COUNT(*), 2) AS conversion_rate_pct
FROM marketing_ab
GROUP BY test_group;

-- Conversion by ad volume (ad group only)
SELECT
    CASE
        WHEN total_ads BETWEEN 1 AND 10  THEN '1-10 ads'
        WHEN total_ads BETWEEN 11 AND 50 THEN '11-50 ads'
        WHEN total_ads BETWEEN 51 AND 100 THEN '51-100 ads'
        ELSE '100+ ads'
    END AS ads_bucket,
    COUNT(*) AS users,
    ROUND(SUM(converted) * 100.0 / COUNT(*), 2) AS conversion_rate_pct
FROM marketing_ab
WHERE test_group = 'ad'
GROUP BY ads_bucket
ORDER BY MIN(total_ads);

-- Conversion by day of week (ad group only)
SELECT
    most_ads_day,
    COUNT(*) AS users,
    SUM(converted) AS conversions,
    ROUND(SUM(converted) * 100.0 / COUNT(*), 2) AS conversion_rate_pct
FROM marketing_ab
WHERE test_group = 'ad'
GROUP BY most_ads_day
ORDER BY conversion_rate_pct DESC;

-- Top 5 hours (ad group only)
SELECT
    most_ads_hour,
    COUNT(*) AS users,
    ROUND(SUM(converted) * 100.0 / COUNT(*), 2) AS conversion_rate_pct
FROM marketing_ab
WHERE test_group = 'ad'
GROUP BY most_ads_hour
ORDER BY conversion_rate_pct DESC
LIMIT 5;
```

### Statistical test (Python)

```python
from scipy.stats import chi2_contingency

contingency = [
    [14423, 550154],  # ad:  converted, not converted
    [420,   23104]    # psa: converted, not converted
]

chi2, p, dof, expected = chi2_contingency(contingency)
print(f"Chi-square: {chi2:.2f}, p-value: {p:.2e}")
```

---

## 3. Findings

| Group | Users | Conversions | Conversion rate |
|---|---|---|---|
| Ad | ~564.6k | 14,423 | **2.55%** |
| PSA | ~23.5k | 420 | **1.79%** |

- **Ads worked.** 2.55% vs 1.79% is a **~43% relative lift** (0.76 percentage points).
- **The lift is statistically significant.** Chi-square = 54.01, p ≈ 2e-13, so the result is not noise.
- **More exposure, higher conversion.** No drop-off was found at high volumes.

| Ads seen | Users | Conversion rate |
|---|---|---|
| 1-10 | 249,499 | 0.33% |
| 11-50 | 248,875 | 1.89% |
| 51-100 | 44,149 | 11.63% |
| 100+ | 22,054 | 17.14% |

- **Best day:** Monday (3.32%). Weakest: Saturday (2.13%), a spread of 1.19 percentage points.
- **Best hours:** 16:00 (3.09%) and 20:00 (3.03%), followed closely by 15:00 and 21:00. Mid-to-late afternoon and early evening outperform the rest of the day.
## Dashboard Preview

![Overview](images/page1_overview.png)
![Ad Exposure](images/page2_ad_exposure.png)
![Timing](images/page3_timing.png)

**Output:**

![Chi-square output](images/chi_square_output.png)
### Recommendations

1. Keep running the ad campaign; it produces a significant, measurable lift over the control.
2. Concentrate spend on Mondays and on the 15:00-16:00 and 20:00-21:00 windows.
3. Test frequency capping and retargeting before scaling exposure, since the frequency result may not be causal (see limitations).

---

## 4. Limitations

- **Imbalanced groups (96% / 4%).** The chi-square test accounts for this mathematically, but comparisons should still be read with caution.
- **Unknown assignment method.** There is no information on whether users were randomly assigned. If high-intent buyers were shown more ads, the frequency-conversion relationship is **correlation, not causation**.
- **No demographics or dates.** Segment effects (age, location, device) and seasonality cannot be examined.
- **"Most ads" day and hour** describe peak exposure only, not the exact time of conversion.

---

## 5. Repository structure

```
├── README.md
├── sql/
│   └── marketing_ab_analysis.sql
├── python/
│   └── chi_square_test.py
├── dashboard/
│   └── marketing_ab_dashboard.pbix
└── images/
    └── dashboard_preview.png
```

---

