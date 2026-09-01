#!/usr/bin/env python3
import re
import sys
import networkx as nx

# === Step 1: Input Verilog filename (from Tcl argument) ===
if len(sys.argv) < 2:
    print("Usage: extract_netlist_info.py <filename.v>")
    sys.exit(1)

filename = sys.argv[1]

try:
    with open(filename, "r") as f:
        verilog = f.read()
except FileNotFoundError:
    print(f"Error: File '{filename}' not found.")
    sys.exit(1)

# === Step 2: Clean the Verilog netlist ===
verilog = re.sub(r"//.*", "", verilog)
verilog = re.sub(r"/\*.*?\*/", "", verilog, flags=re.S)
verilog = "\n".join(line.strip() for line in verilog.splitlines() if line.strip())

# === Step 3: Extract instances and connections ===
instance_pattern = re.compile(r'\b(\w+)\s+(\w+)\s*\(([^;]+)\);')
connections_pattern = re.compile(r'\.(\w+)\s*\(\s*(\w+)\s*\)')

instances = {}
for cell_type, inst_name, ports in instance_pattern.findall(verilog):
    if cell_type in {"module", "endmodule"}:
        continue
    pins = dict(connections_pattern.findall(ports))
    instances[inst_name] = {"type": cell_type, "pins": pins}

if not instances:
    print("No module instances found in the provided Verilog file.")
    sys.exit(0)

# === Step 4: Map nets to connected instances ===
net_to_instances = {}
for inst, data in instances.items():
    for net in data["pins"].values():
        net_to_instances.setdefault(net, []).append(inst)

# === Step 5: Build the graph ===
G = nx.Graph()
for inst, data in instances.items():
    G.add_node(inst, type=data["type"])

ignored_nets = {"clk", "reset"}

for net, connected in net_to_instances.items():
    if net in ignored_nets:
        continue
    if len(connected) > 1:
        for i in range(len(connected)):
            for j in range(i + 1, len(connected)):
                G.add_edge(connected[i], connected[j], net=net, weight=1)

# === Step 6: Print extracted info ===
print("=== Extracted Modules (Nodes) ===\n")
for n, d in G.nodes(data=True):
    print(f"{n} ({d['type']})")
print(f"\nTotal Modules :- {G.number_of_nodes()}")

print("\n=== Interconnections (Edges) ===")
for u, v, d in G.edges(data=True):
    print(f"{u}  <-->  {v} via net '{d['net']}'")
print(f"\nTotal Interconnections :- {G.number_of_edges()}")

# === Step 7: Auto-detect hub ===
hub_node = max(G.degree, key=lambda x: x[1])[0]
print(f"\nDetected hub node (highest degree) :- {hub_node}")

print("\nAvailable nodes for Dijkstra’s algorithm are")
for i, node in enumerate(G.nodes()):
    print(f"{i}: {node}")