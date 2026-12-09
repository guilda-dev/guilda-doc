# About carousel: 可視化の特長

Media of the carousel of visualization features in the About tab. Every item is drawn by a
`plot_*` method of GUILDA and its graph object (GraphBase). All are made by
`scripts/figures/make_about_carousel.m` of this repository (R2026a, ffmpeg); GUILDA is found
by `scripts/setup_guilda.m` (`GUILDA_ROOT`, else the submodule `guilda/`):

```matlab
addpath("scripts/figures"); make_about_carousel();               % all items
make_about_carousel(Item="cpf", OutDir="/tmp/carousel");         % one item
```

The code of each item below is the whole code: pasted into a new MATLAB session (after
GUILDA is set up), it makes what the item shows. The script writes the code of an item to a
script file in a new temporary folder and runs it there as it is; the stills are the figure
of the code (exportgraphics at 144 dpi) or the file it exports, the animations are the
videos that `export_video` of the code writes, only re-encoded for the site. The
interactive items (06 to 09) run the code and then act on the figure as a user does: the
pointer and the blue click rings are drawn onto the recorded frames to show where the script
clicked, and each window is drawn with a title bar, a border and a shadow on a gray
desktop. In 07 the Command Window is a window drawn by the script; the commands typed there
are run as they are and their output is shown. In 09 the window of the app is sized to
1360 x 680 px (its default is 1440 x 860), as a user sizes a window, and the result window
that Analyze result opens is drawn over the app. For English text from MATLAB on a machine
in Japanese, see `images/about/analysis/manifest.md` (`MWLOCALE_LCDATA_PATH`).

Videos: MP4 (H.264, yuv420p, faststart), 1280 px wide (640 px high for 06 to 09), 20
frames/s, each with a PNG poster of the same name. Stills: PNG, at most 1280 px wide. Order
on the page: 02, 03, 10, 04, 05, 08, 01, 06, 07, 09.

## 02 論文用の単線結線図

- file: `02-single-line-diagram.png`
- poster: (still)
- type: still (the file `ieee14.png` that the code exports, scaled to 1280 px wide if wider)
- JA: 潮流計算の結果から、論文にそのまま使える白黒の単線結線図を描きます。発電機・負荷・変圧器の記号と母線名を、2 段組の 1 列幅に合わせて配置します（母線名は 6 pt）。
- EN: A black-and-white single-line diagram for a paper, drawn from a power flow result: generator, load and transformer symbols and bus names, sized for one column of a two-column paper (bus names in 6 pt).
- code:

```matlab
net = network.IEEE14bus();
res = net.calculate_powerflow();
G = res.plot_single_line_diagram();
exportgraphics(G.ax, "ieee14.png", Resolution=300);
```

## 03 地絡事故後のネットワーク図

- file: `03-fault-diagram.mp4`
- poster: `03-fault-diagram.png` (t = 1.02 s, during the fault)
- type: animation (the file `fault.mp4` that the code writes)
- JA: 母線 B008 で 1 秒から 1.05 秒まで地絡事故が起きたときの 3 秒間の応答を、ネットワーク図で再生しています。ブランチの色は電流、流れる点は有効電力の向きと大きさを表し、右のグラフのカーソルが時刻に追従します。export_video で 1 コマ 0.02 秒（実時間の 2.5 倍のスロー）の動画に書き出しています。
- EN: The response to a fault at bus B008 from 1 s to 1.05 s, 3 s long, played on the network diagram. Branch colors show the current, moving dots the direction and size of the active power, and the cursor of the |V| chart on the right follows the time. export_video writes it with 0.02 s a frame (2.5 times slower than real time).
- code:

```matlab
net = network.IEEE14bus();
sc = net.add_scenario("fault", Time=[0, 3]);
sc.add_fault("B008", [1, 1.05]);
res = net.simulate("fault");
fig = figure(Position=[100 100 1120 560]);
[G, G_chart] = res.plot_diagram(Parent=fig);
G.export_video("fault.mp4", TimeStep=0.02);   % 0.02 s a frame: 2.5 times slower
```

## 10 時間応答の波形

- file: `10-time-response.png`
- poster: (still)
- type: still (the figure of the code)
- replaces: `images/about/output-frequency.png`
- JA: 時間応答そのものも描けます。IEEE 14 母線系統の母線 B008 の事故の後の、発電機の角周波数偏差です（事故の間を灰色で示します）。
- EN: The time response itself: the frequency deviation of the generators after a fault at bus B008 of the IEEE 14-bus system (the fault shaded in gray).
- code:

