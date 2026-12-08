function preview()
% Open index.html of this site in the system web browser.
%
% >> preview     % from the root of this repository, e.g. after publish
%
% Prints the file it opens. On macOS, when web(..., "-browser") fails, the
% file is opened with the command open.
    s_file = fullfile(string(fileparts(mfilename("fullpath"))), "index.html");
    if ~isfile(s_file)
        error("preview:NotFound", "index.html is not found: %s", s_file);
    end
    fprintf("Opening %s\n", s_file)
    try
        r_status = web(char(s_file), "-browser");
    catch ME
        r_status = 1;
        fprintf("web failed: %s\n", ME.message)
    end
    if r_status ~= 0 && ismac
        [r_status, s_out] = system(sprintf('open "%s"', s_file));
        if r_status ~= 0
            error("preview:OpenFailed", "open %s failed: %s", s_file, s_out);
        end
    elseif r_status ~= 0
        error("preview:OpenFailed", "The system web browser could not open %s.", s_file);
    end
end
