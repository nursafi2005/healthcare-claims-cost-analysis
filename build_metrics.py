import pandas as pd

df = pd.read_csv('data/claims_data.csv', parse_dates=['date'])

# Monthly aggregation
monthly = df.groupby(pd.Grouper(key='date', freq='M')).agg(
    total_cost=('cost','sum'),
    claims=('claim_id','count')
).reset_index()

# Top members
top_members = df.groupby('member_id')['cost'].sum().sort_values(ascending=False).head(20).reset_index()

monthly.to_csv('outputs/monthly_metrics.csv', index=False)
top_members.to_csv('outputs/top_members.csv', index=False)

print('Artifacts written to outputs/')
