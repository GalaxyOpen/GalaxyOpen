import pandas as pd
from pathlib import Path

path = Path(__file__).resolve().parent / "data" / "retention_analysis.csv"
df = pd.read_csv(path)

# 1. 데이터 구조 확인
print("데이터 크기:", df.shape)
print("\n분석 유형별 행 수:")
print(df["analysis_type"].value_counts())

# 2. 분석 유형별 데이터 분리
daily = df[df["analysis_type"] == "daily"].copy()
behavior = df[df["analysis_type"] == "behavior"].copy()

# 3. 기존 SQL 결과와 교차 검증
checks = {
    "전체 데이터 크기": df.shape == (137, 13),
    "날짜별 신규 유저": daily["user_count"].sum() == 4319,
    "날짜별 D1 관측 대상": daily["d1_eligible_users"].sum() == 4251,
    "행동 그룹 신규 유저": behavior["user_count"].sum() == 3998,
    "행동 그룹 D1 재접속": behavior["d1_returned_users"].sum() == 718,
    "행동 그룹 D7 재접속": behavior["d7_returned_users"].sum() == 191,
    "SQL 검증 결과": df["validation_result"].dropna().tolist() == ["PASS"] * 3
}

print("\nPython 데이터 검증 결과:")
for name, passed in checks.items():
    print(f"{name}: {'PASS' if passed else 'CHECK'}")

print("\n최종 검증:", "PASS" if all(checks.values()) else "CHECK")

import matplotlib.pyplot as plt

# 검증 실패 시 그래프 생성 중단
if not all(checks.values()):
    raise SystemExit("데이터 검증 실패: CSV를 확인하세요.")

# 4. 그래프 저장 폴더 생성
output_dir = path.parent.parent / "outputs"
output_dir.mkdir(exist_ok=True)

# 5. 그룹별 리텐션 막대그래프
plot_df = behavior.set_index("group_name").loc[
    ["completed", "started_no_completion", "no_start_or_completion"]
]

plot_df.index = [
    "Completed\n(n=2,372)",
    "Started, not completed\n(n=1,113)",
    "No start or completion\n(n=513)"
]

ax = plot_df[["d1_retention_pct", "d7_retention_pct"]].plot(
    kind="bar",
    figsize=(10, 6),
    color=["#376C9A", "#E99B45"],
    width=0.65,
    rot=0
)

ax.set_title("Retention by First-Day Gameplay", fontsize=16)
ax.set_xlabel("")
ax.set_ylabel("Retention (%)")
ax.set_ylim(0, 30)
ax.legend(["D1 Retention", "D7 Retention"])
ax.grid(axis="y", alpha=0.25)
ax.set_axisbelow(True)

for container in ax.containers:
    ax.bar_label(container, fmt="%.2f%%", padding=3)

plt.tight_layout()
plt.savefig(output_dir / "behavior_retention.png", dpi=200)
plt.show()