```matlab
net = network.IEEE14bus();
sc = net.add_scenario("fault", Time=[0, 10]);
sc.add_fault("B008", [1, 1.05]);
res = net.simulate("fault");
G = res.plot_trajectory(Quantity="omega", Event=true);   % the fault shaded
```

## 04 3 次元のばね質点モデル

- file: `04-spring-model-3d.mp4`
- poster: `04-spring-model-3d.png` (t = 1.6 s)
- type: animation (the file `swing.mp4` that the code writes; real time)
- JA: 事故後の発電機の動揺を、曲面 z = log|V| の上のばね質点モデルとして動かしています。ノードは電圧フェーザ、ばねはブランチとリアクタンスで、右のグラフは発電機の角周波数偏差 omega です。export_video で実時間の動画に書き出しています。
- EN: The swing of the generators after a fault, as a spring-mass picture on the surface z = log|V|. The nodes are voltage phasors, the springs are branches and reactances, and the chart on the right is the frequency deviation omega of the generators. export_video writes it in real time.
- code:

```matlab
net = network.IEEE9bus();
sc = net.add_scenario("fault", Time=[0, 5]);
sc.add_fault("B007", [1, 1.05]);
res = net.simulate("fault");
fig = figure(Position=[100 100 1120 560]);
[G, G_chart] = res.plot_spring_model(Dimension=3, Parent=fig);
G.export_video("swing.mp4");
```

## 05 連続潮流計算のステップ再生

- file: `05-cpf-steps.mp4`
- poster: `05-cpf-steps.png` (the nose)
- type: animation (the file `cpf.mp4` that the code writes)
- JA: 連続潮流計算の各ステップを、ネットワーク図と PV 曲線で同時に再生しています。負荷を増やすにつれて潮流が変わり、ノーズ（最大負荷点）を越えて下側の解へ進む様子が分かります。export_video で 3 ステップごとに 1 コマの動画に書き出しています。
- EN: Each step of a continuation power flow, played on the network diagram and the linked PV curves. As the load grows the flows change, and the path passes the nose (maximum loading point) onto the lower branch. export_video writes every third step as a frame.
- code:

```matlab
net = network.IEEE14bus();
net.initialize();
res = net.calculate_continuation_powerflow(LoadBus=["B009", "B014"]);
fig = figure(Position=[100 100 1120 560]);
[G, G_pv] = res.plot_diagram(Parent=fig);   % the PV curves are linked
G.export_video("cpf.mp4", TimeStep=3);     % every third step
```

## 08 固有値をクリックして参加率を見る

- file: `08-eigen-participation.mp4`
- poster: `08-eigen-participation.png`
- type: interactive
- JA: IEEE 68 母線系統を近似線形化し、左の固有値の図でモードをクリックしています。右のネットワーク図の色が、そのモードへの各母線の参加率に変わります。0.39 Hz の地域間振動モードでは多くの発電機が関わり、1.63 Hz のローカルモードでは母線 B011 の発電機だけが関わります。最後に母線 B014 をクリックすると、下の表にその母線の状態ごとの参加率が出ます。
- EN: The IEEE 68-bus system is linearized and modes are clicked on the eigenvalue map on the left. The diagram on the right is recolored with the participation of each bus in that mode: many generators take part in the inter-area mode of 0.39 Hz, only the generator at bus B011 in the local mode of 1.63 Hz. A click on bus B014 then lists the participation of each of its states in the table below.
- code:

```matlab
net = network.IEEE68bus();
res = net.get_sys();
fig = figure(Position=[100 100 1120 560]);
sct = res.plot_participation(Parent=fig);   % click an eigenvalue, then a bus
```

## 01 OPF の LMP

- file: `01-opf-lmp.png`
- poster: (still)
- type: still (the figure of the code)
- JA: 最適潮流計算（AC OPF）の結果から、各母線の地点別限界価格（LMP）を色で表しています。送電容量の上限に達したブランチが強調され、混雑によって価格が分かれる様子が分かります。
- EN: The locational marginal price (LMP) of each bus from an AC optimal power flow, shown by colour. The branch at its capacity limit is highlighted, so you can see how congestion splits the prices.
- code:

