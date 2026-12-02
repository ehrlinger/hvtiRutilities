# tests/testthat/test-study_checkpoint_correct.R

test_that("a pushed checkpoint moved to another ST is voided by an added tag", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir())
  head_before <- git_out(fx$repo, c("rev-parse", "HEAD"))
  res <- suppressMessages(
    study_checkpoint_correct(fx$id, "belongs to ST1002", moved_to = 1002L, root = fx$root)
  )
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
  res <- suppressMessages(
    study_checkpoint_correct(fx$id, "did not happen", action = "void", root = fx$root)
  )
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
  res <- suppressMessages(
    study_checkpoint_correct(fx$id, "did not happen", action = "void", root = fx$root)
  )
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
  res <- suppressMessages(
    study_checkpoint_correct(cp$entry$checkpoint_id, "never received", action = "void", root = root)
  )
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
  res <- suppressMessages(
    study_checkpoint_correct(fx$id, "x", action = "void", root = fx$root)
  )
  expect_equal(res$correction$delivery$git, "pending")
  expect_equal(res$correction$delivery$reason, "identity unverified")
  expect_length(git_out(fx$bare, c("tag", "-l", "corrected-*")), 0L)
})

test_that("reconcile links a committed correction whose log write was lost", {
  orig <- list(type = "checkpoint", checkpoint_id = "o1", state = "committed",
               delivery = list(git = "delivered", st = "pending"))
  corr <- list(type = "correction", correction_id = "c1", corrects = "o1",
               state = "committed", delivery = list(git = "pending", st = "withdrawn"))
  log <- list(orig, corr)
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

test_that("the default call on an undelivered entry withdraws and copies the tree", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  root <- make_checkpoint_study(dir)
  repo <- .cp_repo_path(root)
  cp <- study_checkpoint("manuscript_submitted", root = root)
  id <- cp$entry$checkpoint_id
  res <- suppressMessages(study_checkpoint_correct(
    id, "it was a revision", kind = "revision_submitted", root = root
  ))
  expect_equal(res$route, "withdraw")
  expect_null(res$correction)
  expect_length(git_out(repo, c("tag", "-l", "corrected-*")), 0L)
  rep <- res$replacement$entry
  expect_false(identical(rep$git_commit, cp$commit))
  # Not a descendant of the withdrawn commit.
  anc <- suppressWarnings(system2("git", shQuote(c("-C", repo, "merge-base",
                                                   "--is-ancestor", cp$commit,
                                                   rep$git_commit))))
  expect_false(identical(anc, 0L))
  # Same files apart from CHECKPOINT.yml.
  diff <- git_out(repo, c("diff", "--name-only", cp$commit, rep$git_commit))
  expect_equal(diff, "CHECKPOINT.yml")
  w <- .cp_log_find(root, id)
  expect_equal(w$state, "withdrawn")
  expect_equal(w$replaced_by, rep$checkpoint_id)
  # The remote, once set, never holds the withdrawn commit.
  bare <- make_bare_remote(dir)
  set_study_keys(root, checkpoint = list(remote = bare))
  study_checkpoint_push(root)
  expect_equal(git_out(bare, c("tag", "-l")), "revision_submitted-1")
  res2 <- suppressWarnings(system2("git", shQuote(c("-C", bare, "cat-file", "-e",
                                                    cp$commit)),
                                   stdout = TRUE, stderr = TRUE))
  expect_false(is.null(attr(res2, "status")))
})

test_that("a crash after the withdrawal abandons the replacement, and a rerun finishes", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  cp <- study_checkpoint("manuscript_submitted", root = root)
  id <- cp$entry$checkpoint_id
  testthat::with_mocked_bindings(
    expect_error(suppressMessages(study_checkpoint_correct(
      id, "it was a revision", kind = "revision_submitted", root = root
    )), "simulated crash"),
    .cp_rewrite_meta = function(repo, entry) stop("simulated crash")
  )
  w <- .cp_log_find(root, id)
  expect_equal(w$state, "withdrawn")
  expect_equal(.cp_log_find(root, w$replaced_by)$state, "abandoned")
  # main is back where the withdrawal left it, with a clean working tree.
  expect_length(git_out(.cp_repo_path(root), c("status", "--porcelain")), 0L)
  res <- suppressMessages(study_checkpoint_correct(
    id, "it was a revision", kind = "revision_submitted", root = root
  ))
  expect_equal(res$replacement$entry$supersedes, id)
})

