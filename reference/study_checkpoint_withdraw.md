# Withdraw a checkpoint before it is delivered

Stops a checkpoint recorded in the wrong study from ever being
delivered. The outbox entry in `.checkpoint/log.yml` is kept, marked
`state: withdrawn` with the reason and the time, and its local tag in
`.checkpoint/repo` is deleted. Neither
[`study_checkpoint_push()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_push.md)
nor the institution layer delivers a withdrawn entry.

## Usage

``` r
study_checkpoint_withdraw(id, reason, root = study_root())
```

## Arguments

- id:

  Character(1). The entry's `checkpoint_id`, as `.checkpoint/log.yml`
  shows it.

- reason:

  Character(1). Why it is withdrawn, for example
  `"recorded in ST1319, belongs to ST1398"`. Kept in the outbox; it must
  not contain patient information.

- root:

  Character. Study root. Defaults to the study that contains the working
  directory.

## Value

The withdrawn outbox entry, as a list, invisibly.

## Details

Only a checkpoint that has not been delivered anywhere can be withdrawn.
A pushed tag is never moved, so an entry whose git or StudyTracker
delivery is `delivered` stops with an error, as do closures, reopenings,
entries that never committed (`abandoned`) and entries already
withdrawn.

The snapshot commit is taken off `.checkpoint/repo`'s `main` too, so it
never reaches the remote. Later commits on `main` are replayed onto the
commit before it, with the same content; their tags move with them and
their outbox entries record the old commit as `replayed_from`, as a
delivery replay does. Each snapshot holds the whole study as it was, so
no later snapshot carries anything that only the withdrawn one added.
When the study has a remote, it is fetched first, and a commit the
remote already holds (its `main` was pushed but its tag was not) cannot
be taken back, even on a retry after an interrupted withdrawal: the call
stops, as it does when the remote cannot be reached or another tag, such
as a reopening, names the same commit.

The function holds the checkpoint lock `.checkpoint/lock` while it runs,
as
[`study_checkpoint()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint.md)
does, and first settles any entry a crash left half-written. Record the
checkpoint in the right study with
[`study_checkpoint()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint.md).

## See also

[`study_checkpoint()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint.md),
[`study_checkpoint_push()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_push.md),
[`study_checkpoint_correct()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_correct.md),
[`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)

## Examples

``` r
# \donttest{
if (nzchar(Sys.which("git"))) {
  root <- file.path(tempdir(), "withdraw-example")
  study_setup(root, "Withdraw example", 1267L, renv = FALSE)
  withr::with_envvar(c(GIT_AUTHOR_NAME = "Example",
                       GIT_AUTHOR_EMAIL = "example@example.org",
                       GIT_COMMITTER_NAME = "Example",
                       GIT_COMMITTER_EMAIL = "example@example.org"), {
    cp <- study_checkpoint("abstract_submitted", root = root)
    study_checkpoint_withdraw(cp$entry$checkpoint_id,
                              reason = "recorded in the wrong study",
                              root = root)
  })
  unlink(root, recursive = TRUE)
}
#> Withdrew abstract_submitted-1 (a573b400-d4b3-4687-9c1e-8a29fdd42c9a); it will not be delivered.
# }
```
