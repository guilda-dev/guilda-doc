function publish(opt)
% Update guilda/ to the tip of its branch, regenerate the figures, rebuild the class reference into _GUILDAdoc/ and commit them.
%
% >> publish                 % from the root of this repository
% >> publish(Pull=false)     % use guilda/ as it is (offline, or fetched in a terminal)
% >> publish(Figures=false)  % the reference only, without the figures of Home and About
% >> preview                 % then look at the result
%
% Steps (each prints a header):
%   1. The working tree of this repository is clean: no changes to tracked
%      files, no untracked files under _GUILDAdoc/ except local data
%      (database/User, database/manifest.json, database/callgraph_cache.mat).
%   2. guilda/ moves to the tip of its branch: the current branch, or, when
%      HEAD is detached (as after git submodule update), the branch of
%      .gitmodules (submodule.guilda.branch). The branch is fetched shallowly
%      and the local branch is set to the fetched commit. Skipped with
%      Pull=false, or when GUILDA_ROOT is set (that GUILDA is used as it is).
%      git never asks for a password or key passphrase here
%      (GIT_TERMINAL_PROMPT=0, ssh BatchMode): a remote that needs one fails
%      at once, and the message gives the command to run in a terminal.
%   3. Every figure script in scripts/figures (make_*.m) runs with its
%      defaults and writes into images/; the changed images/ are committed as
%      "docs: regenerate figures from guilda@<sha>". If a script fails,
%      publish stops with an error that names it and commits nothing; its
%      output stays in the working tree to inspect or discard. Skipped with
%      Figures=false.
%   4. scripts/publish_doc.m rebuilds the reference from that GUILDA and
%      replaces _GUILDAdoc/.
%   5. _GUILDAdoc/ and the guilda gitlink (and .gitmodules) are committed as
%      "docs: publish reference from guilda@<sha> (<branch>)". Nothing is
%      pushed; with no change, nothing is committed.
    arguments (Input)
        opt.Pull (1,1) logical = true     % Fetch guilda/ and move it to the tip of its branch; false to use it as it is.
        opt.Figures (1,1) logical = true  % Run the figure scripts in scripts/figures and commit images/; false to skip them.
    end
    s_site = string(fileparts(mfilename("fullpath")));
    addpath(fullfile(s_site, "scripts"));   % setup_guilda, publish_doc

    % No credential prompt can hang MATLAB: git and ssh fail instead of asking.
    sct_env = struct('GIT_TERMINAL_PROMPT', "0", 'GIT_SSH_COMMAND', "ssh -o BatchMode=yes -o ConnectTimeout=15", ...
        'GCM_INTERACTIVE', "never");
    sv_names = string(fieldnames(sct_env))';
    sv_old = arrayfun(@(s) string(getenv(s)), sv_names);
    bln_had = arrayfun(@isenv, sv_names);
    cleanup_env = onCleanup(@() restore_env(sv_names, sv_old, bln_had));
    for s_name = sv_names
        setenv(s_name, sct_env.(s_name));
    end

    fprintf("\n=== Publish the GUILDA reference into this site ===\n")
    fprintf("Site: %s (branch %s)\n", home_short(s_site), strtrim(run_git(s_site, "rev-parse --abbrev-ref HEAD")))

    % 1. Clean working tree
    step_header(1, "Check that this repository has no uncommitted changes")
    check_site_clean(s_site);

    % 2. guilda/
    step_header(2, "Update GUILDA (guilda/) to the tip of its branch")
    s_env_root = string(getenv("GUILDA_ROOT"));
    bln_submodule = strlength(s_env_root) == 0;
    if ~bln_submodule
        fprintf("  GUILDA_ROOT is set: publish uses that GUILDA as it is, guilda/ is neither pulled nor committed.\n")
        fprintf("  GUILDA_ROOT = %s\n", home_short(s_env_root))
    elseif ~opt.Pull
        fprintf("  Pull=false: guilda/ is used as it is.\n")
    else
        update_guilda(s_site);
    end
    if bln_submodule
        s_guilda = fullfile(s_site, "guilda");
    else
        s_guilda = s_env_root;
    end
    s_sha    = strtrim(run_git(s_guilda, "rev-parse --short HEAD"));
    s_branch = current_branch(s_guilda);
    if s_branch == ""
        s_branch = "detached";
    end
    fprintf("  GUILDA used: %s\n", commit_line(s_guilda, "HEAD"))

    % 3. Figures
    step_header(3, "Regenerate the figures of Home and About (scripts/figures/make_*.m)")
    if ~opt.Figures
        fprintf("  Figures=false: the figures are left as they are.\n")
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

    % 4. Build
    step_header(4, "Rebuild the class reference and copy it into _GUILDAdoc/ (scripts/publish_doc.m)")
    sct_doc = publish_doc();

    % 5. Commit
    sv_paths = "_GUILDAdoc";
    if bln_submodule
        sv_paths = [sv_paths, "guilda", ".gitmodules"];
        step_header(5, "Commit _GUILDAdoc/ and the guilda gitlink")
    else
        step_header(5, "Commit _GUILDAdoc/")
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


