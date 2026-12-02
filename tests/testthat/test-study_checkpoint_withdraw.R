# TRUE when `repo` (a bare remote) does not hold the object `sha`.
commit_absent <- function(repo, sha) {
  res <- suppressWarnings(system2("git", shQuote(c("-C", repo, "cat-file",
                                                   "-e", sha)),
                                  stdout = TRUE, stderr = TRUE))
  !is.null(attr(res, "status"))
}

test_that("a withdrawn checkpoint loses its tag and is never pushed", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  root <- make_checkpoint_study(dir)
  repo <- .cp_repo_path(root)
  cp <- study_checkpoint("manuscript_accepted", root = root)
  id <- cp$entry$checkpoint_id
  expect_equal(git_out(repo, c("tag", "-l")), "manuscript_accepted-1")

  suppressMessages(study_checkpoint_withdraw(id, "belongs to ST1398",
                                             root = root))
  e <- .cp_log_find(root, id)
  expect_equal(e$state, "withdrawn")
  expect_equal(e$delivery$git, "withdrawn")
  expect_equal(e$delivery$st, "withdrawn")
  expect_equal(e$delivery$reason, "belongs to ST1398")
  expect_match(e$withdrawn_at, "^[0-9]{4}-[0-9]{2}-[0-9]{2}T.*Z$")
  expect_equal(e$git_commit, cp$commit)
  expect_length(git_out(repo, c("tag", "-l")), 0L)
  # The snapshot commit is off main.
  expect_false(identical(git_out(repo, c("rev-parse", "-q", "--verify",
                                         "HEAD")), cp$commit))
  expect_false(file.exists(file.path(root, ".checkpoint", "lock")))

  # The study gains a remote and a later checkpoint is pushed: the withdrawn
  # entry's tag never reaches the remote and the entry stays withdrawn.
  bare <- make_bare_remote(dir)
  set_study_keys(root, checkpoint = list(remote = bare))
  study_checkpoint_push(root)
  expect_length(git_out(bare, c("tag", "-l")), 0L)
  study_checkpoint("abstract_submitted", root = root)
  expect_equal(git_out(bare, c("tag", "-l")), "abstract_submitted-1")
  e <- .cp_log_find(root, id)
  expect_equal(e$state, "withdrawn")
  expect_equal(e$delivery$git, "withdrawn")
  # The commit object itself never reached the remote.
  expect_true(commit_absent(bare, cp$commit))
})

test_that("withdrawing an earlier checkpoint replays later ones and tags", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  root <- make_checkpoint_study(dir)
  repo <- .cp_repo_path(root)
  first <- study_checkpoint("abstract_submitted", root = root)
  plant_files(root, "30_analyses/wrong_only.R", "only in the wrong one")
  wrong <- study_checkpoint("manuscript_accepted", root = root)
  blob <- git_out(repo, c("rev-parse",
                          paste0(wrong$commit, ":30_analyses/wrong_only.R")))
  unlink(file.path(root, "30_analyses/wrong_only.R"))
  later <- study_checkpoint("abstract_submitted", root = root)
  suppressMessages(study_close("abandoned", root = root))
  closure <- Filter(function(e) identical(e$type, "closure"),
                    .cp_log_read(root))[[1]]

  suppressMessages(study_checkpoint_withdraw(wrong$entry$checkpoint_id,
                                             "belongs to ST1398",
                                             root = root))
  main <- git_out(repo, c("rev-list", "--first-parent", "main"))
  expect_false(wrong$commit %in% main)
  expect_true(first$commit %in% main)
  e_later <- .cp_log_find(root, later$entry$checkpoint_id)
  expect_equal(e_later$replayed_from, later$commit)
  expect_true(e_later$git_commit %in% main)
  expect_equal(git_out(repo, c("rev-parse", "abstract_submitted-2^{commit}")),
               e_later$git_commit)
  e_close <- Filter(function(e) identical(e$type, "closure"),
                    .cp_log_read(root))[[1]]
  expect_equal(e_close$replayed_from, closure$git_commit)
  expect_equal(git_out(repo, c("rev-parse",
                               paste0(e_close$tag, "^{commit}"))),
               e_close$git_commit)
  expect_true(.cp_is_closed(root))
  expect_false("30_analyses/wrong_only.R" %in%
                 git_out(repo, c("ls-tree", "-r", "--name-only", "main")))

  bare <- make_bare_remote(dir)
  set_study_keys(root, checkpoint = list(remote = bare))
  res <- study_checkpoint_push(root)
  expect_true(all(res$git[res$state == "committed"] == "delivered"))
  expect_setequal(git_out(bare, c("tag", "-l")),
                  c("abstract_submitted-1", "abstract_submitted-2",
                    e_close$tag))
  expect_true(commit_absent(bare, wrong$commit))
  expect_true(commit_absent(bare, blob))
  expect_true(.cp_is_closed(root))
  checks <- study_status(root)$checks
  expect_equal(checks$status[checks$item == "closure"], "CLOSED")
})