test_that("a commit on the remote but untagged there takes the void route", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir())
  log <- .cp_log_read(fx$root)
  log[[length(log)]]$delivery$git <- "pending"
  .cp_log_write(fx$root, log)
  res <- suppressMessages(study_checkpoint_correct(
    fx$id, "x", action = "void", root = fx$root
  ))
  expect_equal(res$route, "void")
})

test_that("an unreachable remote stops an undelivered correction with no write", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  root <- make_checkpoint_study(dir)
  cp <- study_checkpoint("abstract_submitted", root = root)
  set_study_keys(root, checkpoint = list(remote = file.path(dir, "missing.git")))
  before <- readLines(.cp_log_path(root))
  expect_error(suppressWarnings(study_checkpoint_correct(
    cp$entry$checkpoint_id, "x", action = "void", root = root
  )), "cannot be reached")
  expect_equal(readLines(.cp_log_path(root)), before)
})

test_that("study_status counts corrected and moved entries apart", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir())
  recorded <- function() {
    st <- study_status(fx$root)$checks
    as.integer(sub(" recorded.*", "", st$detail[st$item == "checkpoints"]))
  }
  n_before <- recorded()
  suppressMessages(study_checkpoint_correct(fx$id, "belongs to ST1002",
                                            moved_to = 1002L, root = fx$root))
  st <- study_status(fx$root)$checks
  row <- st[st$item == "checkpoints", ]
  expect_match(row$detail, "1 corrected")
  expect_match(row$detail, "1 moved to ST1002")
  expect_equal(recorded(), n_before - 1L)
  frame <- study_checkpoint_push(fx$root)
  expect_true(all(c("corrects", "supersedes") %in% names(frame)))
  expect_equal(frame$corrects[frame$type == "correction"], fx$id)
})

test_that("a corrected-1 clash between two copies renumbers", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  fx <- pushed_study(dir)
  copy <- file.path(dir, "copy")
  dir.create(copy)
  file.copy(list.files(fx$root, all.files = TRUE, full.names = TRUE, no.. = TRUE),
            copy, recursive = TRUE)
  suppressMessages(study_checkpoint_correct(fx$id, "x", action = "void",
                                            root = copy))
  b2 <- study_checkpoint("abstract_submitted", root = fx$root)
  suppressMessages(study_checkpoint_correct(b2$entry$checkpoint_id, "y",
                                            action = "void", root = fx$root))
  expect_setequal(git_out(fx$bare, c("tag", "-l", "corrected-*")),
                  c("corrected-1", "corrected-2"))
})

test_that("two copies correcting one commit renumber, not skip, the second", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  fx <- pushed_study(dir)
  copy <- file.path(dir, "copy")
  dir.create(copy)
  file.copy(list.files(fx$root, all.files = TRUE, full.names = TRUE, no.. = TRUE),
            copy, recursive = TRUE)
  first <- suppressMessages(study_checkpoint_correct(fx$id, "x", action = "void",
                                                     root = copy))
  second <- suppressMessages(study_checkpoint_correct(fx$id, "y", action = "void",
                                                      root = fx$root))
  expect_setequal(git_out(fx$bare, c("tag", "-l", "corrected-*")),
                  c("corrected-1", "corrected-2"))
  expect_identical(first$correction$tag, "corrected-1")
  expect_identical(second$correction$tag, "corrected-2")
  expect_identical(second$correction$renumbered_from, "corrected-1")
  expect_identical(second$correction$delivery$git, "delivered")
  msg <- git_out(fx$bare, c("for-each-ref", "--format=%(contents)", "refs/tags/corrected-2"))
  expect_true(any(grepl(second$correction$correction_id, msg, fixed = TRUE)))
})

test_that("study_status counts a withdrawn entry moved to another ST as moved only", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  cp <- study_checkpoint("manuscript_submitted", root = root)
  other <- study_checkpoint("manuscript_accepted", root = root)
  suppressMessages(study_checkpoint_withdraw(other$entry$checkpoint_id, "x",
                                             root = root))
  suppressMessages(study_checkpoint_correct(cp$entry$checkpoint_id,
                                            "belongs to ST1002",
                                            moved_to = 1002L, root = root))
  st <- study_status(root)$checks
  detail <- st$detail[st$item == "checkpoints"]
  expect_match(detail, "0 recorded")
  expect_match(detail, "1 moved to ST1002")
  expect_match(detail, "1 withdrawn")
  expect_false(grepl("2 withdrawn", detail))
})

