# tests/testthat/test-study_checkpoint_correct.R
pushed_study <- function(dir, kind = "manuscript_accepted") {
  root <- make_checkpoint_study(dir)
  bare <- make_bare_remote(dir)
  set_study_keys(root, checkpoint = list(remote = bare))
  cp <- study_checkpoint(kind, root = root)
  list(root = root, bare = bare, cp = cp, id = cp$entry$checkpoint_id,
       repo = .cp_repo_path(root))
}

test_that("a pushed checkpoint moved to another ST is voided by an added tag", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir())
  head_before <- git_out(fx$repo, c("rev-parse", "HEAD"))
  res <- suppressMessages(study_checkpoint_correct(
    fx$id, "belongs to ST1002", moved_to = 1002L, root = fx$root))
  expect_equal(res$route, "void")
  expect_null(res$replacement)
  corr <- res$correction
  expect_equal(corr$type, "correction")
  expect_equal(corr$corrects, fx$id)
  expect_equal(corr$action, "void")
  expect_equal(corr$moved_to, 1002L)
  expect_equal(corr$tag, "corrected-1")
  expect_equal(corr$delivery$git, "delivered")
  # Nothing moved: no new commit, the original tag where it was, locally and remotely.
  expect_equal(git_out(fx$repo, c("rev-parse", "HEAD")), head_before)
  expect_equal(git_out(fx$bare, c("rev-parse", "manuscript_accepted-1^{commit}")),
               fx$cp$commit)
  expect_equal(git_out(fx$bare, c("rev-parse", "corrected-1^{commit}")),
               fx$cp$commit)
  expect_equal(.cp_log_find(fx$root, fx$id)$corrected_by, corr$correction_id)
  expect_match(paste(git_out(fx$repo, c("tag", "-l", "--format=%(contents)",
                                        "corrected-1")), collapse = "\n"),
               fx$id, fixed = TRUE)
})

test_that("C3: an original ST never received is skipped there, with its void", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir())
  res <- suppressMessages(study_checkpoint_correct(
    fx$id, "did not happen", action = "void", root = fx$root))
  expect_equal(.cp_log_find(fx$root, fx$id)$delivery$st, "withdrawn")
  expect_equal(res$correction$delivery$st, "withdrawn")
})

test_that("an original already in ST gets a void posted to ST", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir())
  log <- .cp_log_read(fx$root)
  log[[length(log)]]$delivery$st <- "delivered"
  .cp_log_write(fx$root, log)
  res <- suppressMessages(study_checkpoint_correct(
    fx$id, "did not happen", action = "void", root = fx$root))
  expect_equal(.cp_log_find(fx$root, fx$id)$delivery$st, "delivered")
  expect_equal(res$correction$delivery$st, "pending")
})

test_that("refusals write nothing", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir())
  before <- readLines(.cp_log_path(fx$root))
  expect_error(study_checkpoint_correct(fx$id, "", action = "void", root = fx$root),
               "reason must be one non-empty string")
  expect_error(study_checkpoint_correct("nope", "x", action = "void", root = fx$root),
               "no outbox entry")
  expect_error(study_checkpoint_correct(fx$id, "x", moved_to = 1002L,
                                        kind = "revision_submitted", root = fx$root),
               "moved_to voids only")
  expect_equal(readLines(.cp_log_path(fx$root)), before)
  suppressMessages(study_checkpoint_correct(fx$id, "x", action = "void", root = fx$root))
  expect_error(study_checkpoint_correct(fx$id, "x", action = "void", root = fx$root),
               "already corrected")
  corr_id <- .cp_log_find(fx$root, fx$id)$corrected_by
  expect_error(study_checkpoint_correct(corr_id, "x", action = "void", root = fx$root),
               "only a checkpoint can be corrected")
})

test_that("an automatic checkpoint is voided with no tag", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  cp <- study_checkpoint("data_received", root = root)
  log <- .cp_log_read(root)
  log[[length(log)]]$delivery$st <- "delivered"
  .cp_log_write(root, log)
  res <- suppressMessages(study_checkpoint_correct(
    cp$entry$checkpoint_id, "never received", action = "void", root = root))
  expect_equal(res$route, "void")
  expect_null(res$correction$tag)
  expect_equal(res$correction$state, "recorded")
  expect_equal(res$correction$delivery$git, "none")
  # An automatic-only study has no repository at all, so no tag can exist.
  repo <- .cp_repo_path(root)
  if (dir.exists(repo)) {
    expect_length(git_out(repo, c("tag", "-l", "corrected-*")), 0L)
  } else {
    expect_false(dir.exists(repo))
  }
})

test_that("an unverified study corrects locally and pushes nothing", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir())
  set_study_keys(fx$root, identity_verified = FALSE)
  res <- suppressMessages(study_checkpoint_correct(
    fx$id, "x", action = "void", root = fx$root))
  expect_equal(res$correction$delivery$git, "pending")
  expect_equal(res$correction$delivery$reason, "identity unverified")
  expect_length(git_out(fx$bare, c("tag", "-l", "corrected-*")), 0L)
})

test_that("reconcile links a committed correction whose log write was lost", {
  log <- list(
    list(type = "checkpoint", checkpoint_id = "o1", state = "committed",
         delivery = list(git = "delivered", st = "pending")),
    list(type = "correction", correction_id = "c1", corrects = "o1",
         state = "committed", delivery = list(git = "pending", st = "withdrawn")))
  out <- .cp_link_corrections(log)
  expect_equal(out[[1]]$corrected_by, "c1")
  expect_equal(out[[1]]$delivery$st, "withdrawn")
})
