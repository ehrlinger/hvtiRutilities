test_that(".cp_entry_id() reads a correction_id", {
  expect_equal(.cp_entry_id(list(type = "correction", correction_id = "c1")), "c1")
  expect_equal(.cp_entry_id(list(checkpoint_id = "k1")), "k1")
})

test_that(".cp_tag_commit() tags a commit that is not HEAD", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  first <- study_checkpoint("abstract_submitted", root = root)
  study_checkpoint("manuscript_submitted", root = root)
  repo <- .cp_repo_path(root)
  sha <- .cp_tag_commit(repo, "corrected-1", c("correction", "", "x: 1"),
                        first$commit)
  expect_equal(sha, first$commit)
  expect_equal(git_out(repo, c("rev-parse", "corrected-1^{commit}")), first$commit)
  expect_equal(git_out(repo, c("cat-file", "-t", "corrected-1")), "tag")
})

test_that(".cp_record() sets extra fields and a preset checkpoint_id", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  study <- .cp_study(root, "t")
  row <- .cp_kind_check(.cp_kinds(root), "abstract_submitted", "t")
  held <- .cp_lock(root, "t")
  on.exit(.cp_unlock(held), add = TRUE)
  res <- .cp_record(root, study, row, "abstract_submitted", NULL, NULL,
                    Sys.Date(), held, "t",
                    extra = list(checkpoint_id = "fixed-id", supersedes = "old-id"))
  e <- .cp_log_find(root, "fixed-id")
  expect_equal(e$supersedes, "old-id")
  meta <- yaml::yaml.load(paste(git_out(.cp_repo_path(root),
                                        c("show", "HEAD:CHECKPOINT.yml")),
                                collapse = "\n"))
  expect_equal(meta$supersedes, "old-id")
  expect_match(paste(git_out(.cp_repo_path(root),
                             c("tag", "-l", "--format=%(contents)", res$tag)),
                     collapse = "\n"), "supersedes: old-id", fixed = TRUE)
})
