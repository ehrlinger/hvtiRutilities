test_that("a checkpoint voided with moved_to is carried with a pointer", {
  skip_if_no_git()
  local_git_env()
  fx <- two_studies(withr::local_tempdir())
  cp <- study_checkpoint("manuscript_accepted", occurred_at = "2026-11-30",
                         note = "accepted", root = fx$a)
  id <- cp$entry$checkpoint_id
  suppressMessages(study_checkpoint_correct(id, "belongs to ST1002",
                                            moved_to = 1002L, root = fx$a))
  a_log <- readLines(.cp_log_path(fx$a))
  res <- suppressMessages(study_checkpoint_carry(fx$a, id, root = fx$b))
  e <- res$entry
  expect_equal(e$kind, "manuscript_accepted")
  expect_equal(e$occurred_at, "2026-11-30")
  expect_equal(e$note, "accepted")
  expect_equal(e$supersedes, id)
  expect_equal(e$carried_from$st_id, 1001L)
  expect_equal(e$carried_from$checkpoint_id, id)
  expect_equal(e$carried_from$repository, "st-1001-a")
  expect_equal(e$carried_from$git_commit, cp$commit)
  expect_equal(e$carried_from$tag, "manuscript_accepted-1")
  meta <- yaml::yaml.load(paste(git_out(.cp_repo_path(fx$b),
                                        c("show", "HEAD:CHECKPOINT.yml")),
                                collapse = "\n"))
  expect_equal(meta$carried_from$checkpoint_id, id)
  # The origin was only read.
  expect_equal(readLines(.cp_log_path(fx$a)), a_log)
  expect_error(study_checkpoint_carry(fx$a, id, root = fx$b), "already carried")
})

test_that("carrying needs a correction with moved_to equal to this ST", {
  skip_if_no_git()
  local_git_env()
  fx <- two_studies(withr::local_tempdir())
  cp <- study_checkpoint("manuscript_accepted", root = fx$a)
  id <- cp$entry$checkpoint_id
  expect_error(study_checkpoint_carry(fx$a, id, root = fx$b),
               "has not been corrected with moved_to = 1002")
  suppressMessages(study_checkpoint_correct(id, "x", moved_to = 1003L, root = fx$a))
  expect_error(study_checkpoint_carry(fx$a, id, root = fx$b),
               "has not been corrected with moved_to = 1002")
  expect_error(study_checkpoint_carry(fx$b, id, root = fx$b), "is this study")
})
