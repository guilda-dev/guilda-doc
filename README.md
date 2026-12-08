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

## Updating the site

Clone with the submodule `guilda/` (the GUILDA release snapshot `version4.0`), run `publish` in
MATLAB at the root of this repository, then push:

```bash
git clone --recurse-submodules --shallow-submodules https://github.com/guilda-dev/guilda-doc-preview.git
```

```matlab
>> publish                  % figures of Home/About, then the reference
>> publish(Figures=false)   % the reference only
```

```bash
git push origin main
```

`publish` needs a clean working tree. It runs every figure script in `scripts/figures/` and commits
the changed `images/` as `docs: regenerate figures from guilda@<sha>`, then runs
`scripts/publish_doc.m`, which commits `_GUILDAdoc/` as `docs: publish reference from guilda@<sha>`.
It never pushes. If a figure script fails, it stops, names the script and commits nothing.

## Details

- GUILDA: `setup_guilda.m` uses the environment variable `GUILDA_ROOT` when it is set
  (`setenv("GUILDA_ROOT", "/path/to/guilda")`, a GUILDA checkout of your own), else the submodule
  `guilda/` (`git submodule update --init --depth 1 guilda` in an existing clone).
- `scripts/publish_doc.m` rebuilds the class reference (GUILDA classes only) and replaces
  `_GUILDAdoc/` with the GUILDA `_GUILDAdoc`: the reference, the For Developer pages and the update
  log. Its builders in `scripts/private/` are copies of those in GUILDA `@GUILDA/private`; keep them
  in step with GUILDA.
- `scripts/figures/make_*.m` each make some images or animations of Home and About into `images/`;
  see the help of each script for its options.
