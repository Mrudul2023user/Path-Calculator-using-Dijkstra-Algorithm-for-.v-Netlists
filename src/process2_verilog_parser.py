#!/usr/bin/env python3
import re
import sys
import networkx as nx
import pickle

# === Step 8: Inputs from Tcl ===
if len(sys.argv) < 3:
    print("Usage: process2_verilog_parser.py <filename.v> <source_node>")
    sys.exit(1)

filename = sys.argv[1]
source = sys.argv[2].strip()

# --- Rebuild the graph (Steps 2–5) ---
try:
    with open(filename, "r") as f:
        verilog = f.read()
except FileNotFoundError:
    print(f"Error: File '{filename}' not found.")
    sys.exit(1)

verilog = re.sub(r"//.*", "", verilog)
verilog = re.sub(r"/\*.*?\*/", "", verilog, flags=re.S)
verilog = "\n".join(line.strip() for line in verilog.splitlines() if line.strip())

instance_pattern = re.compile(r'\b(\w+)\s+(\w+)\s*\(([^;]+)\);')
connections_pattern = re.compile(r'\.(\w+)\s*\(\s*(\w+)\s*\)')

instances = {}
for cell_type, inst_name, ports in instance_pattern.findall(verilog):
    if cell_type in {"module", "endmodule"}:
        continue
    pins = dict(connections_pattern.findall(ports))
    instances[inst_name] = {"type": cell_type, "pins": pins}

if not instances:
    print("No module instances found.")
    sys.exit(0)

net_to_instances = {}
for inst, data in instances.items():
    for net in data["pins"].values():
        net_to_instances.setdefault(net, []).append(inst)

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

# === Step 8: Run Dijkstra ===
hub_node = max(G.degree, key=lambda x: x[1])[0]
if source == "" or source == "hub_node" or source not in G.nodes():
    source = hub_node

print(f"Selected source node for Dijkstra: {source}\n")
print("After Running Dijkstra's Algorithm the results are\n")

node_list = list(G.nodes())
node_to_index = {node: idx for idx, node in enumerate(node_list)}

lengths, paths = nx.single_source_dijkstra(G, source=source, weight='weight')

for target in node_list:
    path_nodes = paths[target]
    path_indices = [str(node_to_index[n]) for n in path_nodes]
    path_str = " -> ".join(path_indices)
    print(f"Shortest path to node {node_to_index[target]}: {path_str} (Cost: {lengths[target]})")

# Save graph data for separate drawing script
with open("graph_temp.gpickle", "wb") as f:
    pickle.dump(G, f)
with open("graph_source.txt", "w") as f:
    f.write(source)