/********************************************************************
Project: Spatial effects of educational services on regional inequality
File: 01_data_quality_audit.do
Purpose: Import the panel data and audit structure, missingness and
         values requiring source verification.
Software: Stata 16 or newer

Expected project layout:
  data/iran_panel_data_completed.xlsx
  code/stata/01_data_quality_audit.do
  outputs/

This script does NOT estimate the SDM and does NOT change observations
 to obtain predetermined coefficients or p-values.
********************************************************************/

version 16.0
clear all
set more off
capture log close _all

* Run this do-file from the repository root folder.
local input "data/iran_panel_data_completed.xlsx"

capture confirm file "`input'"
if _rc {
    display as error "File not found: `input'"
    display as error "Place iran_panel_data_completed.xlsx in the project's data folder."
    exit 601
}

capture mkdir "outputs"
log using "outputs/01_data_quality_audit.log", text replace

* Import data rows only. Using A2:K373 avoids ambiguity in Excel headers;
* Stata names the imported columns A through K.
import excel using "`input'", sheet("Iran_Province_Panel") ///
    cellrange(A2:K373) allstring clear

rename A province
rename B year
rename C williamson_index
rename D edu_spending_abs
rename E gov_size
rename F gdp_per_capita
rename G unemployment_rate
rename H ecee
rename I capital_expenditure
rename J ecae
rename K ecee_total

* Carry forward province labels in the grouped province-year layout.
replace province = strtrim(province)
replace province = province[_n-1] if province=="" & _n>1

* Remove a stray leading backtick in unemployment rate only.
* This is a formatting cleanup, not a change to the numeric value.
replace unemployment_rate = subinstr(unemployment_rate, char(96), "", .)

* Convert fields to numeric. Do not use force: unexpected text should stop
* the script and be reviewed instead of silently converted to missing.
foreach v in year williamson_index edu_spending_abs gov_size ///
    gdp_per_capita unemployment_rate ecee capital_expenditure ecae ecee_total {
    replace `v' = strtrim(`v')
    destring `v', replace
}

* Keep the original row sequence for traceability to the Excel data rows.
gen long source_row = _n + 1
encode province, gen(province_id)

display as text "----- PANEL STRUCTURE -----"
count
display as result "Observations: " r(N)
egen byte province_tag = tag(province)
count if province_tag
display as result "Distinct provinces: " r(N)
drop province_tag
summarize year, meanonly
display as result "Year range: " %9.0f r(min) " to " %9.0f r(max)

duplicates report province year
capture isid province year
if _rc {
    display as error "ERROR: province-year is not unique. Review duplicates."
    exit 459
}
xtset province_id year

display as text "----- MISSING VALUES -----"
misstable summarize williamson_index edu_spending_abs gov_size ///
    gdp_per_capita unemployment_rate ecee capital_expenditure ecae ecee_total

display as text "----- VALUES THAT CANNOT BE LOGGED -----"
foreach v in williamson_index edu_spending_abs gdp_per_capita ///
    unemployment_rate gov_size {
    count if `v'<=0 & !missing(`v')
    display as result "`v': nonpositive observations = " r(N)
}

* Log variables are generated only for strictly positive observations.
gen double ln_will = ln(williamson_index) if williamson_index>0
gen double ln_edu  = ln(edu_spending_abs) if edu_spending_abs>0
gen double ln_gdp  = ln(gdp_per_capita) if gdp_per_capita>0
gen double ln_gdp_sq = ln_gdp^2 if !missing(ln_gdp)
gen double ln_u    = ln(unemployment_rate) if unemployment_rate>0
gen double ln_gov  = ln(gov_size) if gov_size>0

* Verify the arithmetic identity only where all three fields exist.
gen double component_gap = ecee + ecae - ecee_total ///
    if !missing(ecee, ecae, ecee_total)
gen byte component_mismatch = abs(component_gap)>0.01 ///
    if !missing(component_gap)
count if component_mismatch==1
display as result "ECEE/ECAE total mismatches: " r(N)

* Flag cases where ECEE is missing but ECAE equals the reported total.
* Do not infer that missing ECEE is zero.
gen byte ecee_missing_total_equals_ecae = ///
    missing(ecee) & !missing(ecae, ecee_total) & abs(ecae-ecee_total)<=0.01
count if ecee_missing_total_equals_ecae==1
display as result "ECEE missing and total equals ECAE (review): " r(N)

* Flag extreme values for review; do not winsorize or replace them.
quietly summarize edu_spending_abs, detail
local p1 = r(p1)
local p99 = r(p99)
gen byte edu_outside_p1_p99 = ///
    (edu_spending_abs<`p1' | edu_spending_abs>`p99') ///
    if !missing(edu_spending_abs)
display as result "Edu_Spending_Abs p1 = " %12.4g `p1' ///
    " ; p99 = " %12.4g `p99'
list province year edu_spending_abs if edu_outside_p1_p99==1, ///
    noobs abbreviate(24)

* Save Stata-native and CSV audit outputs. No imputation or tuning.
compress
save "outputs/iran_panel_audit.dta", replace
export delimited using "outputs/iran_panel_audit.csv", replace

log close
display as result "Audit completed. No model was estimated."
display as result "Review outputs/01_data_quality_audit.log before proceeding."
