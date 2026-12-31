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
plt.close()

# 6. 날짜별 리텐션 추이
daily_plot = daily.copy()
daily_plot["date"] = pd.to_datetime(daily_plot["group_name"])
daily_plot = daily_plot.set_index("date").sort_index().asfreq("D")

# 7일 이동 리텐션: 재접속 수 합 / 관측 대상 수 합
for day in ["d1", "d7"]:
    returned = daily_plot[f"{day}_returned_users"].rolling(7, min_periods=1).sum()
    eligible = daily_plot[f"{day}_eligible_users"].rolling(7, min_periods=1).sum()

    rate = returned.div(eligible.where(eligible > 0)) * 100
    cutoff = "2018-10-02" if day == "d1" else "2018-09-26"

    daily_plot[f"{day}_rolling_pct"] = rate.where(
        daily_plot.index <= pd.Timestamp(cutoff)
    )

fig, ax = plt.subplots(figsize=(13, 6))

ax.plot(daily_plot.index, daily_plot["d1_retention_pct"],
        color="#376C9A", alpha=0.25, label="D1 Daily")
ax.plot(daily_plot.index, daily_plot["d7_retention_pct"],
        color="#E99B45", alpha=0.25, label="D7 Daily")
ax.plot(daily_plot.index, daily_plot["d1_rolling_pct"],
        color="#376C9A", linewidth=2.5, label="D1 7-day Rolling")
ax.plot(daily_plot.index, daily_plot["d7_rolling_pct"],
        color="#E99B45", linewidth=2.5, label="D7 7-day Rolling")

ax.set_title("Daily Cohort Retention Trend", fontsize=16)
ax.set_xlabel("First Open Date")
ax.set_ylabel("Retention (%)")
ax.set_ylim(bottom=0)
ax.legend(ncol=2)
ax.grid(axis="y", alpha=0.25)
fig.autofmt_xdate()
plt.tight_layout()
plt.savefig(output_dir / "daily_retention_trend.png", dpi=200)
plt.close()

# 7. 게임 모드별 리텐션
mode = df[df["analysis_type"] == "mode"].copy()
mode_plot = mode.set_index("group_name").loc[
    ["both_modes", "normal_only", "quickplay_only", "no_start"]
]

mode_labels = ["Both Modes", "Normal Only", "Quickplay Only", "No Start"]
mode_plot.index = [
    f"{label}\n(n={count:,})"
    for label, count in zip(mode_labels, mode_plot["user_count"])
]

ax = mode_plot[["d1_retention_pct", "d7_retention_pct"]].plot(
    kind="bar", figsize=(11, 6),
    color=["#376C9A", "#E99B45"], width=0.65, rot=0
)

ax.set_title("Retention by First-Day Game Mode", fontsize=16)
ax.set_xlabel("")
ax.set_ylabel("Retention (%)")
ax.set_ylim(0, 32)
ax.legend(["D1 Retention", "D7 Retention"])
ax.grid(axis="y", alpha=0.25)
ax.set_axisbelow(True)

for container in ax.containers:
    ax.bar_label(container, fmt="%.2f%%", padding=3)

plt.tight_layout()
plt.savefig(output_dir / "mode_retention.png", dpi=200)
plt.close()

# 8. 활동량과 완료 여부별 리텐션
activity = df[df["analysis_type"] == "activity"].copy()
bands = ["1", "2-5", "6+"]
groups = ["completed", "started_no_completion"]

counts = activity.pivot(
    index="group_name", columns="subgroup", values="user_count"
).loc[bands, groups]

fig, axes = plt.subplots(1, 2, figsize=(13, 6), sharey=True)

for ax, metric, title in zip(
    axes,
    ["d1_retention_pct", "d7_retention_pct"],
    ["D1 Retention", "D7 Retention"]
):
    rates = activity.pivot(
        index="group_name", columns="subgroup", values=metric
    ).loc[bands, groups]

    rates.plot(kind="bar", ax=ax, color=["#27877F", "#8B95A5"], rot=0)
    ax.set_title(title)
    ax.set_xlabel("Level Starts on First Day")
    ax.set_ylabel("Retention (%)")
    ax.set_ylim(0, 38)
    ax.legend(["Completed", "Started, not completed"])
    ax.grid(axis="y", alpha=0.25)
    ax.set_axisbelow(True)

    for container, group in zip(ax.containers, groups):
        labels = [f"{rate:.2f}%\n(n={int(count):,})"
                  for rate, count in zip(rates[group], counts[group])]
        ax.bar_label(container, labels=labels, padding=3, fontsize=8)

fig.suptitle("Retention by Gameplay Activity and Completion", fontsize=16)
plt.tight_layout()
plt.savefig(output_dir / "activity_retention.png", dpi=200)
plt.show()
