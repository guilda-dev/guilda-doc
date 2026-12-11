function publish(opt)
% Rebuild the class reference into _GUILDAdoc/ from guilda/ as it is checked out, optionally regenerate the figures, and commit them.
%
% >> publish                % from the root of this repository
% >> publish(Figures=true)  % also regenerate the figures of Home and About (needs ffmpeg)
% >> preview                % then look at the result
%
% publish never fetches or moves GUILDA: it builds from guilda/ exactly as
% it is checked out (or from GUILDA_ROOT when that is set). Choose the GUILDA
% version in a terminal before running it; see "Choosing the GUILDA version"
% in README.md. The GUILDA commit used is printed at the start.
%
% Steps (each prints a header):
%   1. The working tree of this repository is clean: no changes to tracked
%      files, no untracked files under _GUILDAdoc/ except local data
%      (database/User, database/manifest.json, database/callgraph_cache.mat).
%   2. With Figures=true, every figure script in scripts/figures (make_*.m)
%      runs with its defaults and writes into images/; the changed images/
%      are committed as "docs: regenerate figures from guilda@<sha>". If a
%      script fails, publish stops with an error that names it and commits
%      nothing; its output stays in the working tree to inspect or discard.
%      By default (Figures=false) the existing images are kept as they are.
%   3. scripts/publish_doc.m rebuilds the reference from that GUILDA and
%      replaces _GUILDAdoc/.
%   4. _GUILDAdoc/ and the guilda gitlink (and .gitmodules) are committed as
%      "docs: publish reference from guilda@<sha> (<branch>)". <branch> is the
%      branch guilda/ is on; on a detached HEAD (as after checking out a
%      fetched commit), the remote branch that points at it, otherwise
%      "detached". Nothing is pushed; with no change, nothing is committed.
    arguments (Input)
        opt.Figures (1,1) logical = false  % Run the figure scripts in scripts/figures and commit images/ (needs ffmpeg); false keeps the existing images.
    end
    s_site = string(fileparts(mfilename("fullpath")));
    addpath(fullfile(s_site, "scripts"));   % setup_guilda, publish_doc

    s_env_root = string(getenv("GUILDA_ROOT"));
    bln_submodule = strlength(s_env_root) == 0;
    if bln_submodule
        s_guilda = fullfile(s_site, "guilda");
        if ~isfolder(fullfile(s_guilda, ".git")) && ~isfile(fullfile(s_guilda, ".git"))
            error("publish:NoSubmodule", ...
                "guilda/ is not checked out. In a terminal at the root of this repository run:\n" + ...
                "  git submodule update --init --depth 1 guilda");
        end
    else
        s_guilda = s_env_root;
    end
    s_sha    = strtrim(run_git(s_guilda, "rev-parse --short HEAD"));
    s_branch = guilda_branch(s_guilda);

    fprintf("\n=== Publish the GUILDA reference into this site ===\n")
    fprintf("Site  : %s (branch %s)\n", home_short(s_site), strtrim(run_git(s_site, "rev-parse --abbrev-ref HEAD")))
    if bln_submodule
        fprintf("GUILDA: guilda/ at %s (%s), used as it is checked out; not fetched\n", commit_line(s_guilda, "HEAD"), s_branch)
    else
        fprintf("GUILDA: GUILDA_ROOT = %s at %s (%s); guilda/ is not used or committed\n", ...
            home_short(s_env_root), commit_line(s_guilda, "HEAD"), s_branch)
    end
    fprintf("        To build for another GUILDA, check it out in a terminal first (README.md, ""Choosing the GUILDA version"").\n")

    % 1. Clean working tree
    step_header(1, "Check that this repository has no uncommitted changes")
    check_site_clean(s_site);

    % 2. Figures
    step_header(2, "Regenerate the figures of Home and About (scripts/figures/make_*.m)")
    if ~opt.Figures
        fprintf("  Skipped: the existing images are kept (publish(Figures=true) regenerates them).\n")
    else
        s_figures = fullfile(s_site, "scripts", "figures");
        if ~any(strcmp(strsplit(path, pathsep), s_figures))
            addpath(s_figures);
            cleanup_path = onCleanup(@() rmpath(s_figures));   % restores the path on return or error
        end
        sct_scripts = dir(fullfile(s_figures, "make_*.m"));
        for s_name = string(erase({sct_scripts.name}, ".m"))
            fprintf("  %s ...\n", s_name)
            t_start = tic;
            try
                feval(s_name);
            catch me
                close all force
                error("publish:FigureFailed", ...
                    "scripts/figures/%s.m failed; nothing was committed. Its output, if any, is left in images/ (discard it with git restore / git clean).\n%s", ...
                    s_name, me.message);
            end
            close all force
            fprintf("  %s done (%.0f s)\n", s_name, toc(t_start))
        end
        run_git(s_site, "add -A -- images");
        s_images = strtrim(run_git(s_site, "diff --cached --name-status -- images"));
        if s_images == ""
            fprintf("  No changes: the figures already match guilda@%s; nothing committed.\n", s_sha)
        else
            s_message = sprintf("docs: regenerate figures from guilda@%s", s_sha);
            run_git(s_site, "commit -q -m """ + s_message + """ -- images");
            fprintf("  Committed %s: %s\n", strtrim(run_git(s_site, "rev-parse --short HEAD")), s_message)
        end
    end

    % 3. Build
    step_header(3, "Rebuild the class reference and copy it into _GUILDAdoc/ (scripts/publish_doc.m)")
    sct_doc = publish_doc();

    % 4. Commit
    sv_paths = "_GUILDAdoc";
    if bln_submodule
        sv_paths = [sv_paths, "guilda", ".gitmodules"];
        step_header(4, "Commit _GUILDAdoc/ and the guilda gitlink")
    else
        step_header(4, "Commit _GUILDAdoc/")
    end
    s_spec = strjoin(sv_paths, " ") + " "":(exclude)_GUILDAdoc/database/User"" " + ...
        """:(exclude)_GUILDAdoc/database/manifest.json"" "":(exclude)_GUILDAdoc/database/callgraph_cache.mat""";
    run_git(s_site, "add -A -- " + s_spec);
    s_staged = strtrim(run_git(s_site, "diff --cached --name-status"));
    s_hash = "";
    if s_staged == ""
        fprintf("  No changes: _GUILDAdoc/ already matches guilda@%s; nothing committed.\n", s_sha)
    else
        sv_lines = splitlines(s_staged);
        fprintf("  Staged %d path(s):\n", numel(sv_lines))
        n_show = min(numel(sv_lines), 15);
        fprintf("    %s\n", sv_lines(1:n_show))
        if numel(sv_lines) > n_show
            fprintf("    ... and %d more\n", numel(sv_lines) - n_show)
        end
        s_message = sprintf("docs: publish reference from guilda@%s (%s)", s_sha, s_branch);
        run_git(s_site, "commit -q -m """ + s_message + """");
        s_hash = strtrim(run_git(s_site, "rev-parse --short HEAD"));
        fprintf("  Committed %s: %s\n", s_hash, s_message)
        fprintf("  Not pushed: review the commit, then push from a terminal.\n")
    end

    % Summary
    fprintf("\n=== Summary ===\n")
    fprintf("  GUILDA  : %s (%s, branch %s)\n", commit_line(s_guilda, "HEAD"), sct_doc.Guilda, s_branch)
    sv_label = "_GUILDAdoc/" + sct_doc.Folders + "/";
    sv_label(sct_doc.Folders == "(top)") = "_GUILDAdoc/ (top level)";
    fprintf("  Written : %d files: %s\n", sum(sct_doc.Counts), strjoin(sv_label + " " + string(sct_doc.Counts), ", "))
    if s_hash == ""
        fprintf("  Commit  : none (no changes)\n")
    else
        fprintf("  Commit  : %s on %s\n", s_hash, strtrim(run_git(s_site, "rev-parse --abbrev-ref HEAD")))
    end
    fprintf("  Look at the site: >> preview\n\n")
end


function check_site_clean(s_site)
    % Stop with the list of what is dirty, except local data under _GUILDAdoc/database.
    arguments (Input)
        s_site (1,1) string  % Root folder of this site.
    end
    s_tracked = strtrim(run_git(s_site, "status --porcelain --untracked-files=no --ignore-submodules=all"));
    sv_untracked = splitlines(strtrim(run_git(s_site, "status --porcelain --untracked-files=all -- _GUILDAdoc")));
    sv_untracked = sv_untracked(sv_untracked ~= "");
    sv_local = ["?? _GUILDAdoc/database/User/", "?? _GUILDAdoc/database/manifest.json", "?? _GUILDAdoc/database/callgraph_cache.mat"];
    bln_local = startsWith(sv_untracked, sv_local);
    if s_tracked ~= "" || any(~bln_local)
        fprintf(2, "  This repository is not clean:\n");
        if s_tracked ~= ""
            fprintf(2, "%s\n", indent(s_tracked));
        end
        if any(~bln_local)
            fprintf(2, "%s\n", indent(strjoin(sv_untracked(~bln_local), newline)));
        end
        error("publish:NotClean", "Commit, stash or remove the changes listed above, then run publish again.");
    end
    fprintf("  Clean.")
    if any(bln_local)
        fprintf(" Local data under _GUILDAdoc/database stays and is not published (%d file(s)).", sum(bln_local))
    end
    fprintf("\n")
end


function s_branch = guilda_branch(s_repo)
    % Label of the GUILDA checkout: its branch; on a detached HEAD, the remote branch that points at HEAD, otherwise "detached".
    arguments (Input)
        s_repo (1,1) string  % Repository folder.
    end
    arguments (Output)
        s_branch (1,1) string  % Branch name, or "detached".
    end
    [r_status, s_out] = system(sprintf('git --no-pager -C "%s" symbolic-ref -q --short HEAD', s_repo));
    if r_status == 0
        s_branch = strtrim(string(s_out));
        return
    end
    sv_remote = strtrim(splitlines(run_git(s_repo, "branch -r --points-at HEAD --format=""%(refname:short)""")));
    sv_remote = sv_remote(sv_remote ~= "" & ~endsWith(sv_remote, "/HEAD") & contains(sv_remote, "/"));
    if isempty(sv_remote)
        s_branch = "detached";
    else
        s_branch = extractAfter(sv_remote(1), "/");
    end
