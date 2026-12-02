# 💳 Financial Transactions SQL Analysis

## 📌 Project Overview
This project explores a synthetic financial transactions dataset (from Kaggle) using **Google BigQuery**. By querying and joining three core relational tables—`users`, `cards`, and `transactions`—this analysis uncovers spending behaviors, payment channel performance, credit limit distributions, and dormant card opportunities.

* **Tools Used:** Google BigQuery (SQL), GitHub
* **Core SQL Techniques:** `WHERE` filtering, Aggregate Functions (`SUM`, `MAX`, `MIN`), Multi-column `GROUP BY`, `INNER JOIN`, `LEFT JOIN` with `IS NULL` detection, `ORDER BY`, `LIMIT`
* **Full SQL Script:** [View all queries in `sql_queries.sql`](./sql_queries.sql)

---

## 🗂️ Dataset Schema
Sourced from the Kaggle *Financial Transactions Dataset* (2010s banking records), utilizing three core tables in Google BigQuery:

* **`users`**: Customer demographics and financial profiles (`id`, `gender`, `yearly_income`, etc.).
* **`cards`**: Credit/debit card attributes and credit limits (`id`, `client_id`, `card_brand`, `card_type`, `credit_limit`, `card_on_dark_web`). Links to `users` via `client_id`.
* **`transactions`**: Granular transaction logs, payment channels, MCC codes, and error flags (`id`, `client_id`, `card_id`, `amount`, `use_chip`, `mcc`, `errors`). Links to `users` and `cards`.


## 🔍 Business Questions & Analysis

### 1. High-Value Transaction Error Analysis
**Business Question:** Which transactions had an amount greater than $500 and resulted in a system error? Sort the results by transaction amount in descending order to prioritize high-risk anomalies.

<details>
<summary><b>Click to view SQL Query</b></summary>

```sql
SELECT 
    id AS transaction_id,
    client_id,
    date,
    amount,
    use_chip,
    errors
FROM 
    `empirical-oven-516500-v9.bank_data.transactions`
WHERE 
    amount > 500 
    AND errors IS NOT NULL
ORDER BY 
    amount DESC
LIMIT 10;
```
</details>

**Query Result:**

| transaction_id | client_id | date | amount | use_chip | errors |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 7564126 | 708 | 2010-01-23 19:45:00 UTC | \$575.82 | Swipe Transaction | Bad PIN |
| 7536966 | 1168 | 2010-01-16 19:43:00 UTC | \$531.24 | Online Transaction | Insufficient Balance |

> 💡 **Key Takeaway:** Only two transactions over $500 failed—one due to an incorrect PIN (Bad PIN) and another from Insufficient Balance. Flagging these helps separate potential fraud attempts from routine credit limit declines.

---

### 2. Transaction Volume & Extremes by Payment Method
**Business Question:** Among all successful transactions (where no errors occurred), what is the total transaction amount, maximum single transaction, and minimum single transaction for each payment method (`use_chip`)?

<details>
<summary><b>Click to view SQL Query</b></summary>

```sql
SELECT 
    use_chip AS payment_method,
    SUM(amount) AS total_amount,
    MAX(amount) AS max_transaction,
    MIN(amount) AS min_transaction
FROM 
    `empirical-oven-516500-v9.bank_data.transactions`
WHERE 
    errors IS NULL
GROUP BY 
    use_chip
ORDER BY 
    total_amount DESC;
```
</details>

**Query Result:**

| payment_method | total_amount | max_transaction | min_transaction |
| :--- | :--- | :--- | :--- |
| Swipe Transaction | \$7,257,508.72 | \$4,004.73 | -\$500.00 |
| Online Transaction | \$1,256,046.78 | \$3,975.45 | -\$498.00 |

> 💡 **Key Takeaway:** Swipe Transaction makes up the bulk of spending at $7.26M (nearly 6x higher than online). The negative minimums (-$500 and -$498) show refunds, which is why I filtered amount > 0 in later queries to isolate actual purchases.

---

### 3. Credit Limit Distribution by Card Brand and Type
**Business Question:** Excluding cards compromised on the dark web (`card_on_dark_web = FALSE`), what is the total credit limit, highest credit limit, and lowest credit limit across different card brands (`card_brand`) and card types (`card_type`)?

<details>
<summary><b>Click to view SQL Query</b></summary>

```sql
SELECT 
    card_brand,
    card_type,
    SUM(credit_limit) AS total_credit_limit,
    MAX(credit_limit) AS max_credit_limit,
    MIN(credit_limit) AS min_credit_limit
FROM 
    `empirical-oven-516500-v9.bank_data.cards`
WHERE 
    card_on_dark_web = FALSE
GROUP BY 
    card_brand, 
    card_type
ORDER BY 
    total_credit_limit DESC;
```
</details>

**Query Result:**

| card_brand | card_type | total_credit_limit | max_credit_limit | min_credit_limit |
| :--- | :--- | :--- | :--- | :--- |
| Mastercard | Debit | \$40,050,847 | \$151,223 | \$0 |
| Visa | Debit | \$25,105,900 | \$132,439 | \$1 |
| Visa | Credit | \$9,160,700 | \$98,100 | \$0 |
| Mastercard | Credit | \$6,967,000 | \$55,300 | \$0 |
| Amex | Credit | \$4,597,400 | \$89,900 | \$0 |
| Discover | Credit | \$2,260,600 | \$44,200 | \$0 |
| Mastercard | Debit (Prepaid) | \$24,810 | \$130 | \$0 |
| Visa | Debit (Prepaid) | \$12,441 | \$145 | \$0 |

