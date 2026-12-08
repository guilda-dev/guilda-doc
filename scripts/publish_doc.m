function sct_result = publish_doc()
% Rebuild the GUILDA class reference and copy it, with the For Developer pages and the update log, into this site.
%
% >> publish                              % usual way: pull guilda/, run this, commit (repository root)
% >> addpath("scripts"); publish_doc      % only rebuild and copy; nothing is committed
%
% The class reference, the For Developer pages and the update log change
% with the GUILDA code, so their sources stay in GUILDA (_GUILDAdoc). This
% function takes them from the GUILDA that setup_guilda finds (GUILDA_ROOT,
% else the submodule guilda/) and writes them into the folder _GUILDAdoc/ of
% this site, which the tabs Reference, For Developer and Update log of
% index.html open. Steps:
%   1. Checks: git is available and the GUILDA source has no uncommitted
%      changes and no untracked files under _GUILDAdoc (publish checks this
%      repository).
%   2. Rebuilds the class reference from the GUILDA source, without user
%      classes, into the GUILDA folder _GUILDAdoc/database (generated files
%      that GUILDA does not track).
%   3. Replaces _GUILDAdoc/ of this site with a copy of the GUILDA _GUILDAdoc.
%      Local data of this site (database/User, database/manifest.json,
%      database/callgraph_cache.mat) stays and is never published.
%   4. Points the header tabs Home, About, Getting Started and Tutorial of
%      the top-level pages to ../index.html (this site, also from file://)
%      and removes external-link marks (the tab-ext span and CSS, the ↗ of
%      a.tab-link::after).
% It does not commit; publish does.
% The builders in scripts/private (export_class_database, find_doc_classes,
% collect_call_graph) started as copies of those in GUILDA @GUILDA/private,
% which GUILDA.doc uses; here they print a longer log. Take over changes of
% the database format from GUILDA.
    arguments (Output)
        sct_result (1,1) struct  % Guilda (GUILDA root as shown), Folders and Counts (files written per folder of _GUILDAdoc/).
    end
    s_site = string(fileparts(fileparts(mfilename("fullpath"))));   % scripts -> site root
    addpath(fullfile(s_site, "scripts"));   % setup_guilda
    s_guilda = setup_guilda();
    s_guilda_shown = shown_path(s_guilda, s_site);
    fprintf("  GUILDA root: %s\n", s_guilda_shown)
    fprintf("  Paths in the build log are relative to the GUILDA root; the copy step names this site's folders.\n")

    % 1. Checks (no side effects before all of them pass)
    check_git();
    check_clean(s_guilda, "The GUILDA source");

    % 2. Rebuild the class reference (without user classes)
    sct_summary = export_class_database(find_doc_classes("user", false), "strict", false, "full", true);
    if sct_summary.ErrorCount > 0
        error("publish_doc:ExportErrors", ...
            "The class reference has errors (the 'error:' lines above); fix them in GUILDA before publishing.");
    end

    % 3. Replace the contents of _GUILDAdoc/
    [sv_folder, rv_count] = write_site(s_guilda, s_site, s_guilda_shown);
    keep_published_index(s_site);

    % 4. Header links of the top-level pages
    localize_links(fullfile(s_site, "_GUILDAdoc"));

    sct_result = struct('Guilda', s_guilda_shown, 'Folders', sv_folder, 'Counts', rv_count);
end


function check_git()
    % Stop when git is not on the system path.
    [r_status, ~] = system('git --version');
    if r_status ~= 0
        error("publish_doc:NoGit", "git is not found. Install git and make it available on the system path.");
    end
end


function check_clean(s_root, s_name)
    % Stop when s_root has uncommitted changes or untracked files under _GUILDAdoc.
    arguments (Input)
        s_root (1,1) string  % Root folder of the repository.
        s_name (1,1) string  % Name of the repository in the messages.
    end
    [r_status, s_out] = system(sprintf('git --no-pager -C %s rev-parse --is-inside-work-tree', quote(s_root)));
    if r_status ~= 0 || ~strcmp(strtrim(s_out), 'true')
        error("publish_doc:NoRepository", "%s is not a git repository: %s", s_name, s_root);
    end
    % Submodules (the doc site, slides and verification in GUILDA) are other repositories.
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


function [sv_folder, rv_count] = write_site(s_guilda, s_site, s_guilda_shown)
    % Replace _GUILDAdoc/ of the site with the GUILDA _GUILDAdoc, keeping the site's local data.
    arguments (Input)
        s_guilda (1,1) string        % GUILDA root folder.
        s_site (1,1) string          % Root folder of this site.
        s_guilda_shown (1,1) string  % GUILDA root as shown in the log.
    end
    arguments (Output)
        sv_folder (1,:) string  % Top-level folders of _GUILDAdoc/ ("(top)" for its own files).
        rv_count (1,:) double   % Number of files written into each of them.
    end
    s_source = fullfile(s_guilda, "_GUILDAdoc");
    s_target = fullfile(s_site, "_GUILDAdoc");
    fprintf("\n  -- Copy: GUILDA's _GUILDAdoc pages into this site --\n")
    fprintf("  Reads %s/_GUILDAdoc; replaces _GUILDAdoc/ of this site.\n", s_guilda_shown)

    % Local export data: user classes, the incremental-export manifest and the call-graph cache.
    sv_local = ["database/User", "database/manifest.json", "database/callgraph_cache.mat"];
    s_keep = string(tempname);
    mkdir(s_keep);
    % Also on an error: the site's local data goes back before the temporary folder is removed.
    cleanup_keep = onCleanup(@() restore_local(s_keep, s_target, sv_local, true));
    for s_rel = sv_local
        s_path = fullfile(s_target, s_rel);
        if isfolder(s_path) || isfile(s_path)
            movefile(s_path, fullfile(s_keep, replace(s_rel, "/", "_")));
        end
    end
    if isfolder(s_target)
        rmdir(s_target, 's');
    end
    [bln_ok, s_msg] = copyfile(s_source, s_target);
    if ~bln_ok
        error("publish_doc:CopyFailed", "Copying %s failed: %s", s_source, s_msg);
    end
    sv_left = strings(1, 0);
    for s_rel = sv_local
        s_path = fullfile(s_target, s_rel);
        if isfolder(s_path)
            rmdir(s_path, 's');
            sv_left(end+1) = s_rel; %#ok<AGROW>
        elseif isfile(s_path)
            delete(s_path);
            sv_left(end+1) = s_rel; %#ok<AGROW>
        end
    end

    % OS files (the .gitignore of this site lists them as well).
    for s_pattern = ["**/.DS_Store", "**/._*", "**/Thumbs.db", "**/ehthumbs.db", "**/Desktop.ini", "**/*.asv"]
        sct_junk = dir(fullfile(s_target, s_pattern));
        sct_junk = sct_junk(~[sct_junk.isdir]);
        arrayfun(@(s) delete(fullfile(s.folder, s.name)), sct_junk);
    end

    % Files written, per top-level folder.
    sct_files = dir(fullfile(s_target, "**", "*"));
    sct_files = sct_files(~[sct_files.isdir]);
    sv_rel = strings(1, numel(sct_files));
    for i_file = 1:numel(sct_files)
        sv_rel(i_file) = replace(extractAfter(string(fullfile(sct_files(i_file).folder, sct_files(i_file).name)), ...
            strlength(s_target) + 1), filesep, "/");
    end
    sv_top = extractBefore(sv_rel + "/", "/");
    bln_root = ~contains(sv_rel, "/");
    sv_top(bln_root) = "(top)";
    sv_folder = unique(sv_top, "stable");
    sv_folder = ["(top)", sort(setdiff(sv_folder, "(top)"))];
    sv_folder = sv_folder(ismember(sv_folder, sv_top));
    rv_count = arrayfun(@(s) sum(sv_top == s), sv_folder);
    for i_folder = 1:numel(sv_folder)
        if sv_folder(i_folder) == "(top)"
            fprintf("    _GUILDAdoc/            %4d files  %s\n", rv_count(i_folder), strjoin(sort(sv_rel(bln_root)), " "))
        else
            fprintf("    _GUILDAdoc/%-12s%4d files\n", sv_folder(i_folder) + "/", rv_count(i_folder))
        end
    end
    fprintf("  Wrote %d files into _GUILDAdoc/.\n", numel(sv_rel))
    if ~isempty(sv_left)
        fprintf("  Not copied (local data of GUILDA): %s\n", strjoin(sv_left, ", "))
    end

    sv_kept = restore_local(s_keep, s_target, sv_local, false);
    if ~isempty(sv_kept)
        fprintf("  Kept (local data of this site, not published): %s\n", strjoin(sv_kept, ", "))
    end
end


function sv_kept = restore_local(s_keep, s_target, sv_local, bln_remove)
    % Move the site's local data saved in s_keep back into _GUILDAdoc/.
    arguments (Input)
        s_keep (1,1) string        % Temporary folder that holds the saved local data.
        s_target (1,1) string      % The _GUILDAdoc folder of this site.
        sv_local (1,:) string      % Local data paths relative to _GUILDAdoc.
        bln_remove (1,1) logical   % Remove s_keep afterwards.
    end
    arguments (Output)
        sv_kept (1,:) string  % Paths put back, relative to the site root.
    end
    sv_kept = strings(1, 0);
    for s_rel = sv_local
        s_saved = fullfile(s_keep, replace(s_rel, "/", "_"));
        if isfolder(s_saved) || isfile(s_saved)
            s_dest = fullfile(s_target, s_rel);
            if ~isfolder(fileparts(s_dest))
                mkdir(fileparts(s_dest));
            end
            movefile(s_saved, s_dest);
            sv_kept(end+1) = "_GUILDAdoc/" + s_rel; %#ok<AGROW>
        end
    end
    if bln_remove && isfolder(s_keep)
        rmdir(s_keep, 's');
    end
end


function keep_published_index(s_site)
    % Keep the committed class index when it differs only in line endings,
    % so an unchanged reference makes no commit.
    arguments (Input)
        s_site (1,1) string  % Root folder of this site.
    end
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


function localize_links(s_target)
    % Header tabs of the top-level pages to ../index.html; no external-link marks.
    arguments (Input)
        s_target (1,1) string  % The _GUILDAdoc folder of this site.
    end
    fprintf("\n  -- Header links: Home, About, Getting Started, Tutorial stay in this site --\n")
    % The site's own URL (guilda-doc, or the preview guilda-doc-preview) before #, ? or ${...}.
    s_site_url = 'https://guilda-dev\.github\.io/guilda-doc(-preview)?/(?=[#?$])';
    cell_marks = { ...
        '<span class="tab-ext"[^>]*>[^<]*</span>', ...                    % ↗ after the tab name
        '(?m)^[^\n]*\.tab-ext\>[^\n]*\r?\n', ...                           % its CSS
        '(?m)^[^\n]*::after\s*\{[^}\n]*(\\2197|↗)[^}\n]*\}[^\n]*\r?\n'};   % a.tab-link::after { content: " \2197" }
    sct_pages = dir(fullfile(s_target, "*.html"));
    for i_page = 1:numel(sct_pages)
        s_file = fullfile(s_target, sct_pages(i_page).name);
        s_text = fileread(s_file, 'Encoding', 'UTF-8');
        n_links = numel(regexp(s_text, s_site_url, 'start'));
        s_new = regexprep(s_text, s_site_url, '../index.html');
        n_marks = 0;
        for i_mark = 1:numel(cell_marks)
            n_marks = n_marks + numel(regexp(s_new, cell_marks{i_mark}, 'start'));
            s_new = regexprep(s_new, cell_marks{i_mark}, '');
        end
        s_new = regexprep(s_new, '/\* Header links to the other site[^*]*\*/', ...
            '/* Header links to the pages of this site outside _GUILDAdoc (Home, About, Getting Started, Tutorial) */');
        if strcmp(s_new, s_text)
            continue
        end
        file_id = fopen(s_file, 'w', 'n', 'UTF-8');
        fprintf(file_id, '%s', s_new);
        fclose(file_id);
        fprintf("  _GUILDAdoc/%-16s %d link(s) -> ../index.html, %d external-link mark(s) removed\n", ...
            sct_pages(i_page).name, n_links, n_marks)
    end

    % What still points to guilda-dev.github.io: links in the text of the pages.
    sct_all = dir(fullfile(s_target, "**", "*.*"));
    sct_all = sct_all(~[sct_all.isdir] & endsWith({sct_all.name}, [".html", ".js", ".css"]));
    bln_any = false;
    for i_file = 1:numel(sct_all)
        s_text = fileread(fullfile(sct_all(i_file).folder, sct_all(i_file).name), 'Encoding', 'UTF-8');
        cell_url = unique(regexp(s_text, 'https://guilda-dev\.github\.io/[^"''<>\s]*', 'match'));
        if isempty(cell_url)
            continue
        end
        if ~bln_any
            fprintf("  Left as they are (links in the text to the public sites, not header tabs):\n")
            bln_any = true;
        end
        s_rel = replace(extractAfter(string(fullfile(sct_all(i_file).folder, sct_all(i_file).name)), ...
            strlength(s_target) + 1), filesep, "/");
        fprintf("    _GUILDAdoc/%s: %s\n", s_rel, strjoin(string(cell_url), ", "))
    end
end


function s_shown = shown_path(s_path, s_site)
    % A path for the log: relative to this site inside it, else with ~ for the home folder.
    arguments (Input)
        s_path (1,1) string  % Absolute path.
        s_site (1,1) string  % Root folder of this site.
    end
    arguments (Output)
        s_shown (1,1) string  % Path to print.
    end
    s_site = string(char(java.io.File(char(s_site)).getCanonicalPath()));
    s_home = string(char(java.lang.System.getProperty('user.home')));
    if startsWith(s_path, s_site + filesep)
        s_shown = replace(extractAfter(s_path, strlength(s_site) + 1), filesep, "/");
    elseif strlength(s_home) > 0 && startsWith(s_path, s_home + filesep)
        s_shown = "~" + extractAfter(s_path, strlength(s_home));
    else
        s_shown = s_path;
    end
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
    [r_status, s_out] = system(sprintf('git --no-pager -C %s %s', quote(s_dir), s_args));
    if r_status ~= 0
        error("publish_doc:GitFailed", "git %s failed:\n%s", s_args, s_out);
    end
end


function s_quoted = quote(s_path)
    % s_path in double quotes, for the shell.
    arguments (Input)
        s_path (1,1) string  % Path to quote.
    end
    arguments (Output)
        s_quoted (1,1) string  % Quoted path.
    end
    s_quoted = """" + string(s_path) + """";
end
