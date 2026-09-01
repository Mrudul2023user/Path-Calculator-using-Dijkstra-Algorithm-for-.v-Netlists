import networkx as nx
import sys

# -----------------------------
# Config
# -----------------------------
graph_type = "directed"
source_node = 0

# -----------------------------
# Read adjacency data from args
# -----------------------------
if len(sys.argv) < 2:
    print("❌ No adjacency data provided.")
    sys.exit(1)

data = sys.argv[1]
matrix = []
for row_str in data.strip(";").split(";"):
    row = [int(x) for x in row_str.split(",")]
    matrix.append(row)

num_nodes = len(matrix)

# -----------------------------
# Create graph
# -----------------------------
G = nx.DiGraph() if graph_type == "directed" else nx.Graph()
G.add_nodes_from(range(num_nodes))

for i in range(num_nodes):
    for j in range(num_nodes):
        w = matrix[i][j]
        if w != 0 and w != 9999:
            G.add_edge(i, j, weight=w)

# -----------------------------
# Run Dijkstra’s Algorithm
# -----------------------------
distances, paths = nx.single_source_dijkstra(G, source=source_node, weight='weight')

# -----------------------------
# Print Clean Output
# -----------------------------
print("Running Dijkstra's Algorithm...\n")

for target, dist in distances.items():
    path_str = " -> ".join(map(str, paths[target]))
    print(f"Shortest path to node {target}: {path_str} (Cost: {dist})")
