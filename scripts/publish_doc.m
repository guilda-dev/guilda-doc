function publish_doc()
% Rebuild the GUILDA class reference and copy it, with the For Developer pages and the update log, into this site.
%
% >> run scripts/publish_doc.m   % or, with scripts/ as the current folder: >> publish_doc
%
% The class reference, the For Developer pages and the update log change
% with the GUILDA code, so their sources stay in GUILDA (_GUILDAdoc). This
% script takes them from the GUILDA that setup_guilda finds (GUILDA_ROOT,
% else the submodule guilda/) and writes them into the folder _GUILDAdoc/ of
% this site, which the tabs Reference, For Developer and Update log of
% index.html open. Steps:
%   1. Checks: git is available, this repository and the GUILDA source have
%      no uncommitted changes (submodules are not checked), and neither has
%      untracked files under _GUILDAdoc.
%   2. Rebuilds the class reference from the GUILDA source, without user
%      classes, into the GUILDA folder _GUILDAdoc/database (generated files
%      that GUILDA does not track).
%   3. Replaces _GUILDAdoc/ of this site with a copy of the GUILDA _GUILDAdoc.
%   4. Commits _GUILDAdoc/ to the current branch of this repository as
%      "docs: publish reference from guilda@<sha>". It never pushes.
% User classes (database/User), database/manifest.json and
% database/callgraph_cache.mat are local data and are never published.
% The builders in scripts/private (export_class_database, find_doc_classes,
% collect_call_graph) are copies of those in GUILDA @GUILDA/private, which
% GUILDA.doc uses; keep them in step with GUILDA.
    s_site = string(fileparts(fileparts(mfilename("fullpath"))));   % scripts -> site root
    addpath(fullfile(s_site, "scripts"));   % setup_guilda
    s_guilda = setup_guilda();

    fprintf('\n === Publish Documentation === \n')

    % 1. Checks (no side effects before all of them pass)
    check_git();
    s_branch = strtrim(run_git(s_site, 'rev-parse --abbrev-ref HEAD'));
    check_clean(s_site, "This repository");
    check_clean(s_guilda, "The GUILDA source");
    s_sha = strtrim(run_git(s_guilda, 'rev-parse --short HEAD'));
    fprintf('  Source : guilda@%s (%s)\n', s_sha, s_guilda)
    fprintf('  Target : %s (branch %s)\n', fullfile(s_site, '_GUILDAdoc'), s_branch)

    % 2. Rebuild the class reference (without user classes)
    fprintf('  Rebuilding the class reference ...\n')
    sct_summary = export_class_database(find_doc_classes("user", false), "strict", false, "full", true);
    if sct_summary.ErrorCount > 0
        error("publish_doc:ExportErrors", ...
            "The class reference has %d error(s); fix them in GUILDA before publishing.", sct_summary.ErrorCount);
    end

    % 3. Replace the contents of _GUILDAdoc/
    fprintf('  Writing _GUILDAdoc ...\n')
    write_site(s_guilda, s_site);
    keep_published_index(s_site);

    % 4. Commit
    fprintf('  Committing ...\n')
    run_git(s_site, 'add -A -- _GUILDAdoc');
    s_changes = run_git(s_site, 'status --porcelain -- _GUILDAdoc');
    if strlength(strtrim(s_changes)) == 0
        fprintf('  No changes: _GUILDAdoc already matches guilda@%s.\n\n', s_sha)
        return
    end
    s_message = sprintf('docs: publish reference from guilda@%s', s_sha);
    run_git(s_site, sprintf('commit -q -m "%s" -- _GUILDAdoc', s_message));
    fprintf('  Committed to %s : %s\n', s_branch, s_message)
    fprintf('  Review the commit, then push the branch from a terminal.\n\n')
end


function check_git()
    [r_status, ~] = system('git --version');
    if r_status ~= 0
        error("publish_doc:NoGit", "git is not found. Install git and make it available on the system path.");
    end
end


function check_clean(s_root, s_name)
    [r_status, s_out] = system(sprintf('git --no-pager -C %s rev-parse --is-inside-work-tree', quote(s_root)));
    if r_status ~= 0 || ~strcmp(strtrim(s_out), 'true')
        error("publish_doc:NoRepository", "%s is not a git repository: %s", s_name, s_root);
    end
    % Submodules (guilda/ here; the doc site, slides and verification in GUILDA) are other repositories.
    s_tracked = run_git(s_root, 'status --porcelain --untracked-files=no --ignore-submodules=all');
    if strlength(strtrim(s_tracked)) > 0
        error("publish_doc:UncommittedChanges", ...
            "%s has uncommitted changes; commit or discard them first (%s):\n%s", s_name, s_root, s_tracked);
    end
    s_untracked = run_git(s_root, 'status --porcelain --untracked-files=all -- _GUILDAdoc');
    if strlength(strtrim(s_untracked)) > 0
        error("publish_doc:UntrackedDocFiles", ...
            "%s has untracked files under _GUILDAdoc; add or delete them first (%s):\n%s", s_name, s_root, s_untracked);
    end
end


function write_site(s_guilda, s_site)
    s_target = fullfile(s_site, '_GUILDAdoc');
    if isfolder(s_target)
        rmdir(s_target, 's');
    end
    [bln_ok, s_msg] = copyfile(fullfile(s_guilda, '_GUILDAdoc'), s_target);
    if ~bln_ok
        error("publish_doc:CopyFailed", "Copying %s failed: %s", fullfile(s_guilda, '_GUILDAdoc'), s_msg);
    end

    % Local export data: user classes, the incremental-export manifest and the call-graph cache.
    s_db = fullfile(s_target, 'database');
    if isfolder(fullfile(s_db, 'User'))
        rmdir(fullfile(s_db, 'User'), 's');
    end
    for s_file = ["manifest.json", "callgraph_cache.mat"]
        if isfile(fullfile(s_db, s_file))
            delete(fullfile(s_db, s_file));
        end
    end

    % OS files (the .gitignore of this site lists them as well).
    for s_pattern = ["**/.DS_Store", "**/._*", "**/Thumbs.db", "**/ehthumbs.db", "**/Desktop.ini", "**/*.asv"]
        sct_junk = dir(fullfile(s_target, s_pattern));
        sct_junk = sct_junk(~[sct_junk.isdir]);
        arrayfun(@(s) delete(fullfile(s.folder, s.name)), sct_junk);
    end
end


function keep_published_index(s_site)
    % Keep the committed class index when it differs only in line endings,
    % so an unchanged reference makes no commit.
    s_path = '_GUILDAdoc/database/list_Classes.js';
    [r_status, s_old] = system(sprintf('git --no-pager -C %s show HEAD:%s', quote(s_site), s_path));
    if r_status ~= 0
        return
    end
    s_new = fileread(fullfile(s_site, s_path), 'Encoding', 'UTF-8');
    if strcmp(strrep(strtrim(s_old), char(13), ''), strrep(strtrim(s_new), char(13), ''))
        run_git(s_site, sprintf('checkout HEAD -- %s', s_path));
    end
end


function s_out = run_git(s_dir, s_args)
    [r_status, s_out] = system(sprintf('git --no-pager -C %s %s', quote(s_dir), s_args));
    if r_status ~= 0
        error("publish_doc:GitFailed", "git %s failed:\n%s", s_args, s_out);
    end
end


function s_quoted = quote(s_path)
    s_quoted = """" + string(s_path) + """";
end
