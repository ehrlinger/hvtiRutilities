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

test_that("a wrong kind is replaced on the same commit (void route, reuse)", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir(), kind = "manuscript_submitted")
  res <- suppressMessages(
    study_checkpoint_correct(fx$id, "it was a revision", kind = "revision_submitted", root = fx$root)
  )
  rep <- res$replacement$entry
  expect_equal(rep$kind, "revision_submitted")
  expect_equal(rep$supersedes, fx$id)
  expect_equal(rep$git_commit, fx$cp$commit)
  expect_equal(git_out(fx$repo, c("rev-parse", "HEAD")), fx$cp$commit)
  expect_setequal(git_out(fx$bare, c("tag", "--points-at", fx$cp$commit)),
                  c("manuscript_submitted-1", "corrected-1", "revision_submitted-1"))
  expect_equal(res$correction$replaced_by, rep$checkpoint_id)
})

test_that("a wrong snapshot is replaced by a fresh one", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir())
  plant_files(fx$root, "30_analyses/final.R")
  res <- suppressMessages(
    study_checkpoint_correct(fx$id, "taken before the final edits", snapshot = "new", root = fx$root)
  )
  rep <- res$replacement$entry
  expect_false(identical(rep$git_commit, fx$cp$commit))
  expect_equal(rep$occurred_at, .cp_log_find(fx$root, fx$id)$occurred_at)
  files <- git_out(fx$repo, c("ls-tree", "-r", "--name-only", rep$git_commit))
  expect_true("30_analyses/final.R" %in% files)
  shown <- git_out(fx$repo, c("show", paste0(rep$git_commit, ":CHECKPOINT.yml")))
  meta <- yaml::yaml.load(paste(shown, collapse = "\n"))
  expect_equal(meta$supersedes, fx$id)
})

test_that("a correction that changes nothing is refused", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir())
  expect_error(study_checkpoint_correct(fx$id, "x", root = fx$root),
               "nothing to correct")
})

test_that("a failed replacement is resumed by the same call", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir(), kind = "manuscript_submitted")
  real <- .cp_tag_commit
  crash <- function(repo, tag, message, commit) {
    if (startsWith(tag, "revision_submitted")) stop("simulated crash")
    real(repo, tag, message, commit)
  }
  attempt <- function() {
    suppressMessages(
      study_checkpoint_correct(fx$id, "it was a revision", kind = "revision_submitted", root = fx$root)
    )
  }
  testthat::with_mocked_bindings(expect_error(attempt(), "simulated crash"), .cp_tag_commit = crash)
  first <- .cp_log_find(fx$root, .cp_log_find(fx$root, fx$id)$corrected_by)
  expect_equal(.cp_log_find(fx$root, first$replaced_by)$state, "abandoned")
  res <- suppressMessages(
    study_checkpoint_correct(fx$id, "it was a revision", kind = "revision_submitted", root = fx$root)
  )
  expect_equal(res$replacement$entry$supersedes, fx$id)
  corr <- Filter(function(e) identical(e$type, "correction"), .cp_log_read(fx$root))
  expect_length(corr, 1L)
  expect_equal(corr[[1]]$replaced_by, res$replacement$entry$checkpoint_id)
})
