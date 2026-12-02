-- ============================================================================
-- Project: Financial Transactions SQL Analysis
-- Database: Google BigQuery
-- ============================================================================

-- Question 1: High-Value Transaction Error Analysis
-- Which transactions had an amount greater than $500 and resulted in a system error?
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
    amount DESC;


-- Question 2: Transaction Volume & Extremes by Payment Method
-- Among all successful transactions, what is the total, max, and min amount by payment method?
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


-- Question 3: Credit Limit Distribution by Card Brand and Type
-- Excluding cards compromised on the dark web, what is the total, max, and min credit limit by brand and type?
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


-- Question 4: Active User Spending Analysis by Gender and Merchant Category
-- For active users (amount > $0), what are the top 10 gender and merchant category combinations by total spending?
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

-- Question 5: Dormant Card Detection (Zero-Transaction Cards)
-- Which issued cards have never been used for any transaction? Calculate total unused credit limit by brand and type.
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