> 💡 **Key Takeaway:** Standard Debit cards hold most of the total available limits (led by Mastercard at $40.05M), while Prepaid Debit cards are strictly capped at $130–$145. Minimum limits of $0 indicate accounts with zero balance or unactivated cards.


---

### 4. Active User Spending Analysis by Gender and Merchant Category
**Business Question:** For active users with valid transactions (amount > $0), what is the total spending and single highest purchase across different genders (`gender`) and merchant category codes (`mcc`)? Return the top 10 highest-spending combinations.

<details>
<summary><b>Click to view SQL Query</b></summary>

```sql
SELECT 
    u.gender,
    t.mcc AS merchant_category_code,
    CASE
        WHEN t.mcc = 4829 THEN 'Money Transfer'
        WHEN t.mcc = 5541 THEN 'Service Stations'
        WHEN t.mcc = 5411 THEN 'Grocery Stores, Supermarkets'
        WHEN t.mcc = 5300 THEN 'Wholesale Clubs'
        WHEN t.mcc = 5499 THEN 'Miscellaneous Food Stores'
        ELSE 'Other Categories'
    END AS category_name,     
    SUM(t.amount) AS total_spent,
    MAX(t.amount) AS highest_single_purchase
FROM 
    `empirical-oven-516500-v9.bank_data.users ` AS u
INNER JOIN 
    `empirical-oven-516500-v9.bank_data.transactions` AS t
    ON u.id = t.client_id
WHERE 
    t.amount > 0
GROUP BY 
    u.gender,
    t.mcc
ORDER BY 
    total_spent DESC
LIMIT 10;
```
</details>

**Query Result (Top 10):**

| gender | merchant_category_code | category_name | total_spent | highest_single_purchase |
| :--- | :--- | :--- | :--- | :--- |
| Male | 4829 | Money Transfer | \$419,560.00 | \$300.00 |
| Female | 4829 | Money Transfer | \$406,380.00 | \$460.00 |
| Female | 5541 | Service Stations | \$398,863.29 | \$280.49 |
| Male | 5541 | Service Stations | \$388,231.75 | \$285.71 |
| Female | 5411 | Grocery Stores, Supermarkets | \$321,771.87 | \$386.42 |
| Female | 5300 | Wholesale Clubs | \$307,608.39 | \$2,680.80 |
| Female | 5499 | Miscellaneous Food Stores | \$299,758.88 | \$185.81 |
| Male | 5411 | Grocery Stores, Supermarkets | \$296,895.97 | \$315.43 |
| Male | 5499 | Miscellaneous Food Stores | \$291,515.76 | \$180.78 |
| Male | 5300 | Wholesale Clubs | \$283,492.49 | \$1,570.60 |

> 💡 **Key Takeaway:** Spending patterns are very similar across both genders—Money Transfers and Service Stations lead overall volume through frequent, smaller payments. Meanwhile, Wholesale Clubs account for the biggest single purchases ($2,680.80 for females and $1,570.60 for males).


---

### 5. Dormant Card Detection (Zero-Transaction Cards)
**Business Question:** Which issued cards in the system have never been used for any transaction? Group these dormant cards by card brand and card type, and calculate their total unused credit limit.

<details>
<summary><b>Click to view SQL Query</b></summary>

```sql
SELECT 
    c.card_brand,
    c.card_type,
    SUM(c.credit_limit) AS total_unused_credit_limit
FROM 
    `empirical-oven-516500-v9.bank_data.cards` AS c
LEFT JOIN 
    `empirical-oven-516500-v9.bank_data.transactions` AS t
    ON c.id = t.card_id
WHERE 
    t.id IS NULL
GROUP BY 
    c.card_brand, 
    c.card_type
ORDER BY 
    total_unused_credit_limit DESC;
```
</details>

**Query Result:**

| card_brand | card_type | total_unused_credit_limit |
| :--- | :--- | :--- |
| Mastercard | Debit | \$24,254,618 |
| Visa | Debit | \$15,374,746 |
| Visa | Credit | \$5,080,800 |
| Mastercard | Credit | \$3,917,700 |
| Amex | Credit | \$2,602,200 |
| Discover | Credit | \$1,254,600 |
| Mastercard | Debit (Prepaid) | \$14,455 |
| Visa | Debit (Prepaid) | \$8,243 |

> 💡 **Key Takeaway:** Using `LEFT JOIN` with `IS NULL` shows that over **\$52.5M** in total limits sits on cards with zero transaction history—mostly concentrated in **Mastercard Debit (\$24.25M)** and **Visa Debit (\$15.37M)**. Targeting these inactive accounts with first-purchase incentives could help activate dormant users.


---

## 📈 Summary of Key Business Insights
1. **Payment Channels:** `Swipe Transaction` accounts for **\$7.26M** in spending (nearly 6x more than online transactions), while negative minimums (`-$500` and `-$498`) highlight the need to filter out refunds when analyzing purchase volume.
2. **Credit Limit Distribution:** Standard Debit cards carry the largest share of active limits (led by Mastercard at **\$40.05M**), whereas Prepaid Debit cards are capped at **\$130–\$145**.
3. **Spending Behavior:** Male and female users share similar top categories—**Money Transfers** and **Service Stations** lead total volume, while **Wholesale Clubs** drive the highest single purchases (up to **\$2,680.80**).
4. **Dormant Accounts:** Over **\$52.5M** in issued card limits has never been used, representing a clear opportunity for targeted activation campaigns.

