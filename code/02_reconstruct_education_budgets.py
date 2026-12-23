"""
02_reconstruct_education_budgets.py

Audits education-budget components and tests conditional reconstruction of ECEE.
Important: missing ECEE values are NOT imputed when (ECEE+ECAE)-ECAE equals zero.
A zero residual is not sufficient evidence that the true expenditure was zero,
especially when the published aggregate may have been calculated with missing
components treated as zero.
"""
from pathlib import Path
import numpy as np
import pandas as pd

ROOT = Path(__file__).resolve().parent.parent
DATA_FILE = ROOT / "data" / "iran_panel_data_completed.xlsx"
OUTPUT_DIR = ROOT / "outputs"
OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

SHEET = "Iran_Province_Panel"

if not DATA_FILE.exists():
    raise FileNotFoundError(f"Input workbook not found: {DATA_FILE}")

df = pd.read_excel(DATA_FILE, sheet_name=SHEET)
df["Province"] = df["Province"].ffill()

required = ["Province", "Year", "ECEE", "ECAE", "ECEE+ECAE"]
missing_cols = [c for c in required if c not in df.columns]
if missing_cols:
    raise ValueError(f"Required columns are missing: {missing_cols}")

# Keep original reported values unchanged.
for col in ["ECEE", "ECAE", "ECEE+ECAE"]:
    df[col] = pd.to_numeric(df[col], errors="coerce")

candidate = (
    df["ECEE"].isna()
    & df["ECAE"].notna()
    & df["ECEE+ECAE"].notna()
)
residual = df["ECEE+ECAE"] - df["ECAE"]

df["ECEE_reconstructed_candidate"] = np.where(candidate, residual, np.nan)

# No imputation is performed. Candidate values equal to zero are not accepted
# as true zeros without confirmation from the original budget source.
df["ECEE_reconstruction_status"] = np.select(
    [
        candidate & (residual > 0),
        candidate & np.isclose(residual, 0),
        candidate & (residual < 0),
    ],
    [
        "positive_candidate_requires_source_validation",
        "zero_difference_not_evidence_of_zero_not_imputed",
        "negative_difference_invalid_check_source",
    ],
    default="not_reconstructable_from_available_fields",
)
df["ECEE_used_for_analysis"] = df["ECEE"]

all_components = df[["ECEE", "ECAE", "ECEE+ECAE"]].notna().all(axis=1)
sum_difference = (
    df.loc[all_components, "ECEE"]
    + df.loc[all_components, "ECAE"]
    - df.loc[all_components, "ECEE+ECAE"]
).abs()

summary = pd.DataFrame(
    [
        ("Observations", len(df)),
        ("Provinces", df["Province"].nunique()),
        ("Years", df["Year"].nunique()),
        ("First year", df["Year"].min()),
        ("Last year", df["Year"].max()),
        ("Missing ECEE", df["ECEE"].isna().sum()),
        ("Missing ECAE", df["ECAE"].isna().sum()),
        ("Missing aggregate", df["ECEE+ECAE"].isna().sum()),
        ("Conditional ECEE candidates", int(candidate.sum())),
        ("Candidates with positive residual", int((candidate & (residual > 0)).sum())),
        ("Candidates with zero residual (not imputed)", int((candidate & np.isclose(residual, 0)).sum())),
        ("Candidates with negative residual", int((candidate & (residual < 0)).sum())),
        ("Rows with all three reported values", int(all_components.sum())),
        ("Sum mismatches among complete rows", int((sum_difference > 1e-8).sum())),
        ("ECEE values imputed", 0),
    ],
    columns=["Check", "Result"],
)

missing_by_year = (
    df.groupby("Year")[["ECEE", "ECAE", "ECEE+ECAE"]]
    .agg(lambda s: s.isna().sum())
    .reset_index()
)
missing_by_province = (
    df.groupby("Province")[["ECEE", "ECAE", "ECEE+ECAE"]]
    .agg(lambda s: s.isna().sum())
    .reset_index()
)

output_file = OUTPUT_DIR / "education_budget_reconstruction_audit.xlsx"
with pd.ExcelWriter(output_file, engine="openpyxl") as writer:
    summary.to_excel(writer, sheet_name="Audit summary", index=False)
    df.to_excel(writer, sheet_name="Data and reconstruction status", index=False)
    missing_by_year.to_excel(writer, sheet_name="Missing by year", index=False)
    missing_by_province.to_excel(writer, sheet_name="Missing by province", index=False)

print(summary.to_string(index=False))
print(f"Audit workbook saved to: {output_file}")