test_that("a commit already on the remote's main cannot be withdrawn", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  root <- make_checkpoint_study(dir)
  bare <- make_bare_remote(dir)
  reject_tag_push_once(bare, file.path(dir, "rejected-once"))
  set_study_keys(root, checkpoint = list(remote = bare))
  expect_warning(cp <- study_checkpoint("manuscript_accepted", root = root),
                 "tag push rejected")
  expect_equal(.cp_log_read(root)[[1]]$delivery$git, "pending")
  before <- readLines(.cp_log_path(root))
  expect_error(study_checkpoint_withdraw(cp$entry$checkpoint_id, "wrong",
                                         root = root),
               "already on the remote and cannot be taken back")
  expect_equal(readLines(.cp_log_path(root)), before)
  expect_equal(git_out(.cp_repo_path(root), c("tag", "-l")),
               "manuscript_accepted-1")
})

test_that("an unreachable remote refuses a withdrawal that drops a commit", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  root <- make_checkpoint_study(dir)
  set_study_keys(root, checkpoint = list(remote = file.path(dir, "none.git")))
  expect_warning(suppressMessages(
    cp <- study_checkpoint("manuscript_accepted", root = root)
  ), "not pushed")
  before <- readLines(.cp_log_path(root))
  expect_error(study_checkpoint_withdraw(cp$entry$checkpoint_id, "wrong",
                                         root = root),
               "remote cannot be reached")
  expect_equal(readLines(.cp_log_path(root)), before)
})

test_that("a delivered checkpoint cannot be withdrawn", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  root <- make_checkpoint_study(dir)
  set_study_keys(root, checkpoint = list(remote = make_bare_remote(dir)))
  cp <- study_checkpoint("abstract_submitted", root = root)
  expect_equal(cp$delivery$git, "delivered")
  before <- readLines(.cp_log_path(root))
  expect_error(study_checkpoint_withdraw(cp$entry$checkpoint_id, "wrong",
                                         root = root),
               "already delivered to git; a delivered checkpoint")
  expect_equal(readLines(.cp_log_path(root)), before)
  expect_equal(git_out(.cp_repo_path(root), c("tag", "-l")),
               "abstract_submitted-1")
})

test_that("an entry delivered to ST cannot be withdrawn", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  cp <- study_checkpoint("data_received", root = root)
  id <- cp$entry$checkpoint_id
  log <- .cp_log_read(root)
  log[[1]]$delivery$st <- "delivered"
  .cp_log_write(root, log)
  expect_error(study_checkpoint_withdraw(id, "wrong", root = root),
               "already delivered to ST")
})

test_that("an unknown id, a closure or a second withdrawal is refused", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  cp <- study_checkpoint("abstract_submitted", root = root)
  id <- cp$entry$checkpoint_id
  expect_error(study_checkpoint_withdraw("no-such-id", "wrong", root = root),
               "no outbox entry with checkpoint_id no-such-id")
  suppressMessages(study_checkpoint_withdraw(id, "wrong", root = root))
  expect_error(study_checkpoint_withdraw(id, "again", root = root),
               "is withdrawn; only a committed or recorded")
  suppressMessages(study_close("abandoned", root = root))
  closure <- Filter(function(e) identical(e$type, "closure"),
                    .cp_log_read(root))[[1]]
  expect_error(study_checkpoint_withdraw(closure$closure_id, "x",
                                         root = root),
               "only a checkpoint can be withdrawn")
})

