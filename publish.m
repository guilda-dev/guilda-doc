function publish(opt)
% Update the whole site from GUILDA: regenerate the figures of Home and About, then publish the reference.
%
% >> publish                    % from the root of this repository
% >> publish(Figures=false)     % the reference only (scripts/publish_doc)
%
% Steps:
%   1. Checks: git is available, this repository has no uncommitted changes
%      or untracked files and the GUILDA source no uncommitted changes
%      (submodules are not checked), so that the generated files do not mix
%      with other edits.
%   2. Finds GUILDA once with setup_guilda (GUILDA_ROOT, else the submodule
%      guilda/).
%   3. Runs every figure script in scripts/figures (make_*.m) with its
%      defaults, which write into images/. If one fails, publish stops with an
%      error that names it, and commits nothing; its output stays in the
%      working tree to inspect or discard.
%   4. Commits the changed files under images/ to the current branch as
%      "docs: regenerate figures from guilda@<sha>", only when something
%      changed.
%   5. Runs scripts/publish_doc, which commits _GUILDAdoc/ in its own commit.
% Nothing is pushed: review the commits, then push from a terminal (the
% command is printed at the end). scripts/ and scripts/figures are on the
% MATLAB path only while publish runs.
% Note: this file shadows the MATLAB function publish while the root of this
% repository is the current folder.
    arguments (Input)
        opt.Figures (1,1) logical = true   % Run the figure scripts in scripts/figures.
    end
    s_site = string(fileparts(mfilename("fullpath")));
    s_scripts = fullfile(s_site, "scripts");
    s_figures = fullfile(s_scripts, "figures");

    % 1. Checks (no side effects before they pass)
    check_git();
    check_clean(s_site, "This repository", true);

    % 2. GUILDA
    addpath(s_site);
    s_guilda = setup_guilda();
    check_clean(s_guilda, "The GUILDA source", false);
    s_sha = strtrim(run_git(s_guilda, 'rev-parse --short HEAD'));
    s_branch = strtrim(run_git(s_site, 'rev-parse --abbrev-ref HEAD'));

    obj_path = add_path_for_run([s_scripts, s_figures]); %#ok<NASGU> restores the path on return or error

    % 3. Figures
    if opt.Figures
        fprintf('\n === Regenerate Figures === \n')
        sct_scripts = dir(fullfile(s_figures, "make_*.m"));
        sv_names = string(erase({sct_scripts.name}, ".m"));
        for s_name = sv_names
            fprintf('  %s ...\n', s_name)
            tic_start = tic;
            try
                feval(s_name);
            catch me
                close all force
                error("publish:FigureFailed", ...
                    "scripts/figures/%s.m failed; nothing was committed. Its output, if any, is left in images/ (discard it with git restore/git clean).\n%s", ...
                    s_name, me.message);
            end
            close all force
            fprintf('  %s done (%.0f s)\n', s_name, toc(tic_start))
        end

        % 4. Commit the figures
        run_git(s_site, 'add -A -- images');
        s_changes = run_git(s_site, 'diff --cached --name-status -- images');
        if strlength(strtrim(s_changes)) == 0
            fprintf('  No changes: the figures already match guilda@%s.\n', s_sha)
        else
            s_message = sprintf('docs: regenerate figures from guilda@%s', s_sha);
            run_git(s_site, sprintf('commit -q -m "%s" -- images', s_message));
            fprintf('  Committed to %s : %s\n%s', s_branch, s_message, s_changes)
        end
    end

    % 5. Reference
    publish_doc();

    fprintf('Review the commits, then push from a terminal at %s:\n  git push origin %s\n\n', s_site, s_branch)
end


function obj_cleanup = add_path_for_run(sv_folders)
    % Add the folders that are not on the path yet, and remove them again on cleanup.
    sv_path = string(strsplit(path, pathsep));
    sv_new = sv_folders(~ismember(sv_folders, sv_path));
    for s_folder = sv_new
        addpath(s_folder);
    end
    obj_cleanup = onCleanup(@() remove_folders(sv_new));
end


function remove_folders(sv_folders)
    for s_folder = sv_folders
        rmpath(s_folder);
    end
end


function check_git()
    [r_status, ~] = system('git --version');
    if r_status ~= 0
        error("publish:NoGit", "git is not found. Install git and make it available on the system path.");
    end
end


function check_clean(s_root, s_name, bln_untracked)
    % bln_untracked: untracked files count as well (the site, whose images/ are committed).
    [r_status, s_out] = system(sprintf('git --no-pager -C %s rev-parse --is-inside-work-tree', quote(s_root)));
    if r_status ~= 0 || ~strcmp(strtrim(s_out), 'true')
        error("publish:NoRepository", "%s is not a git repository: %s", s_name, s_root);
    end
    % Submodules (guilda/ here) are other repositories.
    s_untracked = "no";
    if bln_untracked
        s_untracked = "all";
    end
    s_changes = run_git(s_root, sprintf('status --porcelain --ignore-submodules=all --untracked-files=%s', s_untracked));
    if strlength(strtrim(s_changes)) > 0
        error("publish:UncommittedChanges", ...
            "%s has uncommitted changes or untracked files; commit or discard them first (%s):\n%s", s_name, s_root, s_changes);
    end
end


function s_out = run_git(s_dir, s_args)
    [r_status, s_out] = system(sprintf('git --no-pager -C %s %s', quote(s_dir), s_args));
    if r_status ~= 0
        error("publish:GitFailed", "git %s failed:\n%s", s_args, s_out);
    end
end


function s_quoted = quote(s_path)
    s_quoted = """" + string(s_path) + """";
end
