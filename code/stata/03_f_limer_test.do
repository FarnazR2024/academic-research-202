/********************************************************************
Project: Spatial effects of educational services on regional inequality
File: 03_f_limer_test.do
Software: Stata 17
Purpose: Reproduce the F test comparing pooled panel regression with
         province fixed effects, using the current workbook and the
         model's stated covariates plus year fixed effects.

IMPORTANT:
- The test statistic is calculated by Stata from the imported data.
- The do-file does not hard-code or force a target F statistic/p-value.
- The bottom line from xtreg, fe reports H0: all province effects = 0.
- Missing education observations are not imputed.
- Run from the repository root folder.
********************************************************************/

version 17.0
clear all
set more off
capture log close _all

local input "data/iran_panel_data_completed.xlsx"
capture confirm file "`input'"
if _rc {
    display as error "Workbook not found: `input'"
    display as error "Run this do-file from the repository root folder."
    exit 601
}

capture mkdir "outputs"
log using "outputs/03_f_limer_test.log", text replace

* Import only data rows and assign stable variable names.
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

* Province labels are shown once per 12-year block in the source workbook.
replace province = strtrim(province)
replace province = province[_n-1] if province=="" & _n>1

* Remove a stray leading backtick in the unemployment field if present.
replace unemployment_rate = subinstr(unemployment_rate, char(96), "", .)

* Convert numeric fields. Force is used only to preserve source blanks as
* missing; unexpected text is listed and should be checked against source.
foreach v in year williamson_index edu_spending_abs gov_size ///
    gdp_per_capita unemployment_rate ecee capital_expenditure ecae ecee_total {
    replace `v' = strtrim(`v')
    destring `v', replace force
}

* Report any numeric fields that became missing during conversion.
count if missing(year) | missing(williamson_index) | missing(gov_size) ///
    | missing(gdp_per_capita) | missing(unemployment_rate)
if r(N)>0 {
    display as error "WARNING: observations have missing core panel fields."
    list province year williamson_index gov_size gdp_per_capita ///
        unemployment_rate if missing(year) | missing(williamson_index) ///
        | missing(gov_size) | missing(gdp_per_capita) ///
        | missing(unemployment_rate), noobs
}

encode province, gen(province_id)
xtset province_id year

* Build the logged specification. Only positive observations are loggable.
foreach v in williamson_index edu_spending_abs gdp_per_capita ///
    unemployment_rate gov_size {
    count if `v'<=0 & !missing(`v')
    if r(N)>0 {
        display as error "Cannot take log of nonpositive values in `v'."
        list province year `v' if `v'<=0 & !missing(`v'), noobs
        log close
        exit 459
    }
}

gen double ln_will = ln(williamson_index) if williamson_index>0
gen double ln_edu  = ln(edu_spending_abs) if edu_spending_abs>0
gen double ln_gdp  = ln(gdp_per_capita) if gdp_per_capita>0
gen double ln_gdp_sq = ln_gdp^2 if !missing(ln_gdp)
gen double ln_u    = ln(unemployment_rate) if unemployment_rate>0
gen double ln_gov  = ln(gov_size) if gov_size>0

* Define and report the exact complete-case sample used by this test.
gen byte limer_sample = !missing(ln_will, ln_edu, ln_gdp, ln_gdp_sq, ///
    ln_u, ln_gov, year, province_id)
count if limer_sample
local N = r(N)
display as result "Complete-case observations used in F-Limer test: `N'"

* F-Limer: province fixed effects versus pooled model.
* The bottom F test in xtreg, fe tests whether all province effects are zero.
display as text "============================================================"
display as text "F-LIMER TEST: POOLED MODEL VS PROVINCE FIXED EFFECTS"
display as text "H0: all province-specific effects are jointly zero."
display as text "H1: at least one province-specific effect is nonzero."
xtreg ln_will ln_edu ln_gdp ln_gdp_sq ln_u ln_gov i.year ///
    if limer_sample==1, fe

* Preserve a machine-readable analysis sample and close the log.
save "outputs/03_f_limer_analysis_sample.dta", replace
export delimited using "outputs/03_f_limer_analysis_sample.csv", replace
log close

display as result "F-Limer test completed. Read outputs/03_f_limer_test.log."
display as result "Report the F statistic and Prob > F printed on the line:"
display as result "F test that all u_i=0. Do not substitute a prior reported value."
