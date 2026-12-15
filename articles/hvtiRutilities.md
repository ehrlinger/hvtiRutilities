# Getting Started with hvtiRutilities

## Introduction

The `hvtiRutilities` package provides utility functions for working with
clinical research data at the Cleveland Clinic Heart, Vascular and
Thoracic Institute (HVTI). It simplifies common data preparation tasks
when importing and cleaning datasets, particularly those originating
from SAS.

### Main Functions

- **[`read_clinical_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_clinical_data.md)**:
  Read SAS, CSV, Excel, RDS or Parquet files as they are; pass
  `convert_types = TRUE` to also apply
  [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
- **[`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)**:
  Automatically infer and convert data types based on content
- **[`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md)**:
  Extract variable labels from labeled datasets into a lookup table
- **[`get_label()`](https://ehrlinger.github.io/hvtiRutilities/reference/get_label.md)**
  /
  **[`get_labels()`](https://ehrlinger.github.io/hvtiRutilities/reference/get_labels.md)**:
  Safely look up one or many variable labels
- **[`add_labels()`](https://ehrlinger.github.io/hvtiRutilities/reference/add_labels.md)**:
  Register labels for derived variables on data frames or label maps
- **[`apply_label_overrides()`](https://ehrlinger.github.io/hvtiRutilities/reference/apply_label_overrides.md)**:
  Apply study-specific label overrides from a YAML file
- **[`data_dictionary()`](https://ehrlinger.github.io/hvtiRutilities/reference/data_dictionary.md)**:
  Build a type-annotated data dictionary from any labeled dataset
- **[`proc_contents()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_contents.md)**:
  SAS `PROC CONTENTS` in R — variable metadata and completeness
- **[`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md)**:
  SAS `PROC MEANS` in R — numeric summaries, with SAS quantile
  definitions
- **[`compare_datasets()`](https://ehrlinger.github.io/hvtiRutilities/reference/compare_datasets.md)**:
  Summarise differences between two data pulls
- **[`sample_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/sample_data.md)**:
  Generate labeled sample datasets for testing and examples

