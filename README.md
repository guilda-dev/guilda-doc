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
2. the submodule `guilda/` (the GUILDA release snapshot, branch `version4.0`), once it is checked out:
   ```bash
   git submodule update --init --depth 1 guilda
   ```

Without either, `setup_guilda` stops with an error that explains both. The scripts call it themselves;
to use the same GUILDA by hand, run `addpath("scripts"); setup_guilda` from the root of this repository.

## Publishing the figures and the class reference

From the root of this repository, in MATLAB:

```matlab
publish                 % update guilda/, regenerate the figures, rebuild _GUILDAdoc/, commit
publish(Pull=false)     % the same with guilda/ as it is (offline, or fetched in a terminal)
publish(Figures=false)  % the reference only, without the figures of Home and About
preview                 % open index.html in the web browser
```

`publish` stops unless this repository is clean, then:

1. moves `guilda/` to the tip of its branch: the branch it is on, or, on a detached HEAD (as after
   `git submodule update`), the `branch` of `.gitmodules` (`version4.0`). It fetches that branch
   shallowly and sets the local branch to it. With `GUILDA_ROOT` set, that GUILDA is used as it is.
2. runs every figure script in `scripts/figures/` (`make_*.m`) with its defaults and commits the
   changed `images/` as `docs: regenerate figures from guilda@<sha>`. If a script fails, `publish`
   stops, names the script and commits nothing. `Figures=false` skips this step.
3. runs `scripts/publish_doc.m`: rebuilds the class reference from GUILDA (GUILDA classes only) and
   replaces `_GUILDAdoc/` with the GUILDA `_GUILDAdoc` (the reference and the For Developer pages). The header tabs Home, About, Getting Started and Tutorial are pointed to
   `../index.html`, so they stay in this site. The log says what each step reads and writes.
4. commits `_GUILDAdoc/` and the `guilda` gitlink as `docs: publish reference from guilda@<sha> (<branch>)`.
   It never pushes.

git never asks for a password or key passphrase inside MATLAB (`GIT_TERMINAL_PROMPT=0`, ssh in batch
mode): a remote that needs one fails at once and `publish` prints the commands to fetch in a
terminal, then `publish(Pull=false)`. The submodule URL is https and needs no key, unless your git
config rewrites it to ssh (`url.<base>.insteadOf`).

User classes (`database/User`), `database/manifest.json` and `database/callgraph_cache.mat` are
local data and are not published. The builders in `scripts/private/` started as copies of those in
GUILDA `@GUILDA/private` and print a longer log; take over changes of the database format from GUILDA.

## Figures of Home and About

`scripts/figures/` makes the images and animations of the Home and About tabs into `images/home/`
and `images/about/` (see the help of each script for its options and requirements). Run them from the
root of this repository; they find `scripts/setup_guilda.m` themselves. `publish` runs all of them;
to run one alone, for example:

```bash
matlab -batch "addpath('scripts/figures'); make_home_guilda_network();"
```
