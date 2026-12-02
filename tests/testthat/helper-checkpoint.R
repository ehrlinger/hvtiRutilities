# Fixtures for the checkpoint tests. Every git-using test calls
# skip_if_no_git() and local_git_env(): the second points git at an empty
# global config so a developer's signing, hooks or default branch cannot
# change the result, and supplies an author identity.

skip_if_no_git <- function() {
  testthat::skip_if_not(nzchar(Sys.which("git")), "git is not available")
}

local_git_env <- function(.env = parent.frame()) {
  cfg <- withr::local_tempfile(.local_envir = .env)
  file.create(cfg)
  withr::local_envvar(
    c(GIT_CONFIG_GLOBAL = cfg,
      GIT_CONFIG_NOSYSTEM = "1",
      GIT_AUTHOR_NAME = "Test Analyst",
      GIT_AUTHOR_EMAIL = "analyst@example.org",
      GIT_COMMITTER_NAME = "Test Analyst",
      GIT_COMMITTER_EMAIL = "analyst@example.org"),
    .local_envir = .env
  )
}

# A study with a bare remote and one delivered checkpoint, for correction tests.
pushed_study <- function(dir, kind = "manuscript_accepted") {
  root <- make_checkpoint_study(dir)
  bare <- make_bare_remote(dir)
  set_study_keys(root, checkpoint = list(remote = bare))
  cp <- study_checkpoint(kind, root = root)
  list(root = root, bare = bare, cp = cp, id = cp$entry$checkpoint_id,
       repo = .cp_repo_path(root))
}

plant_files <- function(root, paths, text = "x") {
  for (p in paths) {
    dest <- file.path(root, p)
    dir.create(dirname(dest), recursive = TRUE, showWarnings = FALSE)
    writeLines(text, dest)
  }
  invisible(paths)
}

set_study_keys <- function(root, ...) {
  path <- file.path(root, "_study.yml")
  cfg <- yaml::read_yaml(path)
  keys <- list(...)
  for (k in names(keys)) cfg[[k]] <- keys[[k]]
  yaml::write_yaml(cfg, path)
  invisible(cfg)
}

make_checkpoint_study <- function(dir) {
  root <- file.path(dir, "study")
  study_setup(root, "Checkpoint fixture", 1267L, renv = FALSE)
  plant_files(root, c("30_analyses/fit.R", "renv.lock"))
  root
}

make_bare_remote <- function(dir, name = "remote.git") {
  bare <- file.path(dir, name)
  system2("git", shQuote(c("init", "--bare", "-q", bare)))
  bare
}

# The render ref ("source" or "records") this copy of the study commits to.
render_ref <- function(root, which = "source") {
  id <- git_out(.cp_repo_path(root), c("config", "--get", "hvti.renderid"))[1]
  paste0("refs/renders/", id, "/", which)
}

git_out <- function(repo, args) {
  suppressWarnings(system2("git", shQuote(c("-C", repo, args)),
                           stdout = TRUE, stderr = TRUE))
}

# The divergence fixture: a local-only checkpoint, then another copy pushes
# its own main and data_request_submitted-1 to the remote first.
diverge_study <- function(dir) {
  root <- make_checkpoint_study(dir)
  bare <- make_bare_remote(dir)
  local_cp <- study_checkpoint("data_request_submitted", root = root)
  other <- file.path(dir, "other")
  git_out(dir, c("clone", "-q", bare, other))
  git_out(other, c("checkout", "-q", "-b", "main"))
  plant_files(other, "other.R")
  git_out(other, c("add", "-A"))
  git_out(other, c("commit", "-q", "-m", "other copy"))
  git_out(other, c("tag", "-a", "data_request_submitted-1", "-m", "other"))
  git_out(other, c("push", "-q", "origin", "main",
                   "refs/tags/data_request_submitted-1"))
  list(root = root, bare = bare, local_cp = local_cp)
}

# A pre-receive hook on a bare remote that refuses the first push carrying a
# tag update and accepts every later one. POSIX shell, so not for Windows.
reject_tag_push_once <- function(bare, marker) {
  hook <- file.path(bare, "hooks", "pre-receive")
  writeLines(c(
    "#!/bin/sh",
    paste0("marker='", marker, "'"),
    "while read old new ref; do",
    "  case \"$ref\" in refs/tags/*)",
    "    if [ ! -f \"$marker\" ]; then",
    "      touch \"$marker\"; echo 'tag update refused once' >&2; exit 1",
    "    fi;;",
    "  esac",
    "done",
    "exit 0"
  ), hook)
  Sys.chmod(hook, "755")
  invisible(hook)
}