function update_guilda(s_site)
    % Fetch the branch of guilda/ shallowly and move the local branch to its tip.
    arguments (Input)
        s_site (1,1) string  % Root folder of this site.
    end
    s_guilda = fullfile(s_site, "guilda");
    if ~isfolder(fullfile(s_guilda, ".git")) && ~isfile(fullfile(s_guilda, ".git"))
        error("publish:NoSubmodule", ...
            "guilda/ is not checked out. In a terminal at the root of this repository run:\n" + ...
            "  git submodule update --init --depth 1 guilda");
    end
    s_dirty = strtrim(run_git(s_guilda, "status --porcelain"));
    if s_dirty ~= ""
        error("publish:GuildaChanged", ...
            "guilda/ has local changes; publish does not move it. Commit them elsewhere or discard them:\n%s", s_dirty);
    end

    s_branch = current_branch(s_guilda);
    if s_branch == ""
        s_branch = strtrim(run_git(s_site, "config -f .gitmodules --default """" submodule.guilda.branch"));
        if s_branch == ""
            error("publish:NoBranch", ...
                "guilda/ is on a detached HEAD and .gitmodules names no branch (submodule.guilda.branch).");
        end
        fprintf("  HEAD of guilda/ is detached; branch from .gitmodules: %s\n", s_branch)
    else
        fprintf("  guilda/ is on branch %s\n", s_branch)
    end
    s_remote = "origin";
    s_url = strtrim(run_git(s_guilda, "remote get-url " + s_remote));
    s_fetch_url = strtrim(run_git(s_guilda, "ls-remote --get-url " + s_remote));   % after url.*.insteadOf
    fprintf("  Remote %s: %s\n", s_remote, s_url)
    report_insteadof(s_guilda, s_url, s_fetch_url);

    s_old = strtrim(run_git(s_guilda, "rev-parse HEAD"));
    s_ref = sprintf("+refs/heads/%s:refs/remotes/%s/%s", s_branch, s_remote, s_branch);
    s_args = sprintf("fetch --depth 1 --no-tags %s %s", s_remote, s_ref);
    fprintf("  Fetching %s/%s from %s\n", s_remote, s_branch, s_fetch_url)
    fprintf("  (no password prompt here: if it needs a login or a key passphrase, run the command shown on failure in a terminal)\n")
    t_start = tic;
    [r_status, s_out] = system(sprintf('git --no-pager -C "%s" %s', s_guilda, s_args));
    if r_status ~= 0
        fprintf(2, "  Fetch failed after %.1f s. git said:\n%s\n", toc(t_start), indent(s_out));
        fprintf(2, "  Fetch it in a terminal at the root of this repository (git may ask for the passphrase there):\n");
        fprintf(2, "    git -C guilda fetch --depth 1 --no-tags %s %s\n", s_remote, s_ref);
        fprintf(2, "    git -C guilda checkout -q -B %s %s/%s\n", s_branch, s_remote, s_branch);
        fprintf(2, "  then publish without pulling:\n    >> publish(Pull=false)\n");
        error("publish:FetchFailed", "Fetching %s/%s of guilda/ failed (see above).", s_remote, s_branch);
    end
    fprintf("  Fetched in %.1f s\n", toc(t_start))
    s_new = strtrim(run_git(s_guilda, sprintf("rev-parse %s/%s", s_remote, s_branch)));
    % Shallow history: no merge base is needed, the local branch is set to the fetched commit.
    run_git(s_guilda, sprintf("checkout -q -B %s %s", s_branch, s_new));
    if s_old == s_new
        fprintf("  Already up to date: %s\n", commit_line(s_guilda, s_new))
    else
        fprintf("  %s\n    -> %s\n", commit_line(s_guilda, s_old), commit_line(s_guilda, s_new))
    end
end


function report_insteadof(s_guilda, s_url, s_fetch_url)
    % Say whether url.*.insteadOf in the git config rewrites the remote URL (e.g. https to ssh).
    arguments (Input)
        s_guilda (1,1) string     % guilda/ folder.
        s_url (1,1) string        % URL of the remote as configured.
        s_fetch_url (1,1) string  % URL git uses after insteadOf.
    end
    [~, s_rules] = system(sprintf('git --no-pager -C "%s" config --show-origin --get-regexp "^url\\..*\\.insteadof$"', s_guilda));
    s_rules = strtrim(string(s_rules));
    if s_rules == ""
        fprintf("  git config: no url.*.insteadOf rules; the URL is used as it is.\n")
        return
    end
    fprintf("  git config has url.*.insteadOf rules:\n%s\n", indent(s_rules))
    if s_fetch_url ~= s_url
        fprintf("  They rewrite %s to %s.\n", s_url, s_fetch_url)
        if startsWith(s_fetch_url, ["git@", "ssh://"])
            fprintf("  That is ssh, which may need a key passphrase; the submodule URL itself is https and needs no key.\n")
        end
    else
        fprintf("  None of them applies to %s.\n", s_url)
    end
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


function s_branch = current_branch(s_repo)
    % Current branch of s_repo; "" on a detached HEAD.
    arguments (Input)
        s_repo (1,1) string  % Repository folder.
    end
    arguments (Output)
        s_branch (1,1) string  % Branch name, or "".
    end
    [r_status, s_out] = system(sprintf('git --no-pager -C "%s" symbolic-ref -q --short HEAD', s_repo));
    s_branch = "";
    if r_status == 0
        s_branch = strtrim(string(s_out));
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
    fprintf("\n==> [%d/5] %s\n", i_step, s_title)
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


function restore_env(sv_names, sv_old, bln_had)
    % Put the environment variables back as they were before publish.
    arguments (Input)
        sv_names (1,:) string  % Variable names.
        sv_old (1,:) string    % Their old values.
        bln_had (1,:) logical  % Whether each was set.
    end
    for i_name = 1:numel(sv_names)
        if bln_had(i_name)
            setenv(sv_names(i_name), sv_old(i_name));
        else
            unsetenv(sv_names(i_name));
        end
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
