# Memo: Simplified onboarding screen

**To:** Head of Growth, PesaPap  **Re:** Onboarding experiment (group A vs group B)  **Data:** 3,000 users, 15 Jan – 13 Jun 2026

## Result

The simplified sign-up screen (group B) converted **13.81%** of users (215 of 1,557) versus **10.46%** (151 of 1,443) on the current screen (group A). That is a lift of **+3.34 percentage points, or +32% relative**. A chi-square test gives p = 0.005, so we reject the hypothesis of no difference at the 5% level. The 95% confidence interval for the lift is **+1.0 to +5.7 points**, which excludes zero. The gain appears in every county and channel, although individual segments are too small to rank.

## Impact

- For every 10,000 new sign-ups, the new screen would bring about **334 extra conversions** (plausible range 101 to 567).
- Directionally, group B users also generated more value: **KES 5,506 GPV per user versus KES 5,132** (+KES 374), with 4.03 versus 3.96 transactions per user. We did not test this difference formally.
- Context: GPV is KES 15.98M across 12,000 transactions, and monthly active users and GPV flattened after April (May GPV was about 3% above April), so a conversion gain addresses a growth plateau.

## Recommendation

**Roll out the simplified onboarding screen.**

1. Launch in stages (for example 50% then 100% of new sign-ups) and watch conversion against the confidence interval, since the true lift may be nearer +1 point than +5.
2. Investigate why the groups are uneven (1,443 vs 1,557) before sign-off.
3. Track 30-day activity and GPV per user for B cohorts to confirm extra conversions turn into usage.

## Caveats

- **Group split:** the 48/52 split is slightly off the expected 50/50 (p = 0.037). County, channel and signup month are balanced, which supports randomisation, but the cause should be confirmed.
- **Scope:** the test measures the conversion step only, not retention or value; "converted" is assumed to mean completing sign-up or onboarding.
- **Segments:** county and channel results are based on 260 to 430 users each and are noisy. Do not target the rollout by segment.
- **Data quality:** about 31% of transactions are dated before the user's signup date, and the dataset is synthetic with unrealistically high activation (98%) and repeat rates (93%). The KPI figures should be validated against production data.
