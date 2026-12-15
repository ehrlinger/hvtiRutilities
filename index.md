# hvtiRutilities

[![R package
version](https://img.shields.io/github/r-package/v/ehrlinger/hvtiRutilities)](https://github.com/ehrlinger/hvtiRutilities)

[![lint](https://github.com/ehrlinger/hvtiRutilities/actions/workflows/lint.yaml/badge.svg)](https://github.com/ehrlinger/hvtiRutilities/actions/workflows/lint.yaml)

## Overview

hvtiRutilities provides utility functions for working with clinical
research data at the Cleveland Clinic Heart, Vascular and Thoracic
Institute (HVTI) Clinical Outcomes Registries and Research (CORR)
department. The package simplifies common data preparation tasks when
working with SAS datasets in R.

### Main Functions

- **[`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)**:
  Automatically infer and convert data types in a dataset
  - Converts character columns to factors
  - Detects binary numeric variables (0/1) and converts to logical
  - Converts numeric variables with few unique values to factors
  - Handles various NA representations (“NA”, “na”, etc.)
  - Preserves variable labels from SAS/labelled data
- **[`proc_contents()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_contents.md)**:
  SAS `PROC CONTENTS` in R
  - One row per variable: creation position, name, SAS type (Num/Char),
    format, label
  - Plus R class, distinct-value count, and percent missing
  - Alphabetical by default, matching SAS; `order = "varnum"` gives
    creation order
  - Omits `Len`, `Pos`, and `Informat`, which `haven` cannot recover
    from a `.sas7bdat`
- **[`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md)**:
  SAS `PROC MEANS` in R
  - SAS statistic keywords (`n`, `nmiss`, `mean`, `std`, `min`, `max`,
    `median`, `q1`, `q3`, `pNN`, …), defaulting to SAS’s five plus the
    group’s `p15`, `median` and `p85`
  - `class_cols =` stratification, dropping missing class levels as SAS
    does
  - Quantiles use SAS’s `QNTLDEF=5` definition, not R’s default
- **[`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md)**:
  Extract variable labels from labeled datasets
  - Creates a lookup table mapping variable names to their labels
  - Useful for working with SAS datasets that have variable labels
  - Returns a data frame with `key`, `label`, `label_full`, `truncated`
    and `over_cap` columns
- **[`sample_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/sample_data.md)**:
  Generate sample datasets for testing
  - Creates datasets with various column types for testing package
    functions
  - Useful for examples and unit tests
- **[`generate_survival_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/generate_survival_data.md)**:
  Simulate a cardiac surgery survival cohort
  - Generates realistic patient-level data including demographics,
    pre-operative labs, cardiac function, and surgical variables
  - Survival times from a Weibull model with clinically-motivated linear
    predictor (LVEF, age, hemoglobin, NYHA class, eGFR)
  - Includes reoperation outcome and administrative censoring up to 15
    years
  - Variable labels attached for compatibility with `haven` and
    [`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md)

## Installation

hvtiRutilities is part of the HVTI R family. Install it with the rest of
the family through [hvtiR](https://github.com/ehrlinger/hvtiR):

``` r

# install.packages("pak")
pak::pak("ehrlinger/hvtiR")
hvtiR::install()
```

[`hvtiR::install()`](https://ehrlinger.github.io/hvtiR/reference/install.html)
installs every member in one call, so the versions the members require
of one another resolve together. Update later with
[`hvtiR::update()`](https://ehrlinger.github.io/hvtiR/reference/update.html),
from a fresh R session: it will not overwrite a package that is already
loaded.

To install hvtiRutilities on its own:

``` r

pak::pak("ehrlinger/hvtiRutilities")
```

## Usage Examples

### Automatic Type Conversion

``` r

library(hvtiRutilities)

# Create sample data
dta <- sample_data(n = 100)

# Examine original types
str(dta)
# boolean: int (values: 1, 2)
# logical: chr (values: "F", "T")
# char: chr (values: "male", "female")

# Apply automatic type conversion
dta_converted <- r_data_types(dta)

# Examine converted types
str(dta_converted)
# boolean: Factor (a 1/2 code becomes a factor; only 0/1 becomes logical)
# logical: Factor (character → factor)
# char: Factor (character → factor)
```

### Skip Specific Columns

``` r

# Skip conversion for specific variables
dta_partial <- r_data_types(dta, skip_cols = c("boolean", "char"))
# boolean and char remain unchanged, others are converted
```

### Control Factor Creation

``` r

# Convert only variables with fewer than 5 unique values to factors
dta_strict <- r_data_types(dta, factor_size = 5)

# Keep binary variables as factors instead of logical
dta_factors <- r_data_types(dta, binary_factor = TRUE)
```

### Working with Variable Labels

``` r

# Create labeled data (common with SAS imports)
library(labelled)
dta <- data.frame(
  age = c(25, 30, 35),
  sex = c("M", "F", "M"),
  bp = c(120, 130, 125)
)
var_label(dta$age) <- "Patient Age (years)"
var_label(dta$sex) <- "Patient Sex"
var_label(dta$bp) <- "Systolic Blood Pressure (mmHg)"

# Extract labels as a lookup table
labels <- label_map(dta)
print(labels)
# (key and label shown; label_full, truncated and over_cap omitted)
#   key                              label
# 1 age        Patient Age (years)
# 2 sex                    Patient Sex
# 3  bp  Systolic Blood Pressure (mmHg)

# Use for matching/joining
summary_table <- data.frame(variable = c("age", "bp"))
summary_table$label <- labels$label[match(summary_table$variable, labels$key)]
```

### Generating Survival Data

``` r

# Simulate a cardiac surgery cohort (reproducible)
dta <- generate_survival_data(n = 500, seed = 1024)

# Event and reoperation rates
mean(dta$dead)   # ~death rate
mean(dta$reop)   # ~reoperation rate

# Integrate with the rest of the package
model_data <- r_data_types(
  dta,
  factor_size = 5,
  skip_cols = c("ccfid", "iv_dead", "iv_reop")
)

# Extract variable labels for reporting
lmap <- label_map(model_data)
```

## Key Features

- **Preserves variable labels**:
  [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  keeps SAS/labelled variable labels
- **Handles NA variants**: Automatically converts “NA”, “na”, “Na”, “nA”
  strings to actual NA values
- **Type-safe**: Returns the same data structure class as input
  (data.frame, tibble, data.table, etc.)
- **Flexible control**: Multiple parameters to customize type conversion
  behavior

## Getting Help

- Package documentation:
  [`?r_data_types`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md),
  [`?label_map`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md),
  [`?proc_contents`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_contents.md),
  [`?proc_means`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md)
- Vignettes:
  [`vignette("hvtiRutilities")`](https://ehrlinger.github.io/hvtiRutilities/articles/hvtiRutilities.md),
  [`vignette("sas-procedures")`](https://ehrlinger.github.io/hvtiRutilities/articles/sas-procedures.md),
  [`vignette("dataset-versioning")`](https://ehrlinger.github.io/hvtiRutilities/articles/dataset-versioning.md)
- Running jobs on a study?
  [`vignette("registered-datasets")`](https://ehrlinger.github.io/hvtiRutilities/articles/registered-datasets.md)
  explains, for analysts, what registering a dataset does, why the
  parquet files are named `<name>_YYYYMMDD_rN.parquet`, which version a
  job reads, and how a report says so
- For bug reports and feature requests: [GitHub
  Issues](https://github.com/ehrlinger/hvtiRutilities/issues)
- For package news and changes: Run
  [`hvtiRutilities.news()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvtiRutilities.news.md)
  in R

## License

GPL (\>= 3)