test_that("id and reason must be non-empty strings", {
  skip_if_no_git()
  root <- withr::local_tempdir()
  expect_error(study_checkpoint_withdraw("x", root = root),
               "reason must be one non-empty string")
  expect_error(study_checkpoint_withdraw("x", "  ", root = root),
               "reason must be one non-empty string")
  expect_error(study_checkpoint_withdraw("x", NA_character_, root = root),
               "reason must be one non-empty string")
  expect_error(study_checkpoint_withdraw(c("x", "y"), "r", root = root),
               "id must be one non-empty")
  expect_error(study_checkpoint_withdraw("", "r", root = root),
               "id must be one non-empty")
  expect_false(dir.exists(file.path(root, ".checkpoint")))
})

test_that("a recorded (automatic, no git) checkpoint can be withdrawn", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  cp <- study_checkpoint("data_received", root = root)
  id <- cp$entry$checkpoint_id
  expect_equal(cp$entry$state, "recorded")
  expect_message(study_checkpoint_withdraw(id, "wrong study", root = root),
                 "Withdrew data_received")
  e <- .cp_log_find(root, id)
  expect_equal(e$state, "withdrawn")
  expect_equal(e$delivery, list(git = "withdrawn", st = "withdrawn",
                                reason = "wrong study"))
})

test_that("study_status counts withdrawn entries apart from pending", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  study_checkpoint("abstract_submitted", root = root)
  wrong <- study_checkpoint("manuscript_accepted", root = root)
  suppressMessages(study_checkpoint_withdraw(wrong$entry$checkpoint_id,
                                             "wrong study", root = root))
  checks <- study_status(root)$checks
  cp <- checks[checks$item == "checkpoints", ]
  expect_match(cp$detail, "^1 recorded \\(last abstract_submitted-1")
  expect_match(cp$detail, "1 not pushed")
  expect_match(cp$detail, "1 not in ST")
  expect_match(cp$detail, "1 withdrawn")
  expect_no_match(cp$detail, "manuscript_accepted")

  # With only withdrawn entries nothing is pending.
  root2 <- make_checkpoint_study(withr::local_tempdir())
  only <- study_checkpoint("manuscript_accepted", root = root2)
  suppressMessages(study_checkpoint_withdraw(only$entry$checkpoint_id,
                                             "wrong study", root = root2))
  checks <- study_status(root2)$checks
  cp <- checks[checks$item == "checkpoints", ]
  expect_equal(cp$status, "OK")
  expect_equal(cp$detail, "0 recorded; 1 withdrawn")
})

test_that("a withdrawal interrupted after the drop is never pushed", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  root <- make_checkpoint_study(dir)
  repo <- .cp_repo_path(root)
  study_checkpoint("abstract_submitted", root = root)
  wrong <- study_checkpoint("manuscript_accepted", root = root)
  id <- wrong$entry$checkpoint_id
  # The commit came off main, then the session died before the log write.
  .cp_withdraw_drop(root, repo, wrong$commit)
  bare <- make_bare_remote(dir)
  set_study_keys(root, checkpoint = list(remote = bare))
  expect_warning(study_checkpoint_push(root), "is not on main")
  expect_true(commit_absent(bare, wrong$commit))
  suppressMessages(study_checkpoint_withdraw(id, "wrong study", root = root))
  expect_equal(.cp_log_find(root, id)$state, "withdrawn")
  expect_false("manuscript_accepted-1" %in% git_out(repo, c("tag", "-l")))
  study_checkpoint_push(root)
  expect_equal(git_out(bare, c("tag", "-l")), "abstract_submitted-1")
  expect_true(commit_absent(bare, wrong$commit))
})

