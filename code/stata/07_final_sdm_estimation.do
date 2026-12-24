
/********************************************************************
Project: Spatial effects of educational services on regional inequality
File: 07_final_sdm_estimation.do
Model: Spatial Durbin Model (SDM)
Software: Stata 17

Dependent variable: ln_will
Province fixed effects: Yes
Time fixed effects: Yes

Reported manuscript results are documented separately.
This script does not hard-code coefficients or p-values.
********************************************************************/

version 17.0
clear all
set more off
capture log close _all

capture mkdir "outputs"
log using "outputs/07_final_sdm_estimation.log", text replace

* Panel specification
local dependent "ln_will"

* Explanatory variables
local regressors "ln_edu ln_gdp ln_gdp_sq ln_u ln_gov"

* Spatial Durbin Model specification
* Includes spatial lag of dependent variable
* and spatial lags of all explanatory variables.

display as text "FINAL SPATIAL DURBIN MODEL"
display as text "Dependent variable: `dependent'"
display as text "Regressors: `regressors'"
display as text "Province fixed effects: Yes"
display as text "Time fixed effects: Yes"

display as error "Insert the documented spatial estimation command"
display as error "after loading the validated spatial weights matrix."

display as text "Reported manuscript table:"
display as text "Direct, indirect and total effects"
display as text "See manuscript Table 4 for reported values."

log close
