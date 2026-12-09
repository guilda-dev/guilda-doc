// The usage manual in _GUILDAtutorial: Step 0 (Main.mlx, the table of contents that
// GUILDA.tutorial() opens, which also lists the hands-on courses) and Steps 1-12, one Live Script per feature, in reading order;
// rendered by renderTutorials() in index.html.
// tutorialIndex: Step 0, shown above the list. tutorialData: one row per Step.
// step: Step number; file: path under _GUILDAtutorial; title/summary: one line each, *_ja for Japanese.
// analyses (optional): the analyses the Step is about, "pf", "opf", "cpf", "ode" (time simulation) or
// "lin" (linearization); the row takes the colour of the first and a label for each (style.css, .an-*).
// Steps on models, controllers, figures, settings and data have none.
// The command shown is GUILDA.tutorial("Step<step>"), e.g. GUILDA.tutorial("Step5"). The rows have no GIF; Step 0 shows the
// one GIF of the list, images/tutorial/main.gif (Main.mlx scrolled from top to bottom).
const tutorialIndex = {
  step: "0",
  file: "Main.mlx",
  title: "Table of contents",
  title_ja: "目次",
  summary: "Lists Steps 1-12 with a line on each, suggests where to start, and lists the hands-on courses. GUILDA.tutorial() opens it.",
  summary_ja: "Step1〜12 を一言の説明つきで並べ、どこから読めばよいかを案内し、ハンズオンも並べます。GUILDA.tutorial() で開けます。"
};

const tutorialData = [
  {
    step: "1",
    file: "Step1_BuildNetwork.mlx",
    title: "Network and components",
    title_ja: "系統と機器",
    summary: "Load a bundled network, or build one from buses, branches and components chosen by Key; choose the slack bus, then add, replace and remove components.",
    summary_ja: "同梱の系統を読み込むか、Key で選んだ母線・ブランチ・機器から組み立てます。Slack 母線を決め、機器を追加・置き換え・取り外しします。"
  },
  {
    step: "2",
    file: "Step2_ComponentController.mlx",
    title: "Controllers",
    title_ja: "制御器",
    summary: "Choose controllers by Key, then add, replace and remove local controllers (AVR, PSS, governor) and global controllers (AGC).",
    summary_ja: "Key で制御器を選び、ローカル制御器（AVR・PSS・ガバナ）とグローバル制御器（AGC）を付け外しします。"
  },
  {
    step: "3",
    file: "Step3_NetworkData.mlx",
    title: "Reading and editing network data",
    title_ja: "系統データの見方と編集",
    summary: "Get buses, branches, components and controllers by number or tag, and read and write their parameters and equilibrium values.",
    summary_ja: "母線・ブランチ・機器・制御器を番号やタグで取り出し、パラメータと平衡点の値を読み書きします。"
  },
  {
    step: "4",
    file: "Step4_PowerFlow.mlx",
    analyses: ["pf"],
    title: "Power flow",
    title_ja: "潮流計算",
    summary: "Check the power-flow conditions, run calculate_powerflow with its options, and read ResultPF as tables and figures.",
    summary_ja: "潮流計算の条件を確かめ、calculate_powerflow をオプションつきで実行し、結果 ResultPF を表と図で読みます。"
  },
  {
    step: "5",
    file: "Step5_SimulationScenario.mlx",
    analyses: ["ode"],
    title: "Simulation scenarios",
    title_ja: "時間シミュレーションの条件",
    summary: "Create a scenario, add faults, branch openings, trips, offsets and inputs, and edit, copy and save it.",
    summary_ja: "シナリオを作り、地絡・ブランチの開放・解列・状態のずれ・入力を加え、書き換え・コピー・保存します。"
  },
  {
    step: "6",
    file: "Step6_SimulationResult.mlx",
    analyses: ["ode"],
    title: "Simulation results",
    title_ja: "シミュレーションの結果",
    summary: "Set the options of simulate and take the time series, variables and controller signals out of ResultODE.",
    summary_ja: "simulate のオプションを指定し、結果 ResultODE から時系列・変数・制御器の信号を取り出します。"
  },
  {
    step: "7",
    file: "Step7_Visualization.mlx",
    title: "Visualization",
    title_ja: "可視化",
    summary: "Draw network diagrams, power-flow figures, time responses and the spring-mass model, and restyle them through the figure object.",
    summary_ja: "系統図、潮流の図、時間応答、ばね質点モデルを描き、図のオブジェクトで見た目を変えます。"
  },
  {
    step: "8",
    file: "Step8_Linearization.mlx",
    analyses: ["lin"],
    title: "Approximate linearization",
    title_ja: "近似線形化",
    summary: "Linearize with get_sys, choose the model type, inputs and outputs, plot the eigenvalues and linearize parts of the network.",
    summary_ja: "get_sys で線形化し、モデルの形・入力・出力を選び、固有値を描き、系統の一部を線形化します。"
  },
  {
    step: "9",
    file: "Step9_OptimalPowerFlow.mlx",
    analyses: ["opf"],
    title: "Optimal power flow",
    title_ja: "最適潮流計算",
    summary: "Set costs and constraints, run ELD, DC OPF and AC OPF, and read the binding constraints and the LMP.",
    summary_ja: "費用と制約を設定して ELD・DC OPF・AC OPF を解き、効いている制約と LMP を読みます。"
  },
  {
    step: "10",
    file: "Step10_ContinuationPowerFlow.mlx",
    analyses: ["cpf"],
    title: "Continuation power flow",
    title_ja: "連続潮流計算",
    summary: "Run calculate_continuation_powerflow, read ResultCPF, plot the PV curve and handle the operating limits.",
    summary_ja: "calculate_continuation_powerflow を実行し、ResultCPF を読み、PV カーブを描き、運転制約を扱います。"
  },
  {
    step: "11",
    file: "Step11_Setting.mlx",
    title: "Settings",
    title_ja: "設定",
    summary: "Read the default options with GUILDA.config, change them with GUILDA.setting, and override them in a call.",
    summary_ja: "既定のオプションを GUILDA.config で読み、GUILDA.setting で変え、呼び出しごとに上書きします。"
  },
  {
    step: "12",
    file: "Step12_DataIO.mlx",
    title: "Data import and export",
    title_ja: "データの入出力",
    summary: "Export a network and its scenarios to a folder, import it again or from MATPOWER, and export the results.",
    summary_ja: "系統モデルとシナリオをフォルダに書き出して読み込み直し、MATPOWER からも読み込み、結果を書き出します。"
  }
];

