test_that("a direct renv = TRUE call hands the same call over to hvtiR::setup()", {
  root <- withr::local_tempdir()
  seen <- NULL
  local_mocked_bindings(.study_hvtir_setup = function() {
    function(...) {
      seen <<- list(...)
      invisible("status")
    }
  })
  id <- 42L
  expect_message(
    out <- study_setup(root, "Example", id, adopt = TRUE, cleanup = FALSE),
    "handing over to hvtiR::setup()"
  )
  # Named, not positional: hvtiR::setup() takes study first and root third.
  expect_identical(out, "status")
  # Pins and RStudio preferences stay as they were: study_setup() never moved
  # either, whatever hvtiR::setup()'s own defaults are.
  expect_false(seen$upgrade)
  expect_false(seen$workspace_prefs)
  expect_identical(seen, list(root = root, study = "Example", study_tracker_id = 42L,
                              adopt = TRUE, cleanup = FALSE, upgrade = FALSE,
                              workspace_prefs = FALSE))
  expect_false(file.exists(file.path(root, "_study.yml")))

  seen <- NULL
  suppressMessages(study_setup(root, "Example", id, renv = TRUE, cleanup = FALSE))
  expect_null(seen$renv)
  expect_identical(seen, list(root = root, study = "Example", study_tracker_id = 42L,
                              cleanup = FALSE, upgrade = FALSE,
                              workspace_prefs = FALSE))
})

test_that("a direct renv = TRUE call stops before writing when hvtiR is not installed", {
  root <- file.path(withr::local_tempdir(), "new-study")
  local_mocked_bindings(.study_hvtir_setup = function() NULL)
  expect_error(
    study_setup(root, "Example", 42L, adopt = FALSE, cleanup = FALSE, renv = TRUE),
    "hvtiR is not installed"
  )
  expect_false(dir.exists(root))
})

test_that("renv = FALSE never hands over", {
  root <- withr::local_tempdir()
  local_mocked_bindings(.study_hvtir_setup = function() stop("handed over"))
  status <- study_setup(root, "Example", 42L, adopt = TRUE, cleanup = FALSE,
                        renv = FALSE)
  expect_true(file.exists(file.path(root, "_study.yml")))
})

test_that("only a caller in hvtiR's namespace counts as hvtiR::setup()", {
  expect_false(.study_setup_via_hvtir(globalenv()))
  expect_false(.study_setup_via_hvtir(asNamespace("hvtiRutilities")))
  fake <- new.env()
  attr(fake, "name") <- "hvtiR"
  expect_false(.study_setup_via_hvtir(fake))
})