# The divergence fixture after a replay whose log write was lost: the first
# push replays and retags, its tag push is refused, and the pre-push log is
# restored, so the entry names the pre-replay commit and the original tag.
lose_replay_log_write <- function(dir) {
  fx <- diverge_study(dir)
  reject_tag_push_once(fx$bare, file.path(dir, "rejected-once"))
  set_study_keys(fx$root, checkpoint = list(remote = fx$bare))
  log_path <- .cp_log_path(fx$root)
  before <- readLines(log_path)
  testthat::expect_warning(study_checkpoint_push(fx$root), "tag push rejected")
  writeLines(before, log_path)  # an interrupt before any log write
  fx
}

# Every tag on the remote names a commit on its main, never the local
# pre-replay commit.
expect_no_orphan_on_remote <- function(fx) {
  for (t in git_out(fx$bare, c("tag", "-l"))) {
    commit <- git_out(fx$bare, c("rev-parse", paste0(t, "^{commit}")))
    testthat::expect_false(identical(commit, fx$local_cp$commit), info = t)
    res <- system2("git", shQuote(c("-C", fx$bare, "merge-base",
                                    "--is-ancestor", commit, "main")))
    testthat::expect_equal(res, 0L, info = t)
  }
}

# A closed study whose reopening tag was renumbered, as delivery does:
# closed-abandoned-1, reopened-2, closed-abandoned-2, and no reopened-1.
gap_study <- function(dir) {
  root <- make_checkpoint_study(dir)
  repo <- .cp_repo_path(root)
  study_close("abandoned", root = root)
  suppressMessages(study_reopen("new PI", root = root))
  git_out(repo, c("tag", "reopened-2", "reopened-1"))
  git_out(repo, c("tag", "-d", "reopened-1"))
  study_close("abandoned", root = root)
  root
}

tag_commits <- function(repo) {
  tags <- git_out(repo, c("tag", "-l"))
  vapply(tags, function(t) git_out(repo, c("rev-parse", t)), character(1))
}

# Delete a directory tree that may hold git objects. Git writes its object
# files read-only, and on Windows unlink() cannot remove a read-only file, so
# a partial .git would survive and look like a repository. Clear the bit
# first, then insist the tree is gone.
remove_tree <- function(path) {
  files <- list.files(path, recursive = TRUE, full.names = TRUE,
                      all.files = TRUE, include.dirs = TRUE, no.. = TRUE)
  Sys.chmod(c(path, files), "0777", use_umask = FALSE)
  unlink(path, recursive = TRUE, force = TRUE)
  testthat::expect_false(dir.exists(path))
  invisible(path)
}

# Spec 2026-10-01 (#153): closure state across copies of a study. Two copies,
# A and B, share one file:// bare remote; both have taken a checkpoint, so B
# holds a .checkpoint/repo from before anything is closed.
two_copies <- function(.env = parent.frame()) {
  dir <- withr::local_tempdir(.local_envir = .env)
  bare <- make_bare_remote(dir)
  a <- make_checkpoint_study(file.path(dir, "a"))
  b <- make_checkpoint_study(file.path(dir, "b"))
  set_study_keys(a, checkpoint = list(remote = bare))
  set_study_keys(b, checkpoint = list(remote = bare))
  study_checkpoint("abstract_submitted", root = a)
  study_checkpoint("abstract_submitted", root = b)
  list(dir = dir, bare = bare, a = a, b = b)
}

two_studies <- function(dir) {
  a <- file.path(dir, "a")
  b <- file.path(dir, "b")
  suppressMessages(study_setup(a, "Origin", 1001L, renv = FALSE))
  suppressMessages(study_setup(b, "Destination", 1002L, renv = FALSE))
  plant_files(a, "30_analyses/fit.R")
  plant_files(b, "30_analyses/cluster.R")
  bare_a <- make_bare_remote(dir, "st-1001-a.git")
  set_study_keys(a, checkpoint = list(remote = bare_a))
  list(a = a, b = b, bare_a = bare_a)
}