test_that("a retry after an interrupted drop still checks the remote", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  root <- make_checkpoint_study(dir)
  repo <- .cp_repo_path(root)
  study_checkpoint("abstract_submitted", root = root)
  wrong <- study_checkpoint("manuscript_accepted", root = root)
  id <- wrong$entry$checkpoint_id
  .cp_withdraw_drop(root, repo, wrong$commit)  # then the session died

  # Another copy pushed the commit before the retry.
  bare <- make_bare_remote(dir)
  git_out(repo, c("push", "-q", bare,
                  paste0(wrong$commit, ":refs/heads/main")))
  set_study_keys(root, checkpoint = list(remote = bare))
  before <- readLines(.cp_log_path(root))
  expect_error(study_checkpoint_withdraw(id, "wrong", root = root),
               "already on the remote and cannot be taken back")
  expect_equal(readLines(.cp_log_path(root)), before)

  # Only the tag reached the remote: refused too.
  bare2 <- make_bare_remote(dir, "tags-only.git")
  git_out(repo, c("push", "-q", bare2, "refs/tags/manuscript_accepted-1"))
  set_study_keys(root, checkpoint = list(remote = bare2))
  expect_error(study_checkpoint_withdraw(id, "wrong", root = root),
               "already on the remote")

  # An unreachable remote on the retry: refused, nothing written.
  set_study_keys(root, checkpoint = list(remote = file.path(dir, "no.git")))
  expect_error(study_checkpoint_withdraw(id, "wrong", root = root),
               "remote cannot be reached")
  expect_equal(readLines(.cp_log_path(root)), before)
})

test_that("a detached HEAD is refused before anything changes", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  repo <- .cp_repo_path(root)
  first <- study_checkpoint("abstract_submitted", root = root)
  wrong <- study_checkpoint("manuscript_accepted", root = root)
  git_out(repo, c("checkout", "-q", "--detach", first$commit))
  before <- readLines(.cp_log_path(root))
  expect_error(study_checkpoint_withdraw(wrong$entry$checkpoint_id, "x",
                                         root = root),
               "is not on main")
  expect_equal(readLines(.cp_log_path(root)), before)
  expect_true("manuscript_accepted-1" %in% git_out(repo, c("tag", "-l")))
})

test_that("a stale logged commit still finds the snapshot on main by id", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  root <- make_checkpoint_study(dir)
  repo <- .cp_repo_path(root)
  study_checkpoint("abstract_submitted", root = root)
  wrong <- study_checkpoint("manuscript_accepted", root = root)
  id <- wrong$entry$checkpoint_id
  # An interrupted delivery replay: main holds a copy of the snapshot, the
  # log still names the pre-replay commit.
  tree <- git_out(repo, c("rev-parse", paste0(wrong$commit, "^{tree}")))
  msg <- git_out(repo, c("log", "-1", "--format=%B", wrong$commit))
  mf <- withr::local_tempfile()
  writeLines(msg, mf)
  copy <- git_out(repo, c("commit-tree", tree, "-p",
                          paste0(wrong$commit, "~1"), "-F", mf))
  git_out(repo, c("reset", "-q", "--hard", copy))
  git_out(repo, c("tag", "-f", "-a", "manuscript_accepted-1", "-F", mf, copy))
  suppressMessages(study_checkpoint_withdraw(id, "wrong", root = root))
  main <- git_out(repo, c("rev-list", "main"))
  expect_false(copy %in% main)
  expect_false(wrong$commit %in% main)
  bare <- make_bare_remote(dir)
  set_study_keys(root, checkpoint = list(remote = bare))
  study_checkpoint_push(root)
  expect_equal(git_out(bare, c("tag", "-l")), "abstract_submitted-1")
  expect_true(commit_absent(bare, copy))
})

test_that("the ref moves are atomic: a failed transaction moves nothing", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  repo <- .cp_repo_path(root)
  wrong <- study_checkpoint("manuscript_accepted", root = root)
  study_checkpoint("abstract_submitted", root = root)
  suppressMessages(study_close("abandoned", root = root))
  closed_tag <- grep("^closed-", git_out(repo, c("tag", "-l")), value = TRUE)
  refs <- function() {
    git_out(repo, c("for-each-ref", "--format=%(refname) %(objectname)"))
  }
  refs_before <- refs()
  lock <- file.path(repo, ".git", "refs", "tags", paste0(closed_tag, ".lock"))
  file.create(lock)
  expect_error(study_checkpoint_withdraw(wrong$entry$checkpoint_id, "x",
                                         root = root),
               "update-ref failed")
  expect_equal(refs(), refs_before)
  expect_equal(.cp_log_find(root, wrong$entry$checkpoint_id)$state,
               "committed")
  unlink(lock)
  suppressMessages(study_checkpoint_withdraw(wrong$entry$checkpoint_id, "x",
                                             root = root))
  main <- git_out(repo, c("rev-list", "--first-parent", "main"))
  expect_false(wrong$commit %in% main)
  expect_true(git_out(repo, c("rev-parse", paste0(closed_tag, "^{commit}")))
              %in% main)
  expect_true(.cp_is_closed(root))
})