// Reference material in _GUILDAtutorial, listed under the Steps.
// file: path under _GUILDAtutorial (a folder ends with "/"); title/summary: *_ja for Japanese;
// page (optional): the page name of GUILDA.tutorial; a row with it shows GUILDA.tutorial("<page>"),
// a row without it shows the path.
const tutorialReferenceData = [
  {
    file: "Supplement_CheetSheet.mlx",
    page: "CheatSheet",
    title: "Command cheat sheet",
    title_ja: "コマンド早見表",
    summary: "The common commands, from defining a network to linearization, on one page.",
    summary_ja: "系統モデルの定義から近似線形化まで、よく使うコマンドを一つにまとめています。"
  },
  {
    file: "Supplement_Tools.mlx",
    page: "Tools",
    title: "Useful tools",
    title_ja: "便利な機能",
    summary: "Show a summary of the network in tables, search the classes, and find where to start a new model.",
    summary_ja: "系統モデルの概要を表で一覧する方法と、クラスの検索を紹介し、新しいモデルを作るときの手がかりを示します。"
  },
  {
    file: "ClassManual/",
    title: "Model manuals",
    title_ja: "モデルの解説",
    summary: "The models of branches, buses, generators, loads and controllers such as the AGC and LQR.",
    summary_ja: "ブランチ、母線、発電機、負荷、AGC や LQR などの制御器のモデルを解説します。"
  }
];

// Hands-on courses in _GUILDAtutorial, listed under the Steps: one folder per course with four
// Live Scripts (Stage1_Task, Stage2_Learn, Stage3_Explore, Stage4_Solve), run in order.
// folder: folder under _GUILDAtutorial; title/summary: *_ja for Japanese;
// stages: what each Stage does and its run time, as in the table of Stage1_Task.mlx.
// analyses: the analyses the course runs (as for the Steps above), the main one first.
// The command shown, GUILDA.tutorial("<folder without HandsOn->"), opens Stage1_Task.mlx of the
// folder; GUILDA.tutorial("<name>", Stage=N) opens Stage N.
const tutorialHandsOnStageNames = [
  { en: "Task", ja: "課題" },
  { en: "Learn", ja: "使い方を学ぶ" },
  { en: "Explore", ja: "感触をつかむ" },
  { en: "Solve", ja: "課題を解く" }
];

