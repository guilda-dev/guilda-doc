function make_about_carousel(opt)
% Make the media of the carousel "可視化の特長" in the About tab of the docs site.
%
% Every item is drawn by a plot_* method of GUILDA and its graph object (GraphBase). The code
% of each item (sv_code below, the "code" of images/about/carousel/manifest.md and of the
% page) is written to a script file in a new temporary folder, which is made the current
% folder, and run as it is in the base workspace (run), so that the code shown makes the
% media and nothing else is added to the figures:
%
%   01-opf-lmp.png               (still) ResultOPF.plot_lmp: LMP of IEEE 14-bus with a
%                                congested branch (AC OPF); the figure of the code
%   02-single-line-diagram.png   (still) ResultPF.plot_single_line_diagram of IEEE 14-bus:
%                                the file ieee14.png that the code exports
%   10-time-response.png         (still) ResultODE.plot_trajectory of omega after a fault at
%                                bus B008 of IEEE 14-bus, the fault shaded (Event=true)
%   03-fault-diagram.mp4         (animation) ResultODE.plot_diagram of the fault at bus B008:
%                                the file fault.mp4 that G.export_video of the code writes
%   04-spring-model-3d.mp4       (animation) ResultODE.plot_spring_model(Dimension=3) of
%                                IEEE 9-bus after a fault at bus B007: the file swing.mp4
%   05-cpf-steps.mp4             (animation) ResultCPF.plot_diagram of the continuation power
%                                flow of IEEE 14-bus with the PV curves: the file cpf.mp4
%   06-explore-click.mp4         (interactive) the playback bar is dragged and buses are
%                                clicked: the ElementClickedFcn of the code selects the bus in
%                                the diagram and its line in the |V| chart
%   07-control-panel.mp4         (interactive) G.show_controls(): settings changed in the
%                                panel and by commands in the Command Window
%   08-eigen-participation.mp4   (interactive) ResultLIN.plot_participation of IEEE 68-bus:
%                                eigenvalues clicked on the map, then a bus for its table
%   09-app-gui.mp4               (interactive) GUILDA.launch_gui on IEEE 14-bus: a load
%                                clicked and its P edited in the model GUI, the power flow
%                                run, and Analyze result opens the result window
%
% The animations are the videos that export_video of the code writes, only re-encoded for the
% site (H.264, yuv420p, faststart, at most 1280 px wide, under 4 MB); the poster PNG is one
% of their frames. The interactive items are recorded frame by frame (getframe) and drawn as
% windows on a gray desktop: each window with a title bar (its Name, or "Figure n"), a border
% and a shadow. The pointer and the blue click rings are drawn onto the frames to show where
% the script clicked; a click calls the callback of the clicked object as a mouse click
% does. In 07 the Command Window is a window drawn by the script; the lines typed there are
% run as they are (evalc in the base workspace) and their output is shown. In 09 the window
% of the app is sized to 1360 x 680 px (its default is 1440 x 860), as a user sizes a window,
% and the result window that Analyze result opens is drawn over the app.
%
% Run with R2026a and ffmpeg installed (matlab -batch works):
%   addpath("scripts/figures"); make_about_carousel();
%   make_about_carousel(Item="cpf", OutDir="/tmp/carousel");   % one item only
% With MWLOCALE_LCDATA_PATH as in make_about_analysis, the text of MATLAB is in English.
    arguments (Input)
        opt.OutDir (1,1) string = ""     % Output folder; "" for images/about/carousel.
        opt.Item (1,:) string {mustBeMember(opt.Item, ["lmp", "single-line", "trajectory", "fault-diagram", "spring-3d", "cpf", "explore", "controls", "participation", "gui"])} ...
            = ["lmp", "single-line", "trajectory", "fault-diagram", "spring-3d", "cpf", "explore", "controls", "participation", "gui"]  % Items to make.
    end
    s_root = fileparts(fileparts(fileparts(mfilename("fullpath"))));   % scripts/figures -> scripts -> site root
    addpath(fullfile(s_root, "scripts"));   % setup_guilda
    setup_guilda();
    s_out = opt.OutDir;
    if s_out == ""
        s_out = fullfile(s_root, "images", "about", "carousel");
    end
    if ~isfolder(s_out)
        mkdir(s_out);
    end
    s_out = string(char(java.io.File(char(s_out)).getCanonicalPath()));
    s_back = string(pwd);
    c_back = onCleanup(@() cd(s_back));
    sct_warn = warning("off", "MATLAB:print:ContentTypeImageSuggested");
    c_warn = onCleanup(@() warning(sct_warn));
    for s_item = opt.Item
        fprintf("== %s\n", s_item);
        sv_code = item_code(s_item);
        s_work = string(tempname);
        mkdir(s_work);
        cd(s_work);
        switch s_item
            case "lmp"
                run_code(sv_code);
                write_still(base_figure(), fullfile(s_out, "01-opf-lmp"));
            case "single-line"
                run_code(sv_code);
                write_png(imread(fullfile(s_work, "ieee14.png")), fullfile(s_out, "02-single-line-diagram"));
            case "trajectory"
                run_code(sv_code);
                write_still(base_figure(), fullfile(s_out, "10-time-response"));
            case "fault-diagram"
                run_code(sv_code);
                write_video(fullfile(s_work, "fault.mp4"), fullfile(s_out, "03-fault-diagram"), 2.55);
            case "spring-3d"
                run_code(sv_code);
                write_video(fullfile(s_work, "swing.mp4"), fullfile(s_out, "04-spring-model-3d"), 1.6);
            case "cpf"
                run_code(sv_code);
                n_nose = evalin("base", "res.r_noseStep");
                write_video(fullfile(s_work, "cpf.mp4"), fullfile(s_out, "05-cpf-steps"), (n_nose - 1)/3/20);
            case "explore"
                run_code(sv_code);
                make_explore(fullfile(s_out, "06-explore-click"));
            case "controls"
                run_code(sv_code(1:5));
                make_controls(fullfile(s_out, "07-control-panel"), sv_code(6:end));
            case "participation"
                run_code(sv_code);
                make_participation(fullfile(s_out, "08-eigen-participation"));
            case "gui"
                run_code(sv_code(1:2));
                make_gui(fullfile(s_out, "09-app-gui"), sv_code(4:end));
        end
        close all force
        delete(findall(groot, "Type", "figure"));
        evalin("base", "clear");
        cd(s_back);
        rmdir(s_work, "s");
    end