end


function s_line = commit_line(s_repo, s_rev)
    % "<short hash> <subject>" of a commit.
    arguments (Input)
        s_repo (1,1) string  % Repository folder.
        s_rev (1,1) string   % Commit.
    end
    arguments (Output)
        s_line (1,1) string  % Short hash and subject.
    end
    s_line = strtrim(run_git(s_repo, "log -1 --format=""%h %s"" " + s_rev));
end


function step_header(i_step, s_title)
    % Header line of one step.
    arguments (Input)
        i_step (1,1) double   % Step number.
        s_title (1,1) string  % What the step does.
    end
    fprintf("\n==> [%d/4] %s\n", i_step, s_title)
end


function s_out = indent(s_text)
    % s_text with every line indented by four spaces.
    arguments (Input)
        s_text (1,1) string  % Text, possibly several lines.
    end
    arguments (Output)
        s_out (1,1) string  % Indented text.
    end
    s_out = "    " + join(splitlines(strtrim(s_text)), newline + "    ");
end


function s_out = run_git(s_dir, s_args)
    % Run git in s_dir; stop with its output when it fails.
    arguments (Input)
        s_dir (1,1) string   % Folder to run git in.
        s_args (1,1) string  % Arguments after "git -C <dir>".
    end
    arguments (Output)
        s_out (1,1) string  % Output of git.
    end
    [r_status, s_out] = system(sprintf('git --no-pager -C "%s" %s', s_dir, s_args));
    if r_status ~= 0
        error("publish:GitFailed", "git %s failed in %s:\n%s", s_args, home_short(s_dir), s_out);
    end
end


function s_shown = home_short(s_path)
    % s_path with ~ for the home folder.
    arguments (Input)
        s_path (1,1) string  % Absolute path.
    end
    arguments (Output)
        s_shown (1,1) string  % Path to print.
    end
    s_home = string(char(java.lang.System.getProperty('user.home')));
    s_shown = s_path;
    if strlength(s_home) > 0 && startsWith(s_path, s_home)
        s_shown = "~" + extractAfter(s_path, strlength(s_home));
    end
end
