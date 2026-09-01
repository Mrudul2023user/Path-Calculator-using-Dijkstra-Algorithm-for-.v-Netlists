# Automated Dijkstra's Algorithm and Netlist Graph Analyzer

A hybrid **Tcl/Tk + Python** desktop tool that turns either a hand-entered
graph or a synthesized **Verilog netlist (`.v`)** into a computational graph
and runs **Dijkstra's shortest path algorithm** on it — with a GUI, live
results, and a plotted graph.

Tcl/Tk drives the interface and process control; Python (via
[NetworkX](https://networkx.org/) and [Matplotlib](https://matplotlib.org/))
does the graph construction, shortest-path computation, and visualization.
Tcl calls out to Python with `exec` and reads back the results.

> Built by Reniguntla Sai Mrudul, Dept. of Electronics and Communication
> Engineering (VLSI Design), VIT Chennai. The full write-up is in
> [`docs/paper/Research_Paper.docx`](docs/paper/Research_Paper.docx) and the
> presentation deck in
> [`docs/paper/Tutorial_Slides.pptx`](docs/paper/Tutorial_Slides.pptx).

---

## 1. What this project is

Post-synthesis, a digital circuit's netlist is really just a graph:
**module instances are nodes**, and the **nets (wires) connecting their
pins are edges**. EDA tools synthesize, simulate, and check timing on this
structure, but they don't give you an easy way to ask graph-theoretic
questions of it — e.g. *what's the shortest signal path between these two
modules?*

This project fills that gap. It has two modes, both of which end in the
same place: build a graph, run Dijkstra's algorithm on it, show the result.

| Mode | Input | What happens |
|---|---|---|
| **Direct Graph Entry** | Vertex count + an adjacency matrix you fill in via GUI | Builds a directed/undirected weighted graph and finds shortest paths from a source node |
| **Netlist Analysis** | A synthesized Verilog `.v` file | Regex-parses module instances and their net connections, builds a graph (module = node, net = edge), auto-detects the highest-degree "hub" node, and finds shortest paths from it (or from a node you choose) |

Every run produces both a **text result** (path + cost per node) and a
**Matplotlib plot** of the graph.

### Screenshots

**Choosing an input method** — Direct Graph Entry on the left, Netlist mode
on the right:

![Input method selection](docs/screenshots/01_input_method_selection.png)

**Direct Graph Entry** — enter a weighted adjacency matrix:

![Matrix entry](docs/screenshots/02_direct_entry_matrix.png)

Dijkstra's results, and the resulting graph plot:

| Text output | Graph plot |
|---|---|
| ![Dijkstra output](docs/screenshots/03_direct_entry_dijkstra_output.png) | ![Graph plot](docs/screenshots/04_direct_entry_graph_plot.png) |

**Netlist Analysis Mode** — extracted modules/nets on the left, Dijkstra's
results on the right, for the sample full-adder netlist in
[`examples/fa_asic1net.v`](examples/fa_asic1net.v):

![Netlist mode](docs/screenshots/05_netlist_mode_extraction_and_results.png)

The resulting circuit connectivity graph (hub node `g148__2398` in the
center):

![Netlist graph plot](docs/screenshots/06_netlist_mode_graph_plot.png)

---

## 2. How to use the application

### Prerequisites

- **Python 3.8+** with `pip`
- **Tcl/Tk 8.6+** with the `Tk` package available (`tclsh` and `wish`).
  - Debian/Ubuntu: `sudo apt install tcl tk`
  - macOS: `brew install tcl-tk`
  - Windows: install [ActiveTcl](https://www.activestate.com/products/tcl/)
    or Tcl/Tk from [tcl.tk](https://www.tcl.tk/software/tcltk/), which
    bundles a `python`-named interpreter isn't required — see note below.

### Install

```bash
git clone https://github.com/<your-username>/netlist-dijkstra-analyzer.git
cd netlist-dijkstra-analyzer
pip install -r requirements.txt
```

### Run

```bash
cd src
tclsh main.tcl
```

This opens the main window. From there:

1. **Choose an input method** — *Direct Graph Entry* or *Netlist (.v) File*
   — and click **Proceed**.

2. **Direct Graph Entry:**
   - Pick **Directed** or **Undirected**, enter the number of vertices, and
     click **Generate Matrix**.
   - Fill in the adjacency matrix: `n` = no connection (infinity), a number
     = edge weight, diagonal is fixed at `0`. For undirected graphs, enter
     each connection in both directions (`A→B` and `B→A`) with the same
     weight.
   - Click **Run Dijkstra's Algorithm (Matrix)**. A results window opens
     with the shortest path and cost to every node (from source node `0`),
     and a Matplotlib graph plot pops up alongside it.

3. **Netlist (.v) File:**
   - Click **Proceed**, then pick a `.v` file (try
     [`examples/fa_asic1net.v`](examples/fa_asic1net.v)).
   - Optionally type a **source node** (an instance name from the netlist).
     Leave it blank to default to the auto-detected hub node (the instance
     with the most connections).
   - Click **Extract Information From (.v) Netlist** to see the parsed
     modules and interconnections on the left.
   - Click **Run Dijkstra's Algorithm (Netlist)** to compute and display
     shortest paths on the right, and pop up the graph plot.

### A note on the Python interpreter

`src/main.tcl` calls out to Python with `exec`. It auto-selects `python` on
Windows and `python3` everywhere else (see the `pythonCmd` variable near the
top of the file) — if your system uses a different alias, edit that one
line.

---

## 3. Project structure

```
netlist-dijkstra-analyzer/
├── README.md
├── LICENSE
├── requirements.txt
├── .gitignore
├── src/
│   ├── main.tcl                     # Tk GUI + process control (entry point)
│   ├── draw_graph.py                # Plots a graph from a matrix (Direct mode)
│   ├── draw_graph_direct.py         # Runs Dijkstra on a matrix, prints paths (Direct mode)
│   ├── process1_verilog_parser.py   # Parses a .v netlist -> graph, prints modules/nets
│   ├── process2_verilog_parser.py   # Re-parses + runs Dijkstra on the netlist graph
│   └── draw_graph_netlist.py        # Plots the netlist graph (reads the saved graph)
├── examples/
│   └── fa_asic1net.v                # Sample synthesized full-adder netlist
└── docs/
    ├── screenshots/                 # GUI screenshots used above
    └── paper/
        ├── Research_Paper.docx      # Full write-up (methodology, results)
        └── Tutorial_Slides.pptx     # Presentation deck
```

### How the pieces talk to each other

```
main.tcl (GUI)
   │
   ├─ Direct Graph Entry ──▶ exec draw_graph_direct.py <matrix>  (prints shortest paths)
   │                     └─▶ exec draw_graph.py <matrix>          (plots the graph)
   │
   └─ Netlist Analysis   ──▶ exec process1_verilog_parser.py <file.v>   (prints modules/nets)
                         └─▶ exec process2_verilog_parser.py <file.v> <source>
                                 │  prints shortest paths, then pickles the graph to
                                 │  graph_temp.gpickle + graph_source.txt
                                 ▼
                             exec draw_graph_netlist.py   (loads the pickle, plots it)
```

`process2_verilog_parser.py` and `draw_graph_netlist.py` hand off state
through two small files written to the working directory
(`graph_temp.gpickle`, `graph_source.txt`) rather than a shared argument —
these are regenerated on every run and are gitignored.

---

## 4. Known limitations / future work

These are called out in the research paper's conclusion as directions for
extension:

- The netlist parser currently uses regex over the Verilog text, so it
  expects a flattened, single-module netlist in the `module inst (.port
  (net), ...);` instantiation style shown in `examples/fa_asic1net.v`
  (typical of post-synthesis output from tools like Cadence Genus,
  Synopsys Design Compiler, or Xilinx Vivado). Hierarchical or heavily
  macro'd netlists aren't handled.
- Edge weights in Netlist Analysis Mode default to `1` for every net; there's
  no timing/delay-aware weighting yet.
- Only Dijkstra is implemented. The paper notes Bellman–Ford and
  Floyd–Warshall as natural next algorithms (for negative weights and
  all-pairs paths, respectively).

## License

MIT — see [LICENSE](LICENSE).