end


%% The code of the items (as on the page)

function sv = item_code(s_item)
% The lines of the code of an item, as the page and the manifest show them.
    switch s_item
        case "lmp"
            sv = [ ...
                "net = network.IEEE14bus();"
                "net.a_Branch{1}.tab_parameter.operation.Pmax = 1;"
                "res = net.calculate_optimal_powerflow(Method=""AC OPF"");"
                "G = res.plot_lmp(LabelMode=""bus"");"];
        case "single-line"
            sv = [ ...
                "net = network.IEEE14bus();"
                "res = net.calculate_powerflow();"
                "G = res.plot_single_line_diagram();"
                "exportgraphics(G.ax, ""ieee14.png"", Resolution=300);"];
        case "trajectory"
            sv = [ ...
                "net = network.IEEE14bus();"
                "sc = net.add_scenario(""fault"", Time=[0, 10]);"
                "sc.add_fault(""B008"", [1, 1.05]);"
                "res = net.simulate(""fault"");"
                "G = res.plot_trajectory(Quantity=""omega"", Event=true);   % the fault shaded"];
        case "fault-diagram"
            sv = [ ...
                "net = network.IEEE14bus();"
                "sc = net.add_scenario(""fault"", Time=[0, 3]);"
                "sc.add_fault(""B008"", [1, 1.05]);"
                "res = net.simulate(""fault"");"
                "fig = figure(Position=[100 100 1120 560]);"
                "[G, G_chart] = res.plot_diagram(Parent=fig);"
                "G.export_video(""fault.mp4"", TimeStep=0.02);   % 0.02 s a frame: 2.5 times slower"];
        case "spring-3d"
            sv = [ ...
                "net = network.IEEE9bus();"
                "sc = net.add_scenario(""fault"", Time=[0, 5]);"
                "sc.add_fault(""B007"", [1, 1.05]);"
                "res = net.simulate(""fault"");"
                "fig = figure(Position=[100 100 1120 560]);"
                "[G, G_chart] = res.plot_spring_model(Dimension=3, Parent=fig);"
                "G.export_video(""swing.mp4"");"];
        case "cpf"
            sv = [ ...
                "net = network.IEEE14bus();"
                "net.initialize();"
                "res = net.calculate_continuation_powerflow(LoadBus=[""B009"", ""B014""]);"
                "fig = figure(Position=[100 100 1120 560]);"
                "[G, G_pv] = res.plot_diagram(Parent=fig);   % the PV curves are linked"
                "G.export_video(""cpf.mp4"", TimeStep=3);     % every third step"];
        case "explore"
            sv = [ ...
                "% explore_fault.m (a script: it ends with a local function)"
                "net = network.IEEE14bus();"
                "sc = net.add_scenario(""fault"", Time=[0, 5]);"
                "sc.add_fault(""B008"", [1, 1.05]);"
                "res = net.simulate(""fault"");"
                "fig = figure(Position=[100 100 1120 560]);"
                "[G, G_chart] = res.plot_diagram(Parent=fig);"
                "G.ElementClickedFcn = @(G, d) select_bus(G, G_chart, d);"
                ""
                "function select_bus(G, G_chart, d)"
                "    if d.Kind == ""bus"""
                "        G.clear_selection();       G.select(d.Tag);"
                "        G_chart.clear_selection(); G_chart.select(d.Tag);"
                "    end"
                "end"];
        case "controls"
            sv = [ ...
                "net = network.IEEE39Bus();"
                "res = net.calculate_powerflow();"
                "fig = figure(Position=[100 100 1120 560]);"
                "G = res.plot_diagram(Parent=fig);"
                "G.show_controls();"
                "G.ColorMode = ""P"";          % or Color in the panel"
                "G.BusColorMode = ""V"";       % or Bus color in the panel"
                "G.MarkerSizeMode = ""S"";"
                "G.Dimension = ""3D"";         % or Drawing in the panel"
                "G.BusHeightMode = ""V"";      % or Bus height in the panel"];
        case "participation"
            sv = [ ...
                "net = network.IEEE68bus();"
                "res = net.get_sys();"
                "fig = figure(Position=[100 100 1120 560]);"
                "sct = res.plot_participation(Parent=fig);   % click an eigenvalue, then a bus"];
        case "gui"
            sv = [ ...
                "net = network.IEEE14bus();"
                "h = GUILDA.launch_gui(net);"
                "% the log of the session (the clicks in the app):"
                "net.a_Bus{9}.a_Component{1}.tab_parameter.powerflow.P = -0.6;"
                "[res_pf, flag_pf] = net.calculate_powerflow();"];
    end
end


