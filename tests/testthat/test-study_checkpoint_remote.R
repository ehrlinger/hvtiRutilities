test_that("records the remote and keeps every other key", {
  skip_if_no_git()
  root <- make_checkpoint_study(withr::local_tempdir())
  before <- yaml::read_yaml(file.path(root, "_study.yml"))
  expect_true(study_checkpoint_remote("https://example.org/st-1267-study",
                                      root = root))
  after <- yaml::read_yaml(file.path(root, "_study.yml"))
  expect_identical(after$checkpoint$remote, "https://example.org/st-1267-study")
  expect_identical(after[setdiff(names(before), "checkpoint")],
                   before[setdiff(names(before), "checkpoint")])
  expect_identical(.cp_study(root, "test")$remote,
                   "https://example.org/st-1267-study")
})

test_that("keeps existing include patterns", {
  skip_if_no_git()
  root <- make_checkpoint_study(withr::local_tempdir())
  set_study_keys(root, checkpoint = list(include = list("PUBLISHED.md")))
  study_checkpoint_remote("https://example.org/r", root = root)
  cfg <- yaml::read_yaml(file.path(root, "_study.yml"))
  expect_identical(cfg$checkpoint$include, "PUBLISHED.md")
})

test_that("the same remote again writes nothing", {
  skip_if_no_git()
  root <- make_checkpoint_study(withr::local_tempdir())
  study_checkpoint_remote("https://example.org/r", root = root)
  expect_false(study_checkpoint_remote("https://example.org/r", root = root))
})

test_that("a different remote stops unless replace = TRUE", {
  skip_if_no_git()
  root <- make_checkpoint_study(withr::local_tempdir())
  study_checkpoint_remote("https://example.org/a", root = root)
  expect_error(study_checkpoint_remote("https://example.org/b", root = root),
               "already has checkpoint remote https://example.org/a")
  expect_true(study_checkpoint_remote("https://example.org/b", root = root,
                                      replace = TRUE))
})

test_that("rejects an empty remote and a URL carrying a password", {
  skip_if_no_git()
  root <- make_checkpoint_study(withr::local_tempdir())
  expect_error(study_checkpoint_remote("", root = root), "one non-empty URL")
  expect_error(study_checkpoint_remote("https://u:p@example.org/r", root = root),
               "must not carry a password")
})

test_that("stops outside a study", {
  expect_error(study_checkpoint_remote("https://example.org/r",
                                       root = withr::local_tempdir()),
               "no _study.yml")
})
