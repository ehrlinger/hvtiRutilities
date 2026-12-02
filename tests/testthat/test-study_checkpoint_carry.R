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

test_that("an undelivered checkpoint moved with moved_to is withdrawn and carried", {
  skip_if_no_git()
  local_git_env()
  fx <- two_studies(withr::local_tempdir())
  set_study_keys(fx$a, checkpoint = NULL)
  cp <- study_checkpoint("manuscript_accepted", occurred_at = "2026-11-30",
                         root = fx$a)
  id <- cp$entry$checkpoint_id
  res <- suppressMessages(study_checkpoint_correct(id, "belongs to ST1002",
                                                   moved_to = 1002L, root = fx$a))
  expect_equal(res$route, "withdraw")
  expect_null(res$correction)
  w <- .cp_log_find(fx$a, id)
  expect_equal(w$state, "withdrawn")
  expect_equal(w$moved_to, 1002L)
  a_log <- readLines(.cp_log_path(fx$a))
  e <- suppressMessages(study_checkpoint_carry(fx$a, id, root = fx$b))$entry
  expect_equal(e$kind, "manuscript_accepted")
  expect_equal(e$occurred_at, "2026-11-30")
  expect_equal(e$supersedes, id)
  expect_equal(e$carried_from$checkpoint_id, id)
  # The withdrawn commit and tag are gone; the pointer names neither.
  expect_null(e$carried_from$git_commit)
  expect_null(e$carried_from$tag)
  expect_null(e$carried_from$repository)
  expect_equal(readLines(.cp_log_path(fx$a)), a_log)
  expect_error(study_checkpoint_carry(fx$a, id, root = fx$b), "already carried")
})

test_that("a withdrawn checkpoint with no or another moved_to is not carried", {
  skip_if_no_git()
  local_git_env()
  fx <- two_studies(withr::local_tempdir())
  set_study_keys(fx$a, checkpoint = NULL)
  cp1 <- study_checkpoint("manuscript_accepted", root = fx$a)
  id1 <- cp1$entry$checkpoint_id
  suppressMessages(study_checkpoint_withdraw(id1, "wrong", root = fx$a))
  expect_error(study_checkpoint_carry(fx$a, id1, root = fx$b),
               "has not been corrected with moved_to = 1002")
  cp2 <- study_checkpoint("manuscript_submitted", root = fx$a)
  id2 <- cp2$entry$checkpoint_id
  suppressMessages(study_checkpoint_correct(id2, "x", moved_to = 1003L,
                                            root = fx$a))
  expect_equal(.cp_log_find(fx$a, id2)$moved_to, 1003L)
  expect_error(study_checkpoint_carry(fx$a, id2, root = fx$b),
               "has not been corrected with moved_to = 1002")
})