test_that("an already-published commit is refused with a catchable class", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  root <- make_checkpoint_study(dir)
  bare <- make_bare_remote(dir)
  set_study_keys(root, checkpoint = list(remote = bare))
  cp <- study_checkpoint("abstract_submitted", root = root)
  entry <- .cp_log_find(root, cp$entry$checkpoint_id)
  entry$delivery$git <- "pending"   # as if the tag push had failed
  expect_error(.cp_withdraw_plan(root, .cp_repo_path(root), entry, "t"),
               class = "hvtiRutilities_cp_published",
               regexp = "already on the remote")
})

test_that("withdrawing an entry that shares another's commit deletes only its tag", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  cp <- study_checkpoint("manuscript_submitted", root = root)
  repo <- .cp_repo_path(root)
  # A second entry tagged on the same commit, as a reuse replacement is.
  e2 <- list(type = "checkpoint", checkpoint_id = "shared-2", st_id = 1267L,
             kind = "revision_submitted", git_commit = cp$commit,
             tag = "revision_submitted-1", state = "committed",
             delivery = list(git = "pending", st = "pending"))
  .cp_log_append(root, e2)
  .cp_tag_commit(repo, "revision_submitted-1", .cp_tag_message(e2), cp$commit)
  suppressMessages(study_checkpoint_withdraw("shared-2", "wrong", root = root))
  expect_equal(git_out(repo, c("rev-parse", "HEAD")), cp$commit)
  expect_equal(git_out(repo, c("tag", "-l")), "manuscript_submitted-1")
  expect_true(.cp_owns_commit(repo, cp$commit, cp$entry$checkpoint_id))
  expect_false(.cp_owns_commit(repo, cp$commit, "shared-2"))
})

test_that("a shared commit's replacement tag already on the remote is refused", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  root <- make_checkpoint_study(dir)
  bare <- make_bare_remote(dir)
  set_study_keys(root, checkpoint = list(remote = bare))
  cp <- study_checkpoint("manuscript_submitted", root = root)
  study_checkpoint_push(root)
  repo <- .cp_repo_path(root)
  e2 <- list(type = "checkpoint", checkpoint_id = "shared-3", st_id = 1267L,
             kind = "revision_submitted", git_commit = cp$commit,
             tag = "revision_submitted-1", state = "committed",
             delivery = list(git = "pending", st = "pending"))
  .cp_log_append(root, e2)
  .cp_tag_commit(repo, "revision_submitted-1", .cp_tag_message(e2), cp$commit)
  git_out(repo, c("push", "-q", "origin", "refs/tags/revision_submitted-1"))
  expect_error(study_checkpoint_withdraw("shared-3", "wrong", root = root),
               class = "hvtiRutilities_cp_published",
               regexp = "already on the remote")
  expect_true("revision_submitted-1" %in% git_out(repo, c("tag", "-l")))
})

test_that(".cp_owns_commit() is NA when the commit cannot be read", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  cp <- study_checkpoint("manuscript_submitted", root = root)
  repo <- .cp_repo_path(root)
  expect_true(is.na(.cp_owns_commit(repo, strrep("0", 40), "x")))
  expect_false(.cp_owns_commit(repo, cp$commit, "other-id"))
})

test_that("an owned commit that another tag names is refused with the class", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  cp <- study_checkpoint("manuscript_submitted", root = root)
  repo <- .cp_repo_path(root)
  .cp_tag_commit(repo, "other-tag-1", "another entry", cp$commit)
  expect_error(study_checkpoint_withdraw(cp$entry$checkpoint_id, "wrong",
                                         root = root),
               class = "hvtiRutilities_cp_published", regexp = "also tagged")
})