const tutorialHandsOnData = [
  {
    folder: "HandsOn-TransientStability",
    analyses: ["ode"],
    title: "Transient stability and fault clearing time",
    title_ja: "過渡安定度と故障除去時間",
    summary: "On the IEEE 9-bus system, find the critical clearing time of a three-phase fault on a line by bisection with time simulations. Then compare remedies that raise it to 0.20 s or more: generator output, inertia, AVR gain with output limits, and an extra circuit.",
    summary_ja: "IEEE 9 母線系統で、送電線の三相地絡の臨界除去時間を、時間シミュレーションと二分法で求めます。そのうえで、発電機の出力、慣性、出力を制限した AVR のゲイン、回線の追加の各対策で、臨界除去時間を 0.20 秒以上にできるかを比べます。",
    stages: [
      { text: "The network, the fault and the task", text_ja: "対象の系統と事故、課題", time: "15 s", time_ja: "15 秒" },
      { text: "Fault scenario, time simulation, out-of-step check, changing parameters", text_ja: "事故のシナリオ、時間シミュレーション、脱調の判定、パラメータの変更", time: "15 s", time_ja: "15 秒" },
      { text: "Vary the clearing time, fault point and load; find the critical clearing time by bisection", text_ja: "除去時間、事故点、負荷の大きさを変え、臨界除去時間を二分法で求めます", time: "3 min", time_ja: "3 分" },
      { text: "Find the critical clearing time with each remedy and compare", text_ja: "対策ごとに臨界除去時間を求めて比べます", time: "2 min", time_ja: "2 分" }
    ]
  },
  {
    folder: "HandsOn-RenewableFrequency",
    analyses: ["ode", "pf"],
    title: "Renewables and frequency",
    title_ja: "再エネ導入と周波数",
    summary: "On the IEEJ EAST 10-machine system at night, replace synchronous generators by grid-following inverters and see how far the frequency falls after a load step. Then vary the virtual inertia M and droop R of grid-forming inverters (VSG) to keep the lowest frequency at 49.8 Hz or above, a criterion set for this course.",
    summary_ja: "電気学会 EAST 10 機系統の夜間断面で、同期発電機をグリッドフォローイングインバータに置き換え、負荷が増えたあとの周波数の落ち込みを調べます。そのうえで、グリッドフォーミングインバータ（VSG）の仮想慣性 M と垂下特性 R を変え、周波数の最下点を 49.8 Hz 以上に保ちます。49.8 Hz は、このハンズオンで決めた基準です。",
    stages: [
      { text: "The network, the disturbance and the task", text_ja: "対象の系統と外乱、課題", time: "15 s", time_ja: "15 秒" },
      { text: "Replacing components, load-step scenario, center-of-inertia frequency, computing the indices", text_ja: "機器の置き換え、負荷の増加のシナリオ、周波数（慣性中心）の取り出し、指標の求め方", time: "10 s", time_ja: "10 秒" },
      { text: "Vary the inverter share, the load step and the governor margin", text_ja: "インバータ電源の割合、負荷の増え方、ガバナの余裕を変えます", time: "1 min", time_ja: "1 分" },
      { text: "Vary the virtual inertia and droop of grid-forming inverters (VSG) and compare", text_ja: "グリッドフォーミングインバータ（VSG）の仮想慣性と垂下特性を変えて比べます", time: "1 min", time_ja: "1 分" }
    ]
  },
  {
    folder: "HandsOn-RetrofitStability",
    analyses: ["ode", "lin"],
    title: "Retrofit control and stability",
    title_ja: "レトロフィット制御と安定性",
    summary: "On the IEEE 68-bus system, add controllers designed from one generator alone to 13 generators one by one. LQR controllers make the system unstable from the second one; retrofit controllers leave every eigenvalue of the system in place however many are added, and damp the swing after a field-voltage disturbance more with each one. They do not act on a bus fault.",
    summary_ja: "IEEE 68 母線系統の 13 台の発電機に、その発電機のモデルだけで設計した制御器を 1 台ずつ付け加えます。LQR 制御器は 2 台目から系統を不安定にします。レトロフィット制御器は、何台付けても系統の固有値を動かさず、界磁電圧の外乱のあとの揺れを、付けるたびに小さくします。母線の地絡には働きません。",
    stages: [
      { text: "The network, the two disturbances, the L2 norm of the swing and the task", text_ja: "対象の系統と 2 つの外乱、揺れの評価、課題", time: "30 s", time_ja: "30 秒" },
      { text: "Disturbance scenarios, L2 norm, eigenvalues, attaching LQR and retrofit controllers", text_ja: "外乱のシナリオ、L2 ノルム、固有値、LQR 制御器とレトロフィット制御器の付け方", time: "10 s", time_ja: "10 秒" },
      { text: "Vary the fault point; add LQR controllers one by one", text_ja: "地絡の場所を変え、LQR 制御器を 1 台ずつ増やします", time: "1.5 min", time_ja: "1.5 分" },
      { text: "Add retrofit controllers one by one, choose your own set of generators, and compare with LQR", text_ja: "レトロフィット制御器を 1 台ずつ増やし、付ける発電機の組合せを選んで、LQR 制御器と比べます", time: "2.5 min", time_ja: "2.5 分" }
    ]
  }
];
