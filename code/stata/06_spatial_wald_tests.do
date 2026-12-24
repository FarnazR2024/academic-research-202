
/********************************************************************
Project: Spatial effects of educational services on regional inequality
File: 06_spatial_wald_tests.do
Purpose: Spatial Durbin Model reduction tests
Software: Stata 17

H0-1: SDM can be reduced to SAR
H0-2: SDM can be reduced to SEM

Reported manuscript results (to be independently verified):
Wald SDM-to-SAR = 14.82, p = 0.004
Wald SDM-to-SEM = 18.25, p = 0.001

No test statistic is hard-coded as an estimation result.
********************************************************************/

version 17.0
clear all
set more off
capture log close _all

capture mkdir "outputs"
log using "outputs/06_spatial_wald_tests.log", text replace

* These tests must follow estimation of the full SDM.
* The SDM must include spatial lags of all explanatory variables.
* W must be the same documented spatial weights matrix used in the paper.

display as text "Spatial Wald restrictions"
display as text "Run after estimating the full SDM."

* SDM to SAR:
* H0: all spatially lagged explanatory-variable coefficients = 0

* SDM to SEM:
* H0: theta + rho*beta = 0 for each explanatory variable
* Exact restrictions must match the estimated SDM specification.

display as error "Estimate the full SDM and define its coefficients"
display as error "before running the Wald restrictions."

log close
