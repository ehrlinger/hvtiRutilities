test_that("a folder split after the remote exists follows spec section 8", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  parent <- file.path(dir, "shared")
  study_setup(parent, "Shared folder", 1001L, renv = FALSE)
  plant_files(parent, c("a_work/fit.R", "b_work/cluster.R"))
  bare_a <- make_bare_remote(dir, "st-1001-shared.git")
  set_study_keys(parent, checkpoint = list(remote = bare_a))
  study_checkpoint("abstract_submitted", root = parent)
  theirs <- study_checkpoint("manuscript_accepted", root = parent)

  # Step 2: void what belongs to B.
  suppressMessages(study_checkpoint_correct(theirs$entry$checkpoint_id,
                                            "belongs to ST1002", moved_to = 1002L,
                                            root = parent))
  # Step 3: A's subfolder becomes the root, .checkpoint/ and all.
  a <- file.path(parent, "a")
  dir.create(a)
  for (f in c("_study.yml", ".checkpoint", "a_work", "renv.lock", "README.md")) {
    if (file.exists(file.path(parent, f))) file.rename(file.path(parent, f), file.path(a, f))
  }
  # Step 4: B gets its own study.
  b <- file.path(parent, "b")
  dir.create(b)
  file.rename(file.path(parent, "b_work"), file.path(b, "b_work"))
  study_setup(b, "B", 1002L, adopt = TRUE, cleanup = FALSE, renv = FALSE)
  # Step 5: carry.
  carried <- suppressMessages(study_checkpoint_carry(a, theirs$entry$checkpoint_id,
                                                     root = b))
  expect_equal(carried$entry$carried_from$repository, "st-1001-shared")
  # Step 6: A's next checkpoint continues the same history and remote.
  nxt <- study_checkpoint("manuscript_submitted", root = a)
  expect_equal(nxt$delivery$git, "delivered")
  files <- git_out(bare_a, c("ls-tree", "-r", "--name-only", "manuscript_submitted-1"))
  expect_gt(length(files), 0L)
  expect_false(any(startsWith(files, "b_work/")))
  expect_true(all(c("abstract_submitted-1", "corrected-1") %in%
                    git_out(bare_a, c("tag", "-l"))))
})
