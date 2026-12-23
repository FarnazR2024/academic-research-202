
from pathlib import Path
import pandas as pd

# مسیر اصلی پروژه
BASE_DIR = Path(__file__).resolve().parent.parent

# مسیر فایل اکسل
DATA_FILE = BASE_DIR / "data" / "iran_panel_data_completed.xlsx"

# مسیر ذخیره گزارش‌ها
OUTPUT_DIR = BASE_DIR / "outputs"
OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

# بررسی وجود فایل
if not DATA_FILE.exists():
    raise FileNotFoundError(
        f"Excel file not found: {DATA_FILE}"
    )

# خواندن تمام شیت‌های فایل اکسل
sheets = pd.read_excel(
    DATA_FILE,
    sheet_name=None
)

report = []

report.append("INITIAL DATA AUDIT")
report.append("=" * 50)

missing_tables = []

for sheet_name, df in sheets.items():

    report.append(f"\nSheet: {sheet_name}")
    report.append(f"Rows: {df.shape[0]}")
    report.append(f"Columns: {df.shape[1]}")

    report.append("\nColumn names:")
    report.extend([str(col) for col in df.columns])

    report.append("\nMissing values:")
    report.append(df.isnull().sum().to_string())

    report.append(
        f"\nDuplicate rows: {df.duplicated().sum()}"
    )

    missing_tables.append(
        df.isnull().sum().rename(sheet_name)
    )

# ذخیره گزارش متنی
report_file = OUTPUT_DIR / "01_data_audit.txt"
report_file.write_text(
    "\n".join(report),
    encoding="utf-8"
)

# ذخیره گزارش داده‌های گمشده
missing_df = pd.concat(
    missing_tables,
    axis=1
)

missing_df.to_csv(
    OUTPUT_DIR / "01_missing_values.csv",
    encoding="utf-8-sig"
)

print("Data audit completed.")
print(f"Number of sheets: {len(sheets)}")
print(f"Report saved to: {report_file}")
print(f"Missing values saved to: {OUTPUT_DIR}")
