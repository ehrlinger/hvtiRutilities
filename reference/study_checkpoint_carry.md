# Record, in the right study, a checkpoint filed in the wrong one

The second half of correcting a checkpoint recorded in the wrong study.
In the wrong study,
[`study_checkpoint_correct()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_correct.md)
with `moved_to` voids it; here, in the right study, this function
records it again: a fresh snapshot of this study, with the original's
kind and, unless given, its `occurred_at`, `note` and `attributes`. The
entry records `supersedes` and `carried_from` (the original's ST number,
id, repository, commit and tag), which also go into `CHECKPOINT.yml` and
the tag message, so the code as it stood at the event stays traceable.

## Usage

``` r
study_checkpoint_carry(
  from,
  id,
  occurred_at = NULL,
  note = NULL,
  attributes = NULL,
  root = study_root()
)
```

## Arguments

- from:

  Character. The root of the study the checkpoint was filed in.

- id:

  Character(1). Its `checkpoint_id` there.

- occurred_at, note, attributes:

  Override the original's values.

- root:

  Character. This study's root. Defaults to the study that contains the
  working directory.

## Value

An object of class `"study_checkpoint"`, invisibly.

## Details

The other study's outbox is only read, never locked or written. Carrying
needs either a correction there whose `moved_to` is this study's ST
number, or the checkpoint itself withdrawn with that `moved_to`, so the
correction always comes first. Carrying the same checkpoint twice is an
error.

When the original was withdrawn rather than voided, which happens when
it was never delivered, `carried_from` has no `git_commit` or `tag`: the
withdrawn commit was taken off the origin's `main` and never pushed, and
its tag was deleted, so there is nothing to point at.

## See also

[`study_checkpoint_correct()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_correct.md),
[`study_checkpoint()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint.md)

## Examples

``` r
# \donttest{
if (nzchar(Sys.which("git"))) {
  a <- file.path(tempdir(), "carry-a")
  b <- file.path(tempdir(), "carry-b")
  study_setup(a, "Filed here", 1001L, renv = FALSE)
  study_setup(b, "Belongs here", 1002L, renv = FALSE)
  withr::with_envvar(c(GIT_AUTHOR_NAME = "Example",
                       GIT_AUTHOR_EMAIL = "example@example.org",
                       GIT_COMMITTER_NAME = "Example",
                       GIT_COMMITTER_EMAIL = "example@example.org"), {
    cp <- study_checkpoint("manuscript_accepted", root = a)
    study_checkpoint_correct(cp$entry$checkpoint_id, "belongs to ST1002",
                             moved_to = 1002L, root = a)
    study_checkpoint_carry(a, cp$entry$checkpoint_id, root = b)
  })
  unlink(c(a, b), recursive = TRUE)
}
#> note/reason/attributes leave the study folder (git and ST); they must not contain patient information.
#> Corrected manuscript_accepted-1 (40274367-76f3-44cc-8c1c-a0ad4520fbf3) by withdrawing it.
# }
```
