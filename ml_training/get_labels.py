import pandas as pd

# 1. Read your CSV
df = pd.read_csv('data.csv')

# 2. Get unique diseases and sort them alphabetically (exactly how TensorFlow did)
labels = sorted(df['Label'].dropna().unique().tolist())

# 3. Save them to a text file
with open('labels.txt', 'w') as f:
    f.write('\n'.join(labels))

print(f"✅ Success! Saved {len(labels)} diseases to 'labels.txt'")