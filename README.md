# ecommerce-analytics

Small side project. Grabbed a UK online retail dataset (~50k transactions, 2023–2024) and ran through it with SQL + pandas to see what would fall out. Ended up doing some RFM segmentation on the customer base, which turned into the most interesting part.

I'm Ami. I do data analysis and web dev. Usually work in French and English. [plumepixxel.com](https://plumepixxel.com) if you want to see my studio work.

## what I wanted to know

- Is revenue seasonal, and if so how much?
- Which products actually matter vs. which ones just look like they do
- Any non-UK markets worth paying attention to
- Can I segment the customer base in a way that would actually be useful to a marketing team

## how I did it

SQL to pull the data out, pandas to clean it and do the grouping, matplotlib + seaborn for charts. Notebook is in `notebooks/analysis.ipynb`. SQL version of the same analysis is in `sql/queries.sql` if you prefer that.

## what I found

**Q4 is huge.** November/December revenue roughly doubles the monthly baseline. Not surprising for a gifting retailer, but the size of the lift was bigger than I expected.

![monthly revenue](visualizations/01_monthly_revenue_trend.png)

**Top products are very top-heavy.** Pearl necklace, signature perfume, and silk scarf are carrying a disproportionate share. Probably worth making sure those never go out of stock.

![top products](visualizations/02_top_products.png)

**France, Germany, Ireland are the secondary markets.** UK dominates (no surprise), but these three are big enough that a translated landing page might actually move the needle.

![country revenue](visualizations/03_revenue_by_country.png)

**RFM was the most interesting part.** I scored each customer on Recency / Frequency / Monetary (quartiles, added up, then bucketed into segments). Champions, roughly the top quarter of customers, generate about 37% of revenue. The "At Risk" segment stood out to me: these are people who used to buy and recently stopped. That's the group I'd spend win-back money on first.

![rfm](visualizations/05_rfm_segmentation.png)

## running it yourself

```
pip install -r requirements.txt
jupyter notebook notebooks/analysis.ipynb
```

Dataset is a synthetic sample I generated, modeled on the patterns of UCI's Online Retail II dataset but self-contained so the repo is fully reproducible.

## contact

ami · [linkedin](https://www.linkedin.com/in/ami-ba-mbengue) · [github](https://github.com/keamina)