If you are coming from SAS, the [PROC CONTENTS and PROC MEANS in
R](https://ehrlinger.github.io/hvtiRutilities/articles/sas-procedures.md)
vignette walks the two ports side by side with the procedures they
replace.

### Installation

``` r

# Install from GitHub
# install.packages("pak")
pak::pak("ehrlinger/hvtiRutilities")
```

``` r

if (requireNamespace("hvtiRutilities", quietly = TRUE)) {
  library("hvtiRutilities") # Use installed package when available
} else {
  pkgload::load_all(export_all = FALSE, helpers = FALSE, quiet = TRUE)
}
#> 
#>  hvtiRutilities 1.5.33 
#>  
#>  Type hvtiRutilities.news() to see new features, changes, and bug fixes. 
#> 
```

## Basic Usage

### Automatic Type Conversion with `r_data_types()`

The
[`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
function intelligently converts column types based on their content:

``` r

# Generate sample data with various types
dta <- sample_data(n = 100)

# Examine original structure
str(dta)
#> 'data.frame':    100 obs. of  7 variables:
#>  $ id     : int  1 2 3 4 5 6 7 8 9 10 ...
#>   ..- attr(*, "label")= chr "Patient Identifier"
#>  $ boolean: int  2 2 2 2 1 2 2 2 1 1 ...
#>   ..- attr(*, "label")= chr "Binary Indicator"
#>  $ logical: chr  "T" "T" "T" "T" ...
#>   ..- attr(*, "label")= chr "Logical Status"
#>  $ f_real : num  0.7945 0.7112 0.8566 0.7112 0.0722 ...
#>   ..- attr(*, "label")= chr "Random Uniform Value"
#>  $ float  : num  -0.10423 -1.06519 -0.95438 0.89617 -0.00884 ...
#>   ..- attr(*, "label")= chr "Random Normal Value"
#>  $ char   : chr  "male" "male" "female" "male" ...
#>   ..- attr(*, "label")= chr "Gender"
#>  $ factor : Factor w/ 5 levels "C1","C2","C3",..: 1 3 1 1 3 3 2 3 5 5 ...
#>   ..- attr(*, "label")= chr "Category Group"
```

Notice that the sample data has: - `boolean`: integer values (1, 2) -
`logical`: character values (“F”, “T”) - `char`: character values
(“male”, “female”)

Now let’s apply automatic type conversion:

``` r

# Convert types automatically
dta_converted <- r_data_types(dta)
#> Warning: r_data_types(): 'use_value_labels' defaults to FALSE, so a column
#> carrying SAS value labels is converted from its numeric codes and the level
#> text -- Home, Rehab, SNF -- is discarded. Pass use_value_labels = TRUE to
#> convert through the labels instead, or FALSE to silence this warning. The
#> default will become TRUE in a later release.

# Examine converted structure
str(dta_converted)
#> 'data.frame':    100 obs. of  7 variables:
#>  $ id     : int  1 2 3 4 5 6 7 8 9 10 ...
#>   ..- attr(*, "label")= chr "Patient Identifier"
#>  $ boolean: Factor w/ 2 levels "1","2": 2 2 2 2 1 2 2 2 1 1 ...
#>   ..- attr(*, "label")= chr "Binary Indicator"
#>  $ logical: Factor w/ 2 levels "F","T": 2 2 2 2 1 2 2 2 1 1 ...
#>   ..- attr(*, "label")= chr "Logical Status"
#>  $ f_real : Factor w/ 9 levels "0.0561180342920125",..: 7 6 8 6 3 8 7 5 5 4 ...
#>   ..- attr(*, "label")= chr "Random Uniform Value"
#>  $ float  : num  -0.10423 -1.06519 -0.95438 0.89617 -0.00884 ...
#>   ..- attr(*, "label")= chr "Random Normal Value"
#>  $ char   : Factor w/ 2 levels "female","male": 2 2 1 2 2 2 2 2 2 2 ...
#>   ..- attr(*, "label")= chr "Gender"
#>  $ factor : Factor w/ 5 levels "C1","C2","C3",..: 1 3 1 1 3 3 2 3 5 5 ...
#>   ..- attr(*, "label")= chr "Category Group"
#>  - attr(*, "hvti_type_conversion")='data.frame': 7 obs. of  6 variables:
#>   ..$ variable    : chr [1:7] "id" "boolean" "logical" "f_real" ...
#>   ..$ storage_in  : chr [1:7] "integer" "integer" "character" "numeric" ...
#>   ..$ rule        : chr [1:7] "unchanged" "n_distinct_factor" "character_factor" "n_distinct_factor" ...
#>   ..$ level_source: chr [1:7] NA "inference" "inference" "inference" ...
#>   ..$ n_levels    : int [1:7] NA 2 2 9 NA 2 5
#>   ..$ storage_out : chr [1:7] "integer" "factor" "factor" "factor" ...
```

After conversion: - `boolean`: converted to a factor, because its two
values are 1 and 2. Only a 0/1 column becomes logical - `logical`:
converted to factor (categorical variable) - `char`: converted to factor
(categorical variable) - Continuous variables (`float`, `f_real`) remain
numeric

### Transformation Rules

The function applies transformations in this order:

1.  With `use_value_labels = TRUE`, a column carrying value labels →
    `factor`, with those labels as its levels
2.  Character strings “NA”, “na”, “Na”, “nA” → actual `NA` values
3.  Numeric whose two values are 0 and 1 → `logical`; any other
    two-value code → `factor`
4.  Character columns → `factor`
5.  Numeric with 3 to `factor_size` unique values → `factor`
6.  Optionally: logical → `factor` (if `binary_factor = TRUE`)

Date and time columns are never changed.

## Working with Real Data

### Example: mtcars Dataset

Let’s apply this to the built-in `mtcars` dataset:

``` r

# Original mtcars
str(mtcars[, 1:5])
#> 'data.frame':    32 obs. of  5 variables:
#>  $ mpg : num  21 21 22.8 21.4 18.7 18.1 14.3 24.4 22.8 19.2 ...
#>  $ cyl : num  6 6 4 6 8 6 8 4 4 6 ...
#>  $ disp: num  160 160 108 258 360 ...
#>  $ hp  : num  110 110 93 110 175 105 245 62 95 123 ...
#>  $ drat: num  3.9 3.9 3.85 3.08 3.15 2.76 3.21 3.69 3.92 3.92 ...
```

``` r

# Apply type conversion
mtcars_clean <- r_data_types(mtcars)
str(mtcars_clean[, 1:5])
#> 'data.frame':    32 obs. of  5 variables:
#>  $ mpg : num  21 21 22.8 21.4 18.7 18.1 14.3 24.4 22.8 19.2 ...
#>   ..- attr(*, "label")= chr "mpg"
#>  $ cyl : Factor w/ 3 levels "4","6","8": 2 2 1 2 3 2 3 1 1 2 ...
#>   ..- attr(*, "label")= chr "cyl"
#>  $ disp: num  160 160 108 258 360 ...
#>   ..- attr(*, "label")= chr "disp"
#>  $ hp  : num  110 110 93 110 175 105 245 62 95 123 ...
#>   ..- attr(*, "label")= chr "hp"
#>  $ drat: num  3.9 3.9 3.85 3.08 3.15 2.76 3.21 3.69 3.92 3.92 ...
#>   ..- attr(*, "label")= chr "drat"
```

Notice: - `cyl` (3 unique values: 4, 6, 8) → factor - `vs` (2 unique
values: 0, 1) → logical - `am` (2 unique values: 0, 1) → logical -
`gear` (3 unique values) → factor - `carb` (6 unique values) → factor

### Controlling Factor Conversion

Use `factor_size` to control when numeric variables become factors:

``` r

# More strict: only convert if < 5 unique values
mtcars_strict <- r_data_types(mtcars, factor_size = 5)

# Check cylinder variable
class(mtcars_clean$cyl)  # factor (3 unique < 10)
#> [1] "factor"
class(mtcars_strict$cyl) # factor (3 unique < 5)
#> [1] "factor"

# Check carb variable
class(mtcars_clean$carb)  # factor (6 unique < 10)
#> [1] "factor"
class(mtcars_strict$carb) # numeric (6 unique NOT < 5)
#> [1] "numeric"
```

### Skipping Specific Variables

Sometimes you want to preserve certain variables in their original form:

``` r

# Keep vs and am as numeric instead of converting to logical
mtcars_partial <- r_data_types(mtcars, skip_cols = c("vs", "am"))

# Compare
class(mtcars_clean$vs)    # logical (converted)
#> [1] "logical"
class(mtcars_partial$vs)  # numeric (preserved)
#> [1] "numeric"
```

### Binary Variables as Factors

By default, binary variables become logical. Use `binary_factor = TRUE`
to make them factors instead:

``` r

mtcars_factor <- r_data_types(mtcars, binary_factor = TRUE)

# Compare
class(mtcars_clean$vs)   # logical
#> [1] "logical"
class(mtcars_factor$vs)  # factor
#> [1] "factor"
```

This can be useful for modeling or visualization where factor levels are
preferred.

## Working with Variable Labels

Variable labels are common in clinical datasets, especially those
imported from SAS. `hvtiRutilities` provides a complete label management
toolkit. For a comprehensive guide including best practices and
anti-patterns, see
[`vignette("data-labels")`](https://ehrlinger.github.io/hvtiRutilities/articles/data-labels.md).

### Extracting and Looking Up Labels

``` r

library(labelled)

# Generate labeled data (as would come from SAS import)
dta <- generate_survival_data(n = 100, seed = 42)

# Extract all labels into a lookup table
lmap <- label_map(dta)
head(lmap, 8)
#>           key                                 label
#> 1       ccfid                            Patient ID
#> 2 origin_year        Calendar year for iv_opyrs = 0
#> 3    iv_opyrs Observation interval (years) since...
#> 4     iv_dead       Follow-up time to death (years)
#> 5        dead  Death indicator (1=dead, 0=censored)
#> 6        reop             Reoperation (1=yes, 0=no)
#> 7     iv_reop Follow-up time to reoperation (years)
#> 8         age                Age at surgery (years)
#>                                       label_full truncated over_cap
#> 1                                     Patient ID     FALSE    FALSE
#> 2                 Calendar year for iv_opyrs = 0     FALSE    FALSE
#> 3 Observation interval (years) since origin_year      TRUE    FALSE
#> 4                Follow-up time to death (years)     FALSE    FALSE
#> 5           Death indicator (1=dead, 0=censored)     FALSE    FALSE
#> 6                      Reoperation (1=yes, 0=no)     FALSE    FALSE
#> 7          Follow-up time to reoperation (years)     FALSE    FALSE
#> 8                         Age at surgery (years)     FALSE    FALSE
```

Use
[`get_label()`](https://ehrlinger.github.io/hvtiRutilities/reference/get_label.md)
for safe single-variable lookup — it errors on typos instead of silently
returning `NA`:

``` r

get_label(lmap, "age")
#> [1] "Age at surgery (years)"
get_label(lmap, "lvefvs_b")
#> [1] "Baseline LV ejection fraction (%)"
```

### Labeling Derived Variables

When you create new variables, label them immediately using
[`add_labels()`](https://ehrlinger.github.io/hvtiRutilities/reference/add_labels.md):

``` r

dta$age_group <- cut(dta$age,
  breaks = c(0, 40, 60, Inf),
  labels = c("<40", "40-60", ">60")
)

# Label the data frame directly --- labels travel with the data
dta <- add_labels(dta, c(age_group = "Age Group at Surgery"))
var_label(dta$age_group)
#> [1] "Age Group at Surgery"
```

### Labels Persist Through Transformations

Labels are preserved when using
[`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md):

``` r

dta <- sample_data(n = 50)
lmap_before <- label_map(dta)

dta_clean <- r_data_types(dta, skip_cols = "id")
lmap_after <- label_map(dta_clean)

identical(lmap_before, lmap_after)  # TRUE
#> [1] TRUE
```

## Complete Workflow Example

Here’s a complete real-world workflow for preparing clinical data:

``` r

# Step 1: Generate sample clinical data
set.seed(123)
clinical <- data.frame(
  id = 1:50,
  center = sample(c("Site A", "Site B", "Site C"), 50, replace = TRUE),
  treatment = sample(1:4, 50, replace = TRUE),
  age = round(rnorm(50, mean = 55, sd = 12)),
  sex = sample(c("M", "F"), 50, replace = TRUE),
  outcome = sample(0:1, 50, replace = TRUE, prob = c(0.3, 0.7)),
  followup_days = round(runif(50, 30, 730)),
  adverse_event = sample(c("None", "Mild", "Moderate", "Severe", "NA"),
                         50, replace = TRUE),
  stringsAsFactors = FALSE
)

# Step 2: Add variable labels (as from SAS import)
var_label(clinical$id) <- "Patient ID"
var_label(clinical$center) <- "Enrollment Center"
var_label(clinical$treatment) <- "Treatment Arm (1-4)"
var_label(clinical$age) <- "Age at Enrollment (years)"
var_label(clinical$sex) <- "Biological Sex"
var_label(clinical$outcome) <- "Primary Outcome (0=Failure, 1=Success)"
var_label(clinical$followup_days) <- "Days of Follow-up"
var_label(clinical$adverse_event) <- "Most Severe Adverse Event"

# Step 3: Clean and convert types
clinical_clean <- r_data_types(
  clinical,
  factor_size = 5,      # Only convert if < 5 unique values
  skip_cols = "id"      # Keep ID as integer
)

# Step 4: Examine results
str(clinical_clean)
#> 'data.frame':    50 obs. of  8 variables:
#>  $ id           : int  1 2 3 4 5 6 7 8 9 10 ...
#>   ..- attr(*, "label")= chr "Patient ID"
#>  $ center       : Factor w/ 3 levels "Site A","Site B",..: 3 3 3 2 3 2 2 2 3 1 ...
#>   ..- attr(*, "label")= chr "Enrollment Center"
#>  $ treatment    : Factor w/ 4 levels "1","2","3","4": 1 1 4 4 3 1 2 1 1 3 ...
#>   ..- attr(*, "label")= chr "Treatment Arm (1-4)"
#>  $ age          : num  42 49 74 42 75 52 49 46 81 39 ...
#>   ..- attr(*, "label")= chr "Age at Enrollment (years)"
#>  $ sex          : Factor w/ 2 levels "F","M": 1 1 2 2 1 1 1 1 2 1 ...
#>   ..- attr(*, "label")= chr "Biological Sex"
#>  $ outcome      : logi  FALSE FALSE FALSE TRUE FALSE TRUE ...
#>   ..- attr(*, "label")= chr "Primary Outcome (0=Failure, 1=Success)"
#>  $ followup_days: num  375 303 355 529 69 278 592 615 196 278 ...
#>   ..- attr(*, "label")= chr "Days of Follow-up"
#>  $ adverse_event: Factor w/ 4 levels "Mild","Moderate",..: 4 1 NA 3 3 1 3 1 NA 3 ...
#>   ..- attr(*, "label")= chr "Most Severe Adverse Event"
#>  - attr(*, "hvti_type_conversion")='data.frame': 8 obs. of  6 variables:
#>   ..$ variable    : chr [1:8] "id" "center" "treatment" "age" ...
#>   ..$ storage_in  : chr [1:8] "integer" "character" "integer" "numeric" ...
#>   ..$ rule        : chr [1:8] "skipped" "character_factor" "n_distinct_factor" "unchanged" ...
#>   ..$ level_source: chr [1:8] NA "inference" "inference" NA ...
#>   ..$ n_levels    : int [1:8] NA 3 4 NA 2 NA NA 4
#>   ..$ storage_out : chr [1:8] "integer" "factor" "factor" "numeric" ...

# Step 5: Extract labels for reporting
label_lookup <- label_map(clinical_clean)

# Step 6: Use in analysis
# Count by treatment
table(clinical_clean$treatment)
#> 
#>  1  2  3  4 
#> 15 13 12 10

# Outcome by treatment (using labels)
outcome_summary <- aggregate(
  outcome ~ treatment,
  data = clinical_clean,
  FUN = function(x) c(n = length(x), success = sum(x), rate = mean(x))
)
print(outcome_summary)
#>   treatment  outcome.n outcome.success outcome.rate
#> 1         1 15.0000000       9.0000000    0.6000000
#> 2         2 13.0000000       8.0000000    0.6153846
#> 3         3 12.0000000       9.0000000    0.7500000
#> 4         4 10.0000000       7.0000000    0.7000000
```

### Handling Missing Data

The function automatically handles character NA variants:

``` r

# Data with various NA representations
messy <- data.frame(
  var1 = c("NA", "value1", "na", "value2", "nA"),
  var2 = c("NA", "A", "na", "B", "C"),
  var3 = c(1, 2, NA, 4, 5),
  stringsAsFactors = FALSE
)

clean <- r_data_types(messy)

# Character NAs converted to true NA
sum(is.na(clean$var1))  # 3 NAs
#> [1] 3
levels(clean$var1)       # Only "value1" and "value2"
#> [1] "value1" "value2"

sum(is.na(clean$var2))  # 2 NAs
#> [1] 2
levels(clean$var2)       # "A", "B", "C"
#> [1] "A" "B" "C"
```

## Advanced Usage

### Custom Workflows for Specific Data Types

For datasets with specific requirements:

``` r

# Lab results with reference ranges
labs <- data.frame(
  patient = 1:20,
  test_name = rep(c("Glucose", "HbA1c"), 10),
  value = c(rnorm(10, 100, 15), rnorm(10, 6.5, 1)),
  unit = rep(c("mg/dL", "%"), 10),
  flag = sample(c("Normal", "High", "Low"), 20, replace = TRUE),
  stringsAsFactors = FALSE
)

# Convert with specific settings
labs_clean <- r_data_types(
  labs,
  skip_cols = c("patient", "value"),  # Preserve ID and numeric values
  factor_size = 4                      # Conservative factor conversion
)

str(labs_clean)
#> 'data.frame':    20 obs. of  5 variables:
#>  $ patient  : int  1 2 3 4 5 6 7 8 9 10 ...
#>   ..- attr(*, "label")= chr "patient"
#>  $ test_name: Factor w/ 2 levels "Glucose","HbA1c": 1 2 1 2 1 2 1 2 1 2 ...
#>   ..- attr(*, "label")= chr "test_name"
#>  $ value    : num  85.1 125.1 93.4 89.2 81.5 ...
#>   ..- attr(*, "label")= chr "value"
#>  $ unit     : Factor w/ 2 levels "%","mg/dL": 2 1 2 1 2 1 2 1 2 1 ...
#>   ..- attr(*, "label")= chr "unit"
#>  $ flag     : Factor w/ 3 levels "High","Low","Normal": 1 2 2 3 1 2 3 3 2 1 ...
#>   ..- attr(*, "label")= chr "flag"
#>  - attr(*, "hvti_type_conversion")='data.frame': 5 obs. of  6 variables:
#>   ..$ variable    : chr [1:5] "patient" "test_name" "value" "unit" ...
#>   ..$ storage_in  : chr [1:5] "integer" "character" "numeric" "character" ...
#>   ..$ rule        : chr [1:5] "skipped" "character_factor" "skipped" "character_factor" ...
#>   ..$ level_source: chr [1:5] NA "inference" NA "inference" ...
#>   ..$ n_levels    : int [1:5] NA 2 NA 2 3
#>   ..$ storage_out : chr [1:5] "integer" "factor" "numeric" "factor" ...
```

### Integration with Data Import

[`read_clinical_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_clinical_data.md)
reads a file as-is: types come back exactly as the source stored them,
and nothing is coerced by default. That default matters for clinical
data specifically —
[`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
converts any two-valued numeric column to `logical`, and a SAS 0/1 event
or censoring flag is exactly that shape. A survival model that expects
`0`/`1` breaks silently if the flag arrives as `TRUE`/`FALSE`. Opt into
conversion explicitly with `convert_types = TRUE`, and pass any
[`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
argument (such as `factor_size`) alongside it:

``` r

# Read SAS, CSV, or Excel — auto-detects format, no coercion
dta_raw <- read_clinical_data("path/to/data.sas7bdat")

# Opt in to type conversion, tuning it the same way you would call
# r_data_types() directly
dta <- read_clinical_data("path/to/data.sas7bdat",
                          convert_types = TRUE, factor_size = 15)

# Build a data dictionary for documentation
dict <- data_dictionary(dta)
write.csv(dict, "data_dictionary.csv", row.names = FALSE)
```

[`read_clinical_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_clinical_data.md)
supports `.sas7bdat`, `.csv`, `.xlsx`, `.xls`, `.rds` and `.parquet`
files. `convert_types = FALSE` is the default; `factor_size` and the
other
[`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
arguments are silently ignored unless `convert_types = TRUE` is also
passed.

## Best Practices

### When to Use `r_data_types()`

**Use it when:** - Importing data from SAS, SPSS, or other statistical
software - Working with datasets where types aren’t correctly inferred -
You have many categorical variables coded as integers - You need
consistent type handling across multiple datasets

**Skip it when:** - Your data types are already correct - You need very
specific type conversions not covered by the function - Working with
specialized data structures (time series, spatial data, etc.)

### Recommended Settings by Use Case

**Exploratory Analysis:**

``` r

data_clean <- r_data_types(data, factor_size = 10)
```

**Modeling/Regression:**

``` r

data_clean <- r_data_types(data, factor_size = 5, binary_factor = FALSE)
```

**Descriptive Statistics/Tables:**

``` r

data_clean <- r_data_types(data, factor_size = 15, binary_factor = TRUE)
```

### Checking Results

Always verify the conversions make sense:

``` r

# Before
str(original_data)
summary(original_data)

# After
str(clean_data)
summary(clean_data)

# Check specific variables
table(clean_data$categorical_var)
```

## Summary

The `hvtiRutilities` package streamlines data preparation for clinical
research:

- **[`read_clinical_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_clinical_data.md)**:
  Import from SAS, CSV, Excel, RDS or Parquet as-is, with type
  conversion available via `convert_types = TRUE`
- **[`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)**:
  Automatic, intelligent type conversion
- **[`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md)**:
  Extract variable labels into a lookup table
- **[`get_label()`](https://ehrlinger.github.io/hvtiRutilities/reference/get_label.md)**
  /
  **[`get_labels()`](https://ehrlinger.github.io/hvtiRutilities/reference/get_labels.md)**:
  Safe label lookup (single or vectorized)
- **[`add_labels()`](https://ehrlinger.github.io/hvtiRutilities/reference/add_labels.md)**:
  Register labels for derived variables
- **[`apply_label_overrides()`](https://ehrlinger.github.io/hvtiRutilities/reference/apply_label_overrides.md)**:
  Apply study-specific overrides from YAML (label maps or data)
- **[`data_dictionary()`](https://ehrlinger.github.io/hvtiRutilities/reference/data_dictionary.md)**:
  Build a type-annotated data dictionary
- **[`proc_contents()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_contents.md)**
  /
  **[`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md)**:
  SAS `PROC CONTENTS` and `PROC MEANS` in R
- **[`compare_datasets()`](https://ehrlinger.github.io/hvtiRutilities/reference/compare_datasets.md)**:
  Audit differences between two data pulls
- **[`sample_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/sample_data.md)**
  /
  **[`generate_survival_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/generate_survival_data.md)**:
  Generate labeled test data

Key features: - Preserves variable labels through transformations -
Handles multiple NA representations - Flexible control over factor
conversion - Works with data.frames, tibbles, and data.tables

For more detailed guides: - Label handling:
[`vignette("data-labels")`](https://ehrlinger.github.io/hvtiRutilities/articles/data-labels.md) -
Dataset versioning:
[`vignette("dataset-versioning")`](https://ehrlinger.github.io/hvtiRutilities/articles/dataset-versioning.md) -
Survival data:
[`vignette("survival-data")`](https://ehrlinger.github.io/hvtiRutilities/articles/survival-data.md) -
Reproducible seeds:
[`vignette("reproducible-seeds")`](https://ehrlinger.github.io/hvtiRutilities/articles/reproducible-seeds.md) -
GitHub: https://github.com/ehrlinger/hvtiRutilities - Release notes: Run
[`hvtiRutilities.news()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvtiRutilities.news.md)
in R

## Session Information

``` r

sessionInfo()
#> R version 4.6.2 (2026-10-29)
#> Platform: x86_64-pc-linux-gnu
#> Running under: Ubuntu 26.04.1 LTS
#> 
#> Matrix products: default
#> BLAS:   /usr/lib/x86_64-linux-gnu/openblas-pthread/libblas.so.3 
#> LAPACK: /usr/lib/x86_64-linux-gnu/openblas-pthread/libopenblasp-r0.3.32.so;  LAPACK version 3.12.0
#> 
#> locale:
#>  [1] LC_CTYPE=C.UTF-8       LC_NUMERIC=C           LC_TIME=C.UTF-8       
#>  [4] LC_COLLATE=C.UTF-8     LC_MONETARY=C.UTF-8    LC_MESSAGES=C.UTF-8   
#>  [7] LC_PAPER=C.UTF-8       LC_NAME=C              LC_ADDRESS=C          
#> [10] LC_TELEPHONE=C         LC_MEASUREMENT=C.UTF-8 LC_IDENTIFICATION=C   
#> 
#> time zone: UTC
#> tzcode source: system (glibc)
#> 
#> attached base packages:
#> [1] stats     graphics  grDevices utils     datasets  methods   base     
#> 
#> other attached packages:
#> [1] labelled_2.16.1       hvtiRutilities_1.5.33
#> 
#> loaded via a namespace (and not attached):
#>  [1] vctrs_0.7.4      cli_3.6.6        knitr_1.52       rlang_1.3.0     
#>  [5] xfun_0.63        otel_0.3.0       forcats_1.0.1    haven_2.6.0     
#>  [9] generics_0.1.4   S7_1.0.1         jsonlite_2.0.0   glue_1.8.1      
#> [13] htmltools_0.5.9  hms_1.1.4        rmarkdown_2.32   evaluate_1.0.5  
#> [17] tibble_3.3.1     fastmap_1.2.0    yaml_2.3.12      lifecycle_1.0.5 
#> [21] compiler_4.6.2   dplyr_1.2.1      pkgconfig_2.0.3  digest_0.6.39   
#> [25] R6_2.6.1         tidyselect_1.2.1 pillar_1.11.1    magrittr_2.0.5  
#> [29] withr_3.0.3      tools_4.6.2
```