function run_code(sv_code)
% Write the code to a script file in the current folder and run it in the base workspace.
    s_file = fullfile(pwd, "about_item.m");
    fid = fopen(s_file, "w");
    fprintf(fid, "%s\n", sv_code);
    fclose(fid);
    evalin("base", "clear");
    evalin("base", "run(""" + s_file + """);");
end


function fig = base_figure()
% The figure of the graph G of the base workspace.
    G = evalin("base", "G");
    fig = ancestor(G.ax(1), "figure");
end


%% Interactive items

function make_explore(s_base)
% The playback bar is dragged to the fault, buses are clicked (the ElementClickedFcn of the
% code selects the bus in the diagram and its line in the chart), then the bar is dragged on.
    fig = evalin("base", "fig");
    G = evalin("base", "G");
    rec = make_recorder(fig, "Figure " + fig.Number);
    rec.place_main();
    rec.set_tick(@() G.step_flow(1/rec.r_fps));
    h_slider = findall(fig, "Tag", "GUILDA:GraphBase:TimeSlider");
    f_thumb = @() slider_thumb(h_slider);
    f_bus = @(s_tag) bus_point(G, s_tag);

    rec.cursor(f_thumb() + [140, 120]);
    rec.hold(8);
    rec.move(f_thumb(), 14);
    rec.hold(3);
    drag_slider(rec, G, h_slider, 1.02, 34);
    rec.hold(10);
    rec.move(f_bus("B004"), 16);
    rec.click(@() click_bus(G, "B004"));
    rec.hold(4);
    rec.poster();
    rec.hold(18);
    rec.move(f_bus("B012"), 16);
    rec.click(@() click_bus(G, "B012"));
    rec.hold(22);
    rec.move(f_thumb(), 16);
    drag_slider(rec, G, h_slider, 3.2, 34);
    rec.hold(24);
    rec.finish(s_base);
end


function make_controls(s_base, sv_line)
% The power flow of IEEE 39-bus. show_controls opened the panel; settings are changed in the
% panel (a drawn pointer clicks it) and by a command typed in the Command Window, which also
% reads the properties after the panel changed them. sv_line: the lines of the code after
% show_controls (the panel does those with a comment, the Command Window the others).
    fig = evalin("base", "fig");
    G = evalin("base", "G");
    cw = make_command_window(941, 112);
    rec = make_recorder(fig, "Figure " + fig.Number);
    rec.place_main(170, 10, 0.84);
    rec.add_window(cw.fig, "Command Window", 170, 516, 1);
    rec.set_tick(@() G.step_flow(1/rec.r_fps));
    f_widget = @(s_label) control_point(fig, s_label);
    sct_panel = struct("ColorMode", ["Color", "P"], "BusColorMode", ["Bus color", "V"], ...
        "Dimension", ["Drawing", "3D"], "BusHeightMode", ["Bus height", "V"]);

    cw.prompt();
    rec.hold(16);
    rec.cursor(f_widget("Color") + [-160, -60]);
    for i = 1:numel(sv_line)
        s_prop = string(regexp(sv_line(i), "^G\.(\w+)", "tokens", "once"));
        if contains(sv_line(i), "in the panel")
            sv = sct_panel.(s_prop);
            rec.move(f_widget(sv(1)), 14);
            rec.click(@() set_control(fig, sv(1), sv(2)));
            rec.hold(10);
            s_cmd = "G." + s_prop;                        % read the property the panel set
            cw.type(rec, s_cmd);
            cw.output(evalin("base", "evalc(""" + s_cmd + """)"));
        else
            s_cmd = strtrim(extractBefore(sv_line(i) + "%", "%"));
            cw.type(rec, s_cmd);
            cw.output(evalin("base", "evalc(""" + replace(s_cmd, """", """""") + """)"));
        end
        cw.prompt();
        rec.hold(12);
        if i == 2
            rec.poster();
        end
        rec.hold(10);
    end
    rec.hold(16);
    rec.finish(s_base);
    delete(cw.fig);
end


function make_participation(s_base)
% The participation of the buses in the modes of IEEE 68-bus (plot_participation).
% Eigenvalues are clicked on the map: the inter-area mode of 0.39 Hz, the local mode of the
% generator at B011 (1.63 Hz) and the mode of 0.66 Hz of the area of B014 to B016; then bus
% B014 is clicked and the table lists the participation of its states in that mode.
    fig = evalin("base", "fig");
    sct = evalin("base", "sct");
    res = evalin("base", "res");
    G_eig = sct.Eigenvalue;
    G = sct.Diagram;
    cv_lambda = res.get_participation().cv_lambda;
    f_lambda = @(c) cv_lambda(nearest(cv_lambda, c));
    c_inter = f_lambda(-0.20 + 2.47i);
    c_local = f_lambda(-0.40 + 10.23i);
    c_area = f_lambda(-0.11 + 4.16i);
    f_eig = @(c) data_to_figure(G_eig.ax(1), real(c), imag(c));
    rec = make_recorder(fig, "Figure " + fig.Number);
    rec.place_main();

    rec.cursor(f_eig(-0.2 + 5i));
    rec.hold(12);
    rec.move(f_eig(c_inter), 16);
    rec.click(@() click_eigenvalue(G_eig, c_inter));
    rec.hold(12);
    rec.poster();
    rec.hold(28);
    rec.move(f_eig(c_local), 18);
    rec.click(@() click_eigenvalue(G_eig, c_local));
    rec.hold(36);
    rec.move(f_eig(c_area), 18);
    rec.click(@() click_eigenvalue(G_eig, c_area));
    rec.hold(32);
    rec.move(bus_point(G, "B014"), 18);
    rec.click(@() click_bus(G, "B014"));
    rec.hold(44);
    rec.finish(s_base);
end


function make_gui(s_base, sv_log)
% The GUILDA app (GUILDA.launch_gui) on IEEE 14-bus. The load at B009 is clicked on the
% diagram and shown in the model GUI; its P is edited (a user types it into the cell of the
% page; the script sends the same edit event and shows the model again with render); the
% Power flow tab is opened and run; Analyze result opens the result window, which is drawn
% over the app as a window of its own. sv_log: the log lines of the code, checked against
% the log of the app at the end.
    h = evalin("base", "h");
    fig = h.h_figure;
    fig.Position = [40 40 1360 680];
    settle();
    G = h.G;
    rec = make_recorder(fig, string(fig.Name));
    rec.place_main(40, 10, (640 - 20 - 28)/680);
    f_center = @(h_ui) center_of(h_ui);

    rec.cursor(data_to_figure(G.ax(1), 0.5, 0.45));
    rec.hold(12);
    [h_load, rv_load] = component_line(G, "B009LPQ1");
    rec.move(rv_load, 16);
    rec.click(@() h_load.ButtonDownFcn(h_load, []));
    settle();
    rec.hold(24);
    gui = findall(fig, "Tag", "tab_model").UserData.gui;
    h_body = findobj(gui.h_container, "Type", "uihtml", "Tag", "body");
    pos = getpixelposition(h_body, true);
    rec.move([pos(1) + 301, pos(2) + pos(4) - 159], 18);     % the cell P of the panel powerflow
    rec.click(@() edit_cell(gui, h_body, "powerflow", "P", "-0.6"));
    settle();
    rec.move([pos(1) + 345, pos(2) + pos(4) - 215], 10);     % off the cell: its new value shows
    rec.hold(22);
    h_tab_button = findall(fig, "Tag", "tab", "UserData", "pf");
    rec.move(f_center(h_tab_button), 18);
    rec.click(@() select_toggle(h_tab_button));
    settle();
    rec.hold(16);
    h_tab = findall(fig, "Tag", "tab_pf");
    h_run = findall(h_tab, "Tag", "run");
    rec.move(f_center(h_run), 16);
    rec.click(@() h_run.ButtonPushedFcn(h_run, []));
    settle();
    rec.hold(10);
    rec.poster();
    rec.hold(20);
    h_analyze = findall(h_tab, "Tag", "analyze");
    rec.move(f_center(h_analyze), 14);
    rec.click(@() h_analyze.ButtonPushedFcn(h_analyze, []));
    settle();
    fig_result = findall(groot, "Type", "figure", "Tag", "result_gui");
    fig_result = fig_result(1);
    fig_result.Position = [200 100 1000 540];
    settle();
    rec.hold(4);
    rec.add_window(fig_result, string(fig_result.Name), 330, 92, 0.82);
    rec.hold(16);
    rec.move([900, 300], 20);
    rec.hold(44);
    rec.finish(s_base);
    for s_line = sv_log(:)'
        l_found = false;
        for h_text = findall(fig, "-property", "Value")'
            v = h_text.Value;
            if (iscellstr(v) || isstring(v) || ischar(v)) && any(contains(string(v), s_line))
                l_found = true;
            end
        end
        for h_html = findall(fig, "Type", "uihtml")'
            if contains(jsonencode(h_html.Data), s_line)
                l_found = true;
            end
        end
        if ~l_found
            warning("The line '%s' of the code is not found in the log of the app.", s_line);
        else
            fprintf("in the log of the app: %s\n", s_line);
        end
    end
    delete(fig_result);
    delete(fig);
end


%% Helpers of the items

function drag_slider(rec, G, h_slider, t_end, n_frame)
% Drag the time slider of the playback bar from its sample to the sample nearest t_end,
% calling its ValueChangingFcn as a drag does, with the pointer on the thumb.
    [~, k_end] = min(abs(G.rv_t - t_end));
    k_0 = h_slider.Value;
    rec.click([]);
    for i = 1:n_frame
        r_u = (1 - cos(pi*i/n_frame))/2;
        v = k_0 + (k_end - k_0)*r_u;
        h_slider.Value = v;
        h_slider.ValueChangingFcn(h_slider, struct("Value", v));
        rec.cursor(slider_thumb(h_slider));
        rec.shot();
    end
    h_slider.ValueChangedFcn(h_slider, struct("Value", h_slider.Value));
end


function rv_xy = slider_thumb(h_slider)
% [px] Position of the thumb of a uislider in the figure (from the bottom left).
    pos = getpixelposition(h_slider, true);
    r_pad = 7;
    r_f = (h_slider.Value - h_slider.Limits(1)) / diff(h_slider.Limits);
    rv_xy = [pos(1) + r_pad + r_f*(pos(3) - 2*r_pad), pos(2) + pos(4) + 7];
end


function h = bus_object(G, s_tag)
% The bar of the bus s_tag of a 2D diagram.
    tab = G.tab_element;
    i_bus = tab.Index(tab.Tag == s_tag & tab.Kind == "bus");
    h = findobj(G.ax(1), "-function", @(h) isprop(h, "UserData") && isstruct(h.UserData) ...
        && isfield(h.UserData, "Type") && h.UserData.Type == "Bus" && h.UserData.Index == i_bus);
    h = h(1);
end


function rv_xy = bus_point(G, s_tag)
% [px] Point of the figure on the bar of the bus s_tag of a 2D diagram (a little right of its center).
    h = bus_object(G, s_tag);
    x = mean(h.XData(isfinite(h.XData)));
    y = mean(h.YData(isfinite(h.YData)));
    rv_xy = data_to_figure(G.ax(1), x + 0.25*(max(h.XData) - x), y);
end


function click_bus(G, s_tag)
% Click the bus s_tag of a diagram: its ButtonDownFcn, as a mouse click calls it.
    h = bus_object(G, s_tag);
    h.ButtonDownFcn(h, []);
end


function i = nearest(cv, c)
% Index of the element of cv nearest to c.
    [~, i] = min(abs(cv - c));
end


function click_eigenvalue(G_eig, c)
% Click the eigenvalue c on the eigenvalue map: the CurrentPoint of the figure at it and the
% ButtonDownFcn of the marker set that holds it, as a mouse click calls it.
    ax = G_eig.ax(1);
    fig = ancestor(ax, "figure");
    fig.CurrentPoint = data_to_figure(ax, real(c), imag(c));
    a_h = G_eig.sct_plt.Element;
    rv_d = arrayfun(@(h) min([abs(complex(h.XData, h.YData) - c), Inf]), a_h);
    [~, k] = min(rv_d);
    a_h(k).ButtonDownFcn(a_h(k), []);
end


function [h, rv_xy] = component_line(G, s_tag)
% The marker line of the component s_tag of a 2D diagram and its point in the figure [px].
    tab = G.tab_element;
    i_comp = tab.Index(tab.Tag == s_tag & tab.Kind == "component");
    h = findobj(G.ax(1), "-function", @(h) isprop(h, "UserData") && isstruct(h.UserData) ...
        && isfield(h.UserData, "Type") && h.UserData.Type == "Component" && isequal(h.UserData.Index, i_comp));
    h = h(1);
    rv_xy = data_to_figure(G.ax(1), mean(h.XData(isfinite(h.XData))), mean(h.YData(isfinite(h.YData))));
end


function edit_cell(gui, h_body, s_panel, s_var, s_value)
% Edit a cell of the Parameter tab of a model GUI: the event its page sends when a value is
% typed into the cell, then the model shown again (the page shows the typed value).
    c_panel = h_body.Data.tabs{1}.panels;
    sct = c_panel{cellfun(@(q) q.tag == s_panel, c_panel)};
    h_body.HTMLEventReceivedFcn(h_body, struct("HTMLEventName", "edit", ...
        "HTMLEventData", struct("index", sct.index, "var", s_var, "row", 1, "value", s_value)));
    gui.render(gui.a_target);
end


function select_toggle(h)
% Press a toggle button (a tab of the app), as a click does.
    h.Value = true;
    h.ValueChangedFcn(h, []);
end


function rv_xy = center_of(h)
% [px] Center of a UI component in its figure (from the bottom left).
    pos = getpixelposition(h, true);
    rv_xy = pos(1:2) + pos(3:4)/2;
end


function settle()
% Let the app finish its drawing (its timers and the pages of uihtml).
    drawnow;
    pause(0.6);
    drawnow;
end


function rv_xy = data_to_figure(ax, x, y)
% [px] Point of the figure (from the bottom left) of the data point (x, y) of a 2D axes.
    pos = getpixelposition(ax, true);
    rv_xl = ax.XLim;
    rv_yl = ax.YLim;
    if ax.DataAspectRatioMode == "manual" || ax.PlotBoxAspectRatioMode == "manual"
        rv_dar = ax.DataAspectRatio;
        r_dx = diff(rv_xl)/rv_dar(1);
        r_dy = diff(rv_yl)/rv_dar(2);
        r_k = min(pos(3)/r_dx, pos(4)/r_dy);
        r_w = r_dx*r_k;
        r_h = r_dy*r_k;
        r_x0 = pos(1) + (pos(3) - r_w)/2;
        r_y0 = pos(2) + (pos(4) - r_h)/2;
    else
        r_w = pos(3);  r_h = pos(4);  r_x0 = pos(1);  r_y0 = pos(2);
    end
    rv_xy = [r_x0 + (x - rv_xl(1))/diff(rv_xl)*r_w, r_y0 + (y - rv_yl(1))/diff(rv_yl)*r_h];
end


function w = control_widget(fig, s_label)
% The widget of the row labeled s_label in the control panel of show_controls.
    h_label = findall(fig, "Type", "uilabel", "Text", s_label);
    h_label = h_label(arrayfun(@(h) isa(h.Parent, "matlab.ui.container.GridLayout") && isequal(h.Layout.Column, 1), h_label));
    h_label = h_label(1);
    c_child = h_label.Parent.Children;
    w = c_child(arrayfun(@(h) ~isa(h, "matlab.ui.control.Label") && isequal(h.Layout.Row, h_label.Layout.Row), c_child));
    w = w(1);
end


function rv_xy = control_point(fig, s_label)
% [px] Point of the figure on the widget of the row s_label of the control panel.
    pos = getpixelposition(control_widget(fig, s_label), true);
    rv_xy = [pos(1) + 0.4*pos(3), pos(2) + 0.45*pos(4)];
end


function set_control(fig, s_label, s_value)
% Choose s_value in the dropdown of the row s_label of the control panel, as a user does:
% its Value, then its ValueChangedFcn.
    w = control_widget(fig, s_label);
    w.Value = s_value;
    w.ValueChangedFcn(w, struct("Value", s_value));
end


function cw = make_command_window(r_w, r_h)
% A Command Window drawn in a figure of its own (r_w x r_h px): rows of code after the
% prompt and of output, the last rows that fit.
%   cw.type(rec, s)   type the command s after the prompt (a few characters per frame)
%   cw.output(s)      the printed text s
%   cw.prompt()       an empty prompt
    fig = figure(Color="w", Position=[60 60 r_w r_h], MenuBar="none", ToolBar="none", ...
        Name="Command Window", NumberTitle="off", HandleVisibility="off");
    ax = axes(fig, Units="normalized", Position=[0 0 1 1], XLim=[0 r_w], YLim=[0 r_h], ...
        Visible="off");
    ax.Toolbar.Visible = "off";
    disableDefaultInteractivity(ax);
    r_dy = 24;
    n_row = floor((r_h - 8)/r_dy);
    h_row = gobjects(n_row, 1);
    for i = 1:n_row
        h_row(i) = text(ax, 14, r_h - 6 - (i - 0.5)*r_dy, "", FontName="Menlo", FontUnits="pixels", ...
            FontSize=14, Interpreter="tex", VerticalAlignment="middle");
    end
    sv_row = strings(0, 1);
    cw.fig = fig;
    cw.type = @type_cmd;
    cw.output = @add_output;
    cw.prompt = @add_prompt;

    function draw()
        sv = sv_row(max(1, end - n_row + 1):end);
        for k = 1:n_row
            if k <= numel(sv)
                h_row(k).String = sv(k);
            else
                h_row(k).String = "";
            end
        end
    end

    function add_prompt()
        sv_row(end + 1, 1) = code_tex("", true);
        draw();
    end

    function type_cmd(rec, s_cmd)
        if isempty(sv_row) || ~endsWith(sv_row(end), "|")
            add_prompt();
        end
        n = strlength(s_cmd);
        for k = 3:3:n + 2
            sv_row(end) = code_tex(extractBefore(s_cmd, min(k, n) + 1), true);
            draw();
            rec.shot();
        end
        sv_row(end) = code_tex(s_cmd, false);
        draw();
        rec.shot();
    end

    function add_output(s)
        sv = splitlines(string(s));
        sv = sv(strtrim(sv) ~= "");                  % the rows with text (as format compact)
        sv_row = [sv_row; "\color[rgb]{0.15,0.15,0.15}" + escape_tex(sv)];
        draw();
    end
end


function s = code_tex(s_code, l_cursor)
% TeX string of a command line: the prompt in gray, strings in purple, a comment in green
% and, with l_cursor, a cursor at the end.
    s_dark = "\color[rgb]{0.13,0.13,0.13}";
    s_str = "\color[rgb]{0.65,0.04,0.96}";
    s_com = "\color[rgb]{0.01,0.50,0.04}";
    s = "\color[rgb]{0.55,0.57,0.60}>> " + s_dark;
    c = char(s_code);
    l_in = false;
    for k = 1:numel(c)
        ch = c(k);
        if ~l_in && ch == '%'
            s = s + s_com + escape_tex(string(c(k:end)));
            break
        end
        if ch == '"'
            if ~l_in
                s = s + s_str + """";
            else
                s = s + """" + s_dark;
            end
            l_in = ~l_in;
        else
            s = s + escape_tex(string(ch));
        end
    end
    if l_cursor
        s = s + "\color[rgb]{0.07,0.44,0.75}|";
    end
end


function s = escape_tex(s)
% Escape the characters of the TeX interpreter.
    s = replace(s, ["\", "_", "^", "{", "}"], ["\\", "\_", "\^", "\{", "\}"]);
end


%% Output

function write_still(fig, s_base)
% Write a still PNG of a figure as it is drawn (exportgraphics at 144 dpi; getframe when
% the figure has UI components that exportgraphics does not take), at most 1280 px wide.
    drawnow;
    s_tmp = string(tempname) + ".png";
    try
        exportgraphics(fig, s_tmp, Resolution=144, BackgroundColor="white");
        m = imread(s_tmp);
        delete(s_tmp);
    catch
        m = frame2im(getframe(fig));
    end
    write_png(m, s_base);
end


function write_png(m, s_base)
% Write the image m as s_base.png, at most 1280 px wide.
    if size(m, 2) > 1280
        m = imresize(m, [round(size(m, 1)*1280/size(m, 2)), 1280], "lanczos3");
    end
    imwrite(m, s_base + ".png");
    fprintf("%s.png: %d x %d\n", s_base, size(m, 2), size(m, 1));
end


function write_video(s_video, s_base, r_poster)
% Re-encode the video s_video that the code wrote for the site (H.264, yuv420p, faststart,
% at most 1280 px wide, under 4 MB), and its frame at r_poster [s] as the poster.
    sct = dir(s_video);
    if isempty(sct)
        error("The code did not write %s.", s_video);
    end
    s_scale = "scale='min(1280,iw)':-2:flags=lanczos";
    for r_crf = [20, 23, 26, 29, 32]
        run_ffmpeg(sprintf(['-i "%s" -vf "%s" -c:v libx264 -preset slow -crf %d -pix_fmt yuv420p ' ...
            '-movflags +faststart -an "%s"'], s_video, s_scale, r_crf, s_base + ".mp4"));
        sct = dir(s_base + ".mp4");
        if sct.bytes < 3.8e6
            break
        end
    end
    run_ffmpeg(sprintf('-ss %.3f -i "%s" -frames:v 1 -vf "%s" "%s"', r_poster, s_video, s_scale, s_base + ".png"));
    fprintf("%s.mp4: %.2f MB, crf %d\n", s_base, sct.bytes/1e6, r_crf);
end


function rec = make_recorder(fig, s_title)
% Frame recorder of interactive items: each frame is a gray desktop with the windows on it
% (the figure fig, titled s_title, and the windows added with add_window), a drawn mouse
% pointer and click rings; then the encoding to MP4 and the poster PNG.
%
% rec.place_main(x, y, s)  the window of fig at (x, y) [px of the desktop, 1280 x 640, from
%                          the top left: the top left corner of its title bar], scaled by s;
%                          without arguments: centered at scale 1 (smaller when it does not fit)
% rec.add_window(h, t, x, y, s)  from now on, also the window of figure h (title t), over the others
% rec.shot()             one frame (rec.set_tick(f) calls f() before each frame)
% rec.hold(n)            n frames
% rec.cursor(xy)         pointer at xy [px of fig, from the bottom left]; [] none
% rec.move(xy, n)        move the pointer to xy in n frames
% rec.click(f)           a click ring at the pointer, then f() ([] for none)
% rec.poster()           the next frame is the poster (default: the last frame)
% rec.finish(s_base)     write s_base.mp4 and s_base.png
    r_fps = 20;
    iv_desk = [640 1280];          % [px] rows, columns of the desktop (the size of the video)
    r_bar = 28;                    % [px] height of a title bar
    r_s = 2;                       % pixels of the frames per px of the desktop
    s_dir = string(tempname);
    mkdir(s_dir);
    n_out = 0;
    i_poster = 0;
    rv_cur = [];
    rm_ripple = zeros(0, 3);       % x, y [px of the frame], age [frames]
    fcn_tick = [];
    n_ripple = 10;
    a_win = struct("h", {}, "title", {}, "x", {}, "y", {}, "s", {}, "bar", {});

    rec.r_fps = r_fps;
    rec.place_main = @place_main;
    rec.add_window = @add_window;
    rec.shot = @shot;
    rec.hold = @hold_frames;
    rec.cursor = @set_cursor;
    rec.move = @move;
    rec.click = @click;
    rec.poster = @mark_poster;
    rec.set_tick = @set_tick;
    rec.finish = @finish;

    function place_main(x, y, s)
        if nargin == 0
            rv_size = fig.Position(3:4);
            s = min([1, (iv_desk(2) - 40)/rv_size(1), (iv_desk(1) - 24 - r_bar)/(rv_size(2))]);
            x = (iv_desk(2) - s*rv_size(1))/2;
            y = (iv_desk(1) - s*rv_size(2) - r_bar)/2;
        end
        win = new_window(fig, s_title, x, y, s);
        if isempty(a_win)
            a_win = win;
        else
            a_win(1) = win;
        end
    end

    function add_window(h, s_t, x, y, s)
        a_win(end + 1) = new_window(h, s_t, x, y, s);
    end

    function win = new_window(h, s_t, x, y, s)
        rv_size = h.Position(3:4);
        win = struct("h", h, "title", s_t, "x", x, "y", y, "s", s, ...
            "bar", title_bar(s_t, round(s*rv_size(1)*r_s), round(r_bar*r_s)));
    end

    function set_tick(f)
        fcn_tick = f;
    end

    function set_cursor(xy)
        rv_cur = xy;
    end

    function mark_poster()
        i_poster = n_out + 1;
    end

    function shot()
        if ~isempty(fcn_tick)
            fcn_tick();
        end
        drawnow;
        pause(0.02);            % getframe in matlab -batch otherwise returns the frame before
        drawnow;
        m_out = repmat(reshape(uint8([222 226 231]), 1, 1, 3), iv_desk*r_s);   % the desktop
        for k = 1:numel(a_win)
            m_out = draw_window(m_out, a_win(k), frame2im(getframe(a_win(k).h)));
        end
        for i = 1:size(rm_ripple, 1)
            m_out = draw_ring(m_out, rm_ripple(i, 1:2), rm_ripple(i, 3)/n_ripple, r_s);
        end
        rm_ripple(:, 3) = rm_ripple(:, 3) + 1;
        rm_ripple(rm_ripple(:, 3) > n_ripple, :) = [];
        if ~isempty(rv_cur)
            m_out = draw_pointer(m_out, to_image(rv_cur), r_s);
        end
        n_out = n_out + 1;
        imwrite(m_out, fullfile(s_dir, sprintf("f%05d.png", n_out)));
    end

    function m = draw_window(m, win, m_fig)
        % The window: shadow, title bar, content (the frame of the figure, resized), border.
        rv_size = win.h.Position(3:4);
        r_x = round(win.x*r_s);
        r_y = round(win.y*r_s);
        n_w = round(win.s*rv_size(1)*r_s);
        n_hb = size(win.bar, 1);
        n_hc = round(win.s*rv_size(2)*r_s);
        m_win = [win.bar; resize_image(m_fig, [n_hc, n_w])];
        m = draw_image(m, m_win, [r_x, r_y, n_w, n_hb + n_hc]);
    end

    function rv = to_image(xy)
        % [px of the frame] of a point of the main figure [px, from the bottom left]
        win = a_win(1);
        rv = [win.x + win.s*xy(1), win.y + r_bar + win.s*(fig.Position(4) - xy(2))]*r_s;
    end

    function hold_frames(n)
        for i = 1:n
            shot();
        end
    end

    function move(xy, n)
        rv_0 = rv_cur;
        if isempty(rv_0)
            rv_0 = xy;
        end
        for i = 1:n
            r_u = (1 - cos(pi*i/n))/2;
            rv_cur = rv_0 + (xy - rv_0)*r_u;
            shot();
        end
    end

    function click(f)
        rm_ripple(end+1, :) = [to_image(rv_cur), 0];
        if ~isempty(f)
            f();
        end
    end

    function finish(s_base)
        if i_poster == 0 || i_poster > n_out
            i_poster = n_out;
        end
        s_in = fullfile(s_dir, "f%05d.png");
        for r_crf = [23, 26, 29, 32]
            run_ffmpeg(sprintf(['-framerate %d -i "%s" -vf scale=1280:-2:flags=lanczos -c:v libx264 -preset slow ' ...
                '-crf %d -pix_fmt yuv420p -movflags +faststart "%s"'], r_fps, s_in, r_crf, s_base + ".mp4"));
            sct = dir(s_base + ".mp4");
            if sct.bytes < 3.8e6
                break
            end
        end
        run_ffmpeg(sprintf('-i "%s" -vf scale=1280:-2:flags=lanczos "%s"', ...
            fullfile(s_dir, sprintf("f%05d.png", i_poster)), s_base + ".png"));
        fprintf("%s.mp4: %d frames (%.1f s), %.2f MB, crf %d\n", s_base, n_out, n_out/r_fps, sct.bytes/1e6, r_crf);
        rmdir(s_dir, "s");
    end
end


function m = title_bar(s_title, n_w, n_h)
% Image (n_h x n_w px) of the title bar of a window: three buttons on the left and the title
% in the middle, as a window of macOS.
    r_k = n_h/28;                            % px of the image per px of a bar of 28 px
    fig = figure(Color=[0.925 0.925 0.93], Position=[60 60 n_w/r_k 28], MenuBar="none", ...
        ToolBar="none", HandleVisibility="off");
    ax = axes(fig, Units="normalized", Position=[0 0 1 1], XLim=[0 n_w/r_k], YLim=[0 28], Visible="off");
    rm_col = [1 0.37 0.34; 1 0.74 0.18; 0.16 0.78 0.25];
    for k = 1:3
        rectangle(ax, Position=[10 + (k - 1)*20, 8, 12, 12], Curvature=[1 1], FaceColor=rm_col(k, :), ...
            EdgeColor=0.85*rm_col(k, :));
    end
    text(ax, n_w/r_k/2, 14, s_title, FontName="Helvetica", FontUnits="pixels", FontSize=13, ...
        Color=[0.3 0.3 0.32], HorizontalAlignment="center", VerticalAlignment="middle", Interpreter="none");
    line(ax, [0 n_w/r_k], [0.5 0.5], Color=[0.78 0.78 0.8]);
    drawnow;
    pause(0.05);
    m = frame2im(getframe(fig));
    delete(fig);
    m = resize_image(m, [n_h, n_w]);
end


function m = draw_image(m, m_win, iv_rect)
% Draw the image m_win of a window at iv_rect [x y w h] (px of m, from the top left) over m,
% with a soft shadow and a gray border.
    [n_h, n_w, ~] = size(m);
    iv_y = iv_rect(2) + (1:iv_rect(4));
    iv_x = iv_rect(1) + (1:iv_rect(3));
    for r_off = 16:-2:2                % the shadow: darker near the window
        iv_sy = min(max(iv_y + r_off, 1), n_h);
        iv_sx = min(max(iv_x + round(r_off/3), 1), n_w);
        m(iv_sy, iv_sx, :) = uint8(double(m(iv_sy, iv_sx, :))*(0.955 + 0.002*r_off));
    end
    l_y = iv_y >= 1 & iv_y <= n_h;
    l_x = iv_x >= 1 & iv_x <= n_w;
    m(iv_y(l_y), iv_x(l_x), :) = m_win(l_y, l_x, :);
    rv_edge = uint8([150 152 156]);
    for c = 1:3
        m(iv_y(l_y), iv_x([find(l_x, 1), find(l_x, 1, "last")]), c) = rv_edge(c);
        m(iv_y([find(l_y, 1), find(l_y, 1, "last")]), iv_x(l_x), c) = rv_edge(c);
    end
end


function m = draw_pointer(m, rv_xy, r_s)
% Draw a mouse pointer (black with a white edge) with its tip at rv_xy [px of the image].
    rm_p = [0 0; 0 17; 4.2 13.3; 7 19.6; 9.6 18.5; 6.9 12.3; 12 12.1] * 1.15 * r_s + rv_xy;
    r_edge = 1.3*r_s;
    iv_x = max(1, floor(min(rm_p(:, 1)) - r_edge)):min(size(m, 2), ceil(max(rm_p(:, 1)) + r_edge));
    iv_y = max(1, floor(min(rm_p(:, 2)) - r_edge)):min(size(m, 1), ceil(max(rm_p(:, 2)) + r_edge));
    [X, Y] = meshgrid(iv_x, iv_y);
    l_in = inpolygon(X, Y, rm_p(:, 1), rm_p(:, 2));
    r_d = inf(size(X));
    rm_q = [rm_p; rm_p(1, :)];
    for k = 1:size(rm_p, 1)
        rv_a = rm_q(k, :);
        rv_b = rm_q(k+1, :) - rv_a;
        r_t = min(max(((X - rv_a(1))*rv_b(1) + (Y - rv_a(2))*rv_b(2)) / sum(rv_b.^2), 0), 1);
        r_d = min(r_d, hypot(X - rv_a(1) - r_t*rv_b(1), Y - rv_a(2) - r_t*rv_b(2)));
    end
    r_white = min(max(r_edge + 0.5 - r_d, 0), 1);       % anti-aliased edge
    r_white(l_in) = 1;
    r_black = l_in .* min(max(r_d - 0.8*r_edge, 0), 1);
    for c = 1:3
        P = double(m(iv_y, iv_x, c));
        P = P.*(1 - r_white) + 255*r_white;
        P = P.*(1 - r_black);
        m(iv_y, iv_x, c) = uint8(P);
    end
end


function m = resize_image(m, iv_size)
% Resize an RGB image to iv_size [rows cols]: a box filter of the scale, then bilinear.
    [n_h, n_w, ~] = size(m);
    if n_h == iv_size(1) && n_w == iv_size(2)
        return
    end
    r_s = max(n_h/iv_size(1), n_w/iv_size(2));
    m = double(m);
    if r_s > 1
        n_k = max(1, round(r_s));
        K = ones(n_k)/n_k^2;
        for c = 1:3
            m(:, :, c) = conv2(m(:, :, c), K, "same");
        end
    end
    [X, Y] = meshgrid(linspace(1, n_w, iv_size(2)), linspace(1, n_h, iv_size(1)));
    m_out = zeros(iv_size(1), iv_size(2), 3);
    for c = 1:3
        m_out(:, :, c) = interp2(m(:, :, c), X, Y, "linear");
    end
    m = uint8(m_out);
end


function m = draw_ring(m, rv_xy, r_age, r_s)
% Draw a click ring at rv_xy [px of the image]: it grows and fades with r_age (0 to 1).
    r_rad = (5 + 16*r_age)*r_s;
    r_w = 2.2*r_s;
    r_a = 0.85*(1 - r_age);
    rv_col = [17 113 190];          % #1171BE
    iv_x = max(1, floor(rv_xy(1) - r_rad - r_w)):min(size(m, 2), ceil(rv_xy(1) + r_rad + r_w));
    iv_y = max(1, floor(rv_xy(2) - r_rad - r_w)):min(size(m, 1), ceil(rv_xy(2) + r_rad + r_w));
    [X, Y] = meshgrid(iv_x, iv_y);
    r_d = abs(hypot(X - rv_xy(1), Y - rv_xy(2)) - r_rad);
    A = r_a*min(max(r_w/2 + 0.5 - r_d, 0), 1);
    for c = 1:3
        P = double(m(iv_y, iv_x, c));
        m(iv_y, iv_x, c) = uint8(P.*(1 - A) + rv_col(c)*A);
    end
end


function run_ffmpeg(s_args)
% Run ffmpeg with the arguments s_args (overwriting the output).
    s_ffmpeg = "";
    for s_try = ["/opt/homebrew/bin/ffmpeg", "/usr/local/bin/ffmpeg", "/usr/bin/ffmpeg"]
        if isfile(s_try)
            s_ffmpeg = s_try;
            break
        end
    end
    if s_ffmpeg == ""
        error("ffmpeg is not installed.");
    end
    [i_status, s_msg] = system(sprintf('"%s" -v error -y %s', s_ffmpeg, s_args));
    if i_status ~= 0
        error("ffmpeg failed: %s", s_msg);
    end
end
