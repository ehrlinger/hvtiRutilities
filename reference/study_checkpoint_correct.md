# Correct a study checkpoint, delivered or not

Corrects a checkpoint recorded with the wrong kind, date, note,
attributes or snapshot, or in the wrong study. Nothing already pushed
moves. A checkpoint delivered to the remote or to Study Tracker is
**voided**: a `corrected-<n>` tag is added to its commit and a
correction entry is written to `.checkpoint/log.yml`, to be delivered
like any other. A checkpoint delivered nowhere is **withdrawn** instead,
as
[`study_checkpoint_withdraw()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_withdraw.md)
does. Either way, a replacement checkpoint carrying `supersedes` is then
recorded, unless `action` is `"void"`.

## Usage

``` r
study_checkpoint_correct(
  id,
  reason,
  kind = NULL,
  occurred_at = NULL,
  note = NULL,
  attributes = NULL,
  snapshot = c("reuse", "new"),
  action = c("replace", "void"),
  moved_to = NULL,
  root = study_root()
)
```

## Arguments

- id:

  Character(1). The `checkpoint_id` of the entry to correct.

- reason:

  Character(1). Why, for example
  `"recorded as submitted, it was a revision"`.

- kind, occurred_at, note, attributes:

  Replacement values; `NULL` keeps the original's.

- snapshot:

  `"reuse"` (the default) keeps the original's files; `"new"` takes a
  fresh snapshot.

- action:

  `"replace"` (the default) records a replacement; `"void"` records
  none, for an event that did not happen.

- moved_to:

  Integer(1). The ST number the checkpoint belongs to. Implies
  `action = "void"`.

- root:

  Character. Study root. Defaults to the study that contains the working
  directory.

## Value

A list of class `"study_checkpoint_correction"`, invisibly, with `route`
(`"void"` or `"withdraw"`), `correction`, `withdrawn` and `replacement`.

## Details

The replacement copies the original's `kind`, `occurred_at`, `note` and
`attributes`; the arguments given override them. With
`snapshot = "reuse"` it keeps the original's files: on the void route it
tags the original commit, and on the withdrawal route it copies that
commit's tree into a new commit, so the withdrawn commit never reaches
the remote. With `snapshot = "new"` it takes a fresh snapshot.

A checkpoint recorded in the wrong study is corrected here with
`moved_to`, then recorded in the right study with
[`study_checkpoint_carry()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_carry.md).
On the void route `moved_to` is recorded on the correction entry. On the
withdrawal route, the common case for a study without a remote, it is
recorded on the withdrawn entry itself, and
[`study_checkpoint_carry()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_carry.md)
accepts that entry. Either way Study Tracker never receives the wrong
record.

When Study Tracker never received the original, it receives neither the
original nor the void; only the replacement is posted.

If the replacement fails after the original was voided or withdrawn,
call this function again with the same arguments: it records the
replacement only.

`reason`, `note` and `attributes` leave the study folder; they must not
contain patient information.

## See also

[`study_checkpoint_carry()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_carry.md),
[`study_checkpoint_withdraw()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_withdraw.md),
[`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)

## Examples

``` r
# \donttest{
if (nzchar(Sys.which("git"))) {
  root <- file.path(tempdir(), "correct-example")
  study_setup(root, "Correct example", 1267L, renv = FALSE)
  withr::with_envvar(c(GIT_AUTHOR_NAME = "Example",
                       GIT_AUTHOR_EMAIL = "example@example.org",
                       GIT_COMMITTER_NAME = "Example",
                       GIT_COMMITTER_EMAIL = "example@example.org"), {
    cp <- study_checkpoint("manuscript_submitted", root = root)
    study_checkpoint_correct(cp$entry$checkpoint_id,
                             reason = "it was a revision",
                             kind = "revision_submitted", root = root)
  })
  unlink(root, recursive = TRUE)
}
#> note/reason/attributes leave the study folder (git and ST); they must not contain patient information.
#> Corrected manuscript_submitted-1 (57176d50-e60d-432f-b55f-51a15d1615f7) by withdrawing it; replaced by revision_submitted-1.
# }
```
