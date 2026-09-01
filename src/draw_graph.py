import sys
import networkx as nx
import matplotlib.pyplot as plt

if len(sys.argv) < 2:
    print("No adjacency data")
    sys.exit(1)

data = sys.argv[1]
matrix = []
for row_str in data.strip(";").split(";"):
    row = [int(x) for x in row_str.split(",")]
    matrix.append(row)

num_nodes = len(matrix)

G = nx.DiGraph()
G.add_nodes_from(range(num_nodes))

for i in range(num_nodes):
    for j in range(num_nodes):
        w = matrix[i][j]
        if w != 0 and w != 9999:
            G.add_edge(i, j, weight=w)

pos = nx.spring_layout(G, seed=42)

nx.draw(G, pos, with_labels=True, node_size=1500,
        node_color="skyblue", font_size=12, arrows=True)

edge_labels = nx.get_edge_attributes(G, 'weight')
nx.draw_networkx_edge_labels(G, pos, edge_labels=edge_labels, font_size=10)

plt.title("Graph Visualization")
plt.show()