test_that("withdrawing an undelivered void-route replacement keeps the correction's tag", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  fx <- pushed_study(dir)
  set_study_keys(fx$root, checkpoint = list(remote = file.path(dir, "nope.git")))
  res <- suppressWarnings(suppressMessages(
    study_checkpoint_correct(fx$id, "wrong snap", snapshot = "new", root = fx$root)
  ))
  expect_equal(res$route, "void")
  rid <- res$replacement$entry$checkpoint_id
  set_study_keys(fx$root, checkpoint = list(remote = fx$bare))
  suppressMessages(study_checkpoint_withdraw(rid, "oops", root = fx$root))
  tags <- git_out(fx$repo, c("tag", "-l"))
  expect_true("corrected-1" %in% tags)
  expect_false(res$replacement$entry$tag %in% tags)
})

test_that("a withdrawal that cannot read the remote tags refuses and changes nothing", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  fx <- pushed_study(dir)
  set_study_keys(fx$root, checkpoint = list(remote = file.path(dir, "nope.git")))
  res <- suppressWarnings(suppressMessages(
    study_checkpoint_correct(fx$id, "wrong kind", kind = "revision_submitted", root = fx$root)
  ))
  rid <- res$replacement$entry$checkpoint_id
  set_study_keys(fx$root, checkpoint = list(remote = fx$bare))
  # A reuse replacement shares its original's commit, so the not-owned
  # branch runs. Make for-each-ref on the remote tags fail.
  real_git <- .cp_git
  testthat::local_mocked_bindings(
    .cp_git = function(repo, args, ...) {
      if (identical(args[1], "for-each-ref") && identical(args[length(args)], "refs/remote-tags")) {
        return(list(ok = FALSE, out = "boom"))
      }
      real_git(repo, args, ...)
    }
  )
  err <- tryCatch(study_checkpoint_withdraw(rid, "x", root = fx$root), error = identity)
  expect_s3_class(err, "error")
  expect_false(inherits(err, "hvtiRutilities_cp_published"))
  expect_match(conditionMessage(err), "could not be read")
  expect_equal(.cp_log_find(fx$root, rid)$state, "committed")
})

test_that("an abandoned correction's moved_to is not counted by study_status", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  study_checkpoint("manuscript_submitted", root = root)
  .cp_log_append(root, list(
    type = "correction", correction_id = "c-lost", corrects = "none", st_id = 1267L,
    action = "void", moved_to = 1002L, state = "abandoned",
    delivery = list(git = "none", st = "pending")
  ))
  st <- study_status(root)$checks
  expect_false(grepl("moved to", st$detail[st$item == "checkpoints"]))
})

test_that("the withdraw-route reuse rewrites CHECKPOINT.yml for the replacement", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  repo <- .cp_repo_path(root)
  cp <- study_checkpoint("manuscript_submitted", root = root)
  id <- cp$entry$checkpoint_id
  res <- suppressMessages(study_checkpoint_correct(
    id, "it was a revision", kind = "revision_submitted", root = root
  ))
  rep <- res$replacement$entry
  meta <- yaml::yaml.load(paste(git_out(repo, c("show", paste0(rep$git_commit, ":CHECKPOINT.yml"))),
                                collapse = "\n"))
  expect_equal(meta$checkpoint_id, rep$checkpoint_id)
  expect_equal(meta$supersedes, id)
})

test_that("a reuse resume with the withdrawn commit pruned stops with a clear message", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  cp <- study_checkpoint("manuscript_submitted", root = root)
  orig <- .cp_log_find(root, cp$entry$checkpoint_id)
  orig$git_commit <- strrep("1", 40)
  study <- .cp_study(root, "t")
  spec <- list(kind = "revision_submitted", occurred_at = orig$occurred_at, note = NULL,
               attributes = NULL, row = .cp_kind_check(.cp_kinds(root), "revision_submitted", "t"))
  expect_error(.cp_correct_rebuild(root, study, orig, spec, "rid-1", NULL, "t"),
               "snapshot = \"new\"", fixed = TRUE)
})

test_that("reconcile abandons a committing correction whose tag is absent", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir())
  .cp_log_append(fx$root, list(
    type = "correction", correction_id = "c-lost", corrects = fx$id, st_id = 1267L,
    action = "void", tag = "corrected-9", state = "committing",
    delivery = list(git = "pending", st = "pending")
  ))
  .cp_reconcile(fx$root)
  expect_equal(.cp_log_find(fx$root, "c-lost")$state, "abandoned")
  expect_null(.cp_log_find(fx$root, fx$id)$corrected_by)
})
