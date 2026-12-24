version 17.0
clear all
set more off
capture log close _all

* Run from repository root
local input "data/iran_panel_data_completed.xlsx"

capture mkdir "outputs"
log using "outputs/04_hausman_test.log", text replace

import excel using "`input'", ///
    sheet("Iran_Province_Panel") ///
    cellrange(A2:K373) allstring clear

rename A province
rename B year
rename C williamson_index
rename D edu_spending_abs
rename E gov_size
rename F gdp_per_capita
rename G unemployment_rate

replace province = strtrim(province)
replace province = province[_n-1] if province=="" & _n>1

foreach v in year williamson_index edu_spending_abs ///
    gov_size gdp_per_capita unemployment_rate {
    replace `v' = strtrim(`v')
    destring `v', replace
}

encode province, gen(province_id)

gen ln_will = ln(williamson_index) if williamson_index>0
gen ln_edu = ln(edu_spending_abs) if edu_spending_abs>0
gen ln_gdp = ln(gdp_per_capita) if gdp_per_capita>0
gen ln_gdp_sq = ln_gdp^2
gen ln_u = ln(unemployment_rate) if unemployment_rate>0
gen ln_gov = ln(gov_size) if gov_size>0

xtset province_id year

local rhs "ln_edu ln_gdp ln_gdp_sq ln_u ln_gov i.year"

* Fixed Effects
xtreg ln_will `rhs', fe
estimates store FE

* Random Effects
xtreg ln_will `rhs', re
estimates store RE

* Hausman test
hausman FE RE, sigmamore

* Save results
estimates save "outputs/04_hausman_estimates.ster", replace

log close
