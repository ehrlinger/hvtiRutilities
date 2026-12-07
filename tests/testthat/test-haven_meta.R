library(testthat)
library(hvtiRutilities)

# haven 2.6.0 stores a SAS format in an S7 `haven_meta` object. S7 keeps
# properties as attributes, so this stand-in has the same shape without
# needing haven 2.6 or S7 installed.
fake_meta <- function(format) {
  structure(list(), format = format, informat = format, width = 8L,
            class = c("haven::meta_var_sas", "haven::meta_var", "S7_object"))
}

with_meta <- function() {
  d <- data.frame(ccfid = c("A1", "B2"), age = c(61, 70), stringsAsFactors = FALSE)
  attr(d$ccfid, "label") <- "CCF Patient Identifier"
  attr(d$ccfid, "haven_meta") <- fake_meta("$8")
  attr(d$age, "haven_meta") <- fake_meta("BEST12")
  attr(d, "haven_meta") <- structure(list(), class = c("haven::meta_df_sas", "S7_object"))
  d
}

test_that(".haven_meta_to_attrs restores format.sas and drops haven_meta", {
  d <- hvtiRutilities:::.haven_meta_to_attrs(with_meta())

  expect_null(attr(d, "haven_meta"))
  expect_null(attr(d$ccfid, "haven_meta"))
  expect_null(attr(d$age, "haven_meta"))
  expect_identical(attr(d$ccfid, "format.sas"), "$8")
  expect_identical(attr(d$age, "format.sas"), "BEST12")
  expect_identical(attr(d$ccfid, "label"), "CCF Patient Identifier")
  expect_identical(d$ccfid[1:2], c("A1", "B2"))
})

test_that(".haven_meta_to_attrs keeps an existing format.sas", {
  d <- with_meta()
  attr(d$age, "format.sas") <- "F8.2"
  d <- hvtiRutilities:::.haven_meta_to_attrs(d)
  expect_identical(attr(d$age, "format.sas"), "F8.2")
})

test_that(".haven_meta_to_attrs leaves a haven < 2.6 frame unchanged", {
  d <- data.frame(x = 1:3)
  attr(d$x, "format.sas") <- "BEST"
  expect_identical(hvtiRutilities:::.haven_meta_to_attrs(d), d)
})

test_that("a normalised frame passes the parquet round-trip check", {
  skip_if_not_installed("arrow")
  d <- hvtiRutilities:::.haven_meta_to_attrs(with_meta())
  pq <- tempfile(fileext = ".parquet")
  on.exit(unlink(pq))
  arrow::write_parquet(d, pq)
  expect_true(hvtiRutilities:::.verify_parquet_roundtrip(d, pq))
})

test_that("read_clinical_data() under haven >= 2.6 returns format.sas, no haven_meta", {
  skip_if(utils::packageVersion("haven") < "2.6.0", "needs haven >= 2.6.0")
  skip_if_not_installed("arrow")
  path <- system.file("examples", "iris.sas7bdat", package = "haven")
  d <- read_clinical_data(path, convert_types = FALSE)

  expect_null(attr(d, "haven_meta"))
  expect_false(any(vapply(d, function(x) !is.null(attr(x, "haven_meta")), logical(1))))
  expect_false(anyNA(dataset_schema(d)$format))

  pq <- tempfile(fileext = ".parquet")
  on.exit(unlink(pq))
  arrow::write_parquet(d, pq)
  expect_true(hvtiRutilities:::.verify_parquet_roundtrip(d, pq))
})

test_that("dataset_schema() and proc_contents() read a haven 2.6 format directly", {
  # A frame straight from haven::read_sas(), not through read_clinical_data().
  d <- with_meta()
  s <- dataset_schema(d)
  expect_identical(s$format, c("$8", "BEST12"))
  expect_identical(hvtiRutilities:::.sas_format(d$age), "BEST12")
  vars <- proc_contents(d)$variables
  expect_identical(vars$format[match(c("ccfid", "age"), vars$variable)], c("$8", "BEST12"))
})

test_that(".sas_format() prefers format.sas and keeps its value as given", {
  x <- 1:2
  attr(x, "format.sas") <- ""
  attr(x, "haven_meta") <- fake_meta("BEST12")
  expect_identical(hvtiRutilities:::.sas_format(x), "")
  y <- 1:2
  attr(y, "haven_meta") <- fake_meta("")
  expect_identical(hvtiRutilities:::.sas_format(y), NA_character_)
})
