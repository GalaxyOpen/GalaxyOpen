import pandas as pd
from pathlib import Path
from math import sqrt
from statistics import NormalDist

path = Path(__file__).resolve().parent / "data" / "retention_analysis.csv"
df = pd.read_csv(path)
mode = df[df["analysis_type"] == "mode"].set_index("group_name")

# 두 비율 Z검정 및 95% 신뢰구간
def compare_proportions(x1, n1, x2, n2):
    p1 = x1 / n1
    p2 = x2 / n2
    pooled = (x1 + x2) / (n1 + n2)

    se = sqrt(pooled * (1 - pooled) * (1 / n1 + 1 / n2))
    z = (p1 - p2) / se
    p_value = 2 * NormalDist().cdf(-abs(z))

    # 비율 차이의 95% 신뢰구간
    se_diff = sqrt(p1 * (1 - p1) / n1 + p2 * (1 - p2) / n2)
    margin = NormalDist().inv_cdf(0.975) * se_diff
    lower = (p1 - p2 - margin) * 100
    upper = (p1 - p2 + margin) * 100

    return (p1 - p2) * 100, z, p_value, lower, upper

# 일반 모드와 quickplay 비교
for day in ["d1", "d7"]:
    normal = mode.loc["normal_only"]
    quickplay = mode.loc["quickplay_only"]

    difference, z, p_value, lower, upper = compare_proportions(
        normal[f"{day}_returned_users"],
        normal[f"{day}_eligible_users"],
        quickplay[f"{day}_returned_users"],
        quickplay[f"{day}_eligible_users"]
    )

    print(f"\n{day.upper()} 일반 vs quickplay")
    print(f"리텐션 차이: {difference:.2f}%p")
    print(f"Z 통계량: {z:.4f}")
    print(f"p-value: {p_value:.6f}")
    print(f"95% 신뢰구간: [{lower:.2f}, {upper:.2f}]%p")
    print("판정:", "귀무가설 기각" if p_value < 0.05 else "귀무가설 기각 못함")