```matlab
net = network.IEEE14bus();
net.a_Branch{1}.tab_parameter.operation.Pmax = 1;
res = net.calculate_optimal_powerflow(Method="AC OPF");
G = res.plot_lmp(LabelMode="bus");
```

## 06 再生バーとクリックで結果を探る

- file: `06-explore-click.mp4`
- poster: `06-explore-click.png`
- type: interactive
- JA: 再生バーをドラッグして事故の瞬間に移動し、母線をクリックしています。ElementClickedFcn に設定した関数 select_bus で、クリックした母線がネットワーク図と右の |V| のグラフの両方で選択されます。select_bus はローカル関数なので、このコードはスクリプトファイルに保存して実行します。
- EN: The playback bar is dragged to the moment of the fault and buses are clicked: the function select_bus set as ElementClickedFcn selects the clicked bus both in the diagram and in the |V| chart. select_bus is a local function, so save this code as a script file and run it.
- code:

```matlab
% explore_fault.m (a script: it ends with a local function)
net = network.IEEE14bus();
sc = net.add_scenario("fault", Time=[0, 5]);
sc.add_fault("B008", [1, 1.05]);
res = net.simulate("fault");
fig = figure(Position=[100 100 1120 560]);
[G, G_chart] = res.plot_diagram(Parent=fig);
G.ElementClickedFcn = @(G, d) select_bus(G, G_chart, d);

function select_bus(G, G_chart, d)
    if d.Kind == "bus"
        G.clear_selection();       G.select(d.Tag);
        G_chart.clear_selection(); G_chart.select(d.Tag);
    end
end
```

## 07 コントロールパネルとコマンド

- file: `07-control-panel.mp4`
- poster: `07-control-panel.png`
- type: interactive (the figure window and a Command Window window)
- JA: show_controls で表示したパネルから色・母線の色・3D 表示・母線の高さを切り替え、コマンドでマーカーの大きさを変えています。パネルで変えた後にコマンドウィンドウでプロパティを読むとその値になっており、コマンドで変えるとパネルも追従します。
- EN: The panel of show_controls switches the colour, the bus colour, the 3D drawing and the bus height, and a command sets the marker size. After a change in the panel the property read in the Command Window has the new value, and a change by a command shows in the panel.
- code:

```matlab
net = network.IEEE39Bus();
res = net.calculate_powerflow();
fig = figure(Position=[100 100 1120 560]);
G = res.plot_diagram(Parent=fig);
G.show_controls();
G.ColorMode = "P";          % or Color in the panel
G.BusColorMode = "V";       % or Bus color in the panel
G.MarkerSizeMode = "S";
G.Dimension = "3D";         % or Drawing in the panel
G.BusHeightMode = "V";      % or Bus height in the panel
```

- note: the class is `network.IEEE39Bus` (capital B; `network.IEEE39bus` is not found).
  The video does the lines with "in the panel" in the panel and then reads the property
  in the Command Window (e.g. `G.ColorMode` prints `ans = "P"`); the other line is typed.

## 09 GUI で編集して解析する

- file: `09-app-gui.mp4`
- poster: `09-app-gui.png`
- type: interactive (the window of the app, then the result window over it)
- JA: GUILDA のアプリで IEEE 14 母線系統を開き、ネットワーク図で母線 B009 の負荷をクリックして、モデルの GUI で有効電力 P を -0.295 から -0.6 に書き換えています。続けて Power flow のタブで潮流計算を実行し、Analyze result で結果の窓を開いています。操作はすべて MATLAB のコードとして下のログに残り、Export script でスクリプトに書き出せます。
- EN: The GUILDA app opens the IEEE 14-bus system; the load at bus B009 is clicked on the network diagram and its active power P is changed from -0.295 to -0.6 in the model GUI. The Power flow tab then runs the power flow, and Analyze result opens the result window. Every action is kept as MATLAB code in the log below, and Export script writes it out as a script.
- code:

```matlab
net = network.IEEE14bus();
h = GUILDA.launch_gui(net);
% the log of the session (the clicks in the app):
net.a_Bus{9}.a_Component{1}.tab_parameter.powerflow.P = -0.6;
[res_pf, flag_pf] = net.calculate_powerflow();
```

- note: the script runs the first two lines and clicks; the last two lines are what the
  log of the app shows after the clicks (the script checks that they are in it). Run
  after the first two lines, they make the same edit and power flow without the clicks.
