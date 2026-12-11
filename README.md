# GUILDA Documentation

Source of the GUILDA documentation site, <https://guilda-dev.github.io/guilda-doc/>:
Home, About, Getting Started and Tutorial (`index.html`).

GUILDA itself is developed in [guilda-dev/guilda](https://github.com/guilda-dev/guilda).
The class reference and the For Developer pages change with the code, so their sources stay in
that repository (`_GUILDAdoc`); `publish` copies them into the folder `_GUILDAdoc/` of this site,
which the tabs Reference and For Developer of `index.html` open.

The pages are static HTML and work from `file://` as well; open `index.html` in a browser.
GitHub Pages serves the `main` branch from the repository root (`.nojekyll` turns off Jekyll).

Third-party files in `vendor/` keep their own licenses; see [`vendor/README.md`](vendor/README.md).

The folders `Reference/`, `SeriesAnalysis/`, `SetEnvironment/`, `SourceCode/` and `aboutPowerSystem/`
hold only redirect pages: they keep the URLs of the old MkDocs site (until 2026) working by
forwarding each page to its new place.

## GUILDA for the scripts

The scripts in `scripts/` run GUILDA. `scripts/setup_guilda.m` finds it, puts it on the MATLAB path
and returns its folder, in this order:

1. the environment variable `GUILDA_ROOT`, for a GUILDA checkout of your own:
   ```matlab
   setenv("GUILDA_ROOT", "/path/to/guilda");
   ```
2. the submodule `guilda/`, once it is checked out (see [Getting the submodule](#getting-the-submodule)).

Without either, `setup_guilda` stops with an error that explains both. The scripts call it themselves;
to use the same GUILDA by hand, run `addpath("scripts"); setup_guilda` from the root of this repository.

## Publishing the site (maintainers)

The site is published from one local repository with two remotes:

| Remote    | Repository                                   | Site |
|-----------|----------------------------------------------|------|
| `origin`  | `git@github.com:guilda-dev/guilda-doc.git`   | public site, GitHub Pages from `main`: <https://guilda-dev.github.io/guilda-doc/> |
| `preview` | `git@github.com:guilda-dev/guilda-doc-preview.git` | preview site: <https://guilda-dev.github.io/guilda-doc-preview/> |

Every change goes to the preview site first; the same commit then goes to the public site.

### Cloning once

```bash
git clone git@github.com:guilda-dev/guilda-doc.git
cd guilda-doc
git remote add preview git@github.com:guilda-dev/guilda-doc-preview.git
git fetch preview
```

To keep the git directory outside the working tree (for example when the working tree is in a
synced cloud folder), give `--separate-git-dir` to `git clone` itself, not later; the submodule's
git directory is then placed under it correctly:

```bash
git clone --separate-git-dir=/path/outside/the/cloud/guilda-doc.git git@github.com:guilda-dev/guilda-doc.git
```

### Getting the submodule

GUILDA is the submodule `guilda/`. Check it out once, shallowly:

```bash
git submodule update --init --depth 1 guilda
```

### Choosing the GUILDA version

`publish` never fetches or moves GUILDA: it builds the pages from `guilda/` exactly as it is checked
out. Choose the version in a terminal at the root of this repository before running it.

The tip of `version4.0` (the usual case):

```bash
git -C guilda fetch --depth 1 origin version4.0 && git -C guilda checkout --detach FETCH_HEAD
```

Another branch, or a specific tag or commit:

```bash
git -C guilda fetch --depth 1 origin <branch-or-tag> && git -C guilda checkout --detach FETCH_HEAD
git -C guilda fetch --depth 1 origin <full-commit-sha> && git -C guilda checkout --detach FETCH_HEAD
```

See which one is checked out (`git submodule status` marks with `+` a checkout that differs from
the commit recorded in this repository):

```bash
git -C guilda log --oneline -1
git submodule status
```

### Running publish

From the root of this repository, in MATLAB:

```matlab
publish                 % rebuild _GUILDAdoc/ from guilda/ and commit; the existing images are kept
publish(Figures=true)   % also regenerate the figures and animations of Home and About (needs ffmpeg)
preview                 % open index.html in the web browser to look at the result
```

`publish` first prints which GUILDA commit it uses. It stops unless this repository is clean, then:

1. with `Figures=true` only, runs every figure script in `scripts/figures/` (`make_*.m`) with its
   defaults and commits the changed `images/` as `docs: regenerate figures from guilda@<sha>`. If a
   script fails, `publish` stops, names the script and commits nothing.
2. runs `scripts/publish_doc.m`: rebuilds the class reference from GUILDA (GUILDA classes only) and
   replaces `_GUILDAdoc/` with the GUILDA `_GUILDAdoc` (the reference and the For Developer pages).
   The header tabs Home, About, Getting Started and Tutorial are pointed to `../index.html`, so they
   stay in this site.
3. commits `_GUILDAdoc/` and the `guilda` gitlink as `docs: publish reference from guilda@<sha> (<branch>)`.
   `<branch>` is the remote branch at that commit (`version4.0` after the command above), or
   `detached` when no branch points at it. With no change, nothing is committed.

`publish` never pushes. To build from a GUILDA checkout of your own instead of `guilda/`, set
`GUILDA_ROOT` before running it (`setenv("GUILDA_ROOT", "/path/to/guilda")`); then `guilda/` is
neither used nor committed.

User classes (`database/User`), `database/manifest.json` and `database/callgraph_cache.mat` are
local data and are not published. The builders in `scripts/private/` started as copies of those in
GUILDA `@GUILDA/private` and print a longer log; take over changes of the database format from GUILDA.

### Requirements for Figures=true

The figure scripts encode the animations with ffmpeg (H.264), looked up in `/opt/homebrew/bin`,
`/usr/local/bin` and `/usr/bin`. Install it with Homebrew:

```bash
brew install ffmpeg
```

If ffmpeg fails to start with `Library not loaded` after a `brew upgrade`, reinstall it:

```bash
brew reinstall ffmpeg
```

`make_about_opf_formulation.m` also needs the Optimization Toolbox of MATLAB.

### Pushing: preview first, then the public site

After `publish`, in a terminal at the root of this repository, check the commits:

```bash
git log --oneline -3
```

Push them to the preview site (use `HEAD:main` instead of `main` when you work on another branch):

```bash
git push preview main
```

Look at <https://guilda-dev.github.io/guilda-doc-preview/> once GitHub Pages has rebuilt it. When it
is right, publish the same commit to the public site:

```bash
git fetch origin && git merge-base --is-ancestor origin/main HEAD && git push origin HEAD:main
```

The command pushes only when `origin/main` is already contained in `HEAD`. If it stops, `origin/main`
has commits that are not in `HEAD`: merge them first (`git merge origin/main`), push the result to
the preview site again, check it, and repeat. Never use `--force`.
The public site is <https://guilda-dev.github.io/guilda-doc/>.

## Figures of Home and About

`scripts/figures/` makes the images and animations of the Home and About tabs into `images/home/`
and `images/about/` (see the help of each script for its options and requirements). Run them from the
root of this repository; they find `scripts/setup_guilda.m` themselves. `publish(Figures=true)` runs all of them;
to run one alone, for example:

```bash
matlab -batch "addpath('scripts/figures'); make_home_guilda_network();"
```
