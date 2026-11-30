# GUILDA Documentation

Source of the GUILDA documentation site, <https://guilda-dev.github.io/guilda-doc/>:
Home, About, Getting Started, Tutorial and the "Understanding power systems" pages (`lecture/`).

GUILDA itself is developed in [guilda-dev/guilda](https://github.com/guilda-dev/guilda).
The class reference, the For Developer pages and the update log change with the code, so their
sources stay in that repository (`_GUILDAdoc`); `scripts/publish_doc.m` copies them into the folder
`_GUILDAdoc/` of this site, which the tabs Reference, For Developer and Update Log of `index.html` open.

The pages are static HTML and work from `file://` as well; open `index.html` in a browser.
GitHub Pages serves the `main` branch from the repository root (`.nojekyll` turns off Jekyll).

Third-party files in `vendor/` keep their own licenses; see [`vendor/README.md`](vendor/README.md).

The folders `Reference/`, `SeriesAnalysis/`, `SetEnvironment/`, `SourceCode/` and `aboutPowerSystem/`
hold only redirect pages: they keep the URLs of the old MkDocs site (until 2026) working by
forwarding each page to its new place.

## GUILDA for the scripts

The scripts in `scripts/` run GUILDA. `setup_guilda.m` finds it, puts it on the MATLAB path and
returns its folder, in this order:

1. the environment variable `GUILDA_ROOT`, for a GUILDA checkout of your own:
   ```matlab
   setenv("GUILDA_ROOT", "/path/to/guilda");
   ```
2. the submodule `guilda/` (the GUILDA release snapshot `version4.0`), once it is checked out:
   ```bash
   git submodule update --init --depth 1 guilda
   ```

Without either, `setup_guilda` stops with an error that explains both. The scripts call it themselves;
run `setup_guilda` from the root of this repository to use the same GUILDA by hand.

## Publishing the class reference

`scripts/publish_doc.m` rebuilds the class reference from the GUILDA that `setup_guilda` finds
(GUILDA classes only, no user classes) and replaces `_GUILDAdoc/` with the GUILDA `_GUILDAdoc`:
the reference, the For Developer pages and the update log. This repository and the GUILDA source
must have no uncommitted changes. It commits `_GUILDAdoc/` to the current branch as
`docs: publish reference from guilda@<sha>` and never pushes:

```bash
matlab -batch "run('scripts/publish_doc.m')"
```

User classes (`database/User`), `database/manifest.json` and `database/callgraph_cache.mat` are
local data and are not copied. The builders in `scripts/private/` are copies of those in GUILDA
`@GUILDA/private`; keep them in step with GUILDA.

## Figures of Home and About

`scripts/figures/` makes the images and animations of the Home and About tabs into `images/home/`
and `images/about/` (see the help of each script for its options and requirements), for example:

```bash
matlab -batch "addpath('scripts/figures'); make_home_guilda_network();"
```
