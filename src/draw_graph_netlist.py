#!/usr/bin/env python3
import networkx as nx
import matplotlib.pyplot as plt
import pickle

# Load saved graph and source info
try:
    with open("graph_temp.gpickle", "rb") as f:
        G = pickle.load(f)
    with open("graph_source.txt", "r") as f:
        source = f.read().strip()
except Exception as e:
    print(f"Error loading graph data: {e}")
    sys.exit(1)

# === Step 9: Visualize ===
plt.figure(figsize=(8, 6))
pos = nx.spring_layout(G, seed=42)
nx.draw(
    G, pos,
    with_labels=True,
    node_color='lightgreen',
    node_size=1800,
    font_size=9,
    font_weight='bold',
    edge_color='gray'
)
edge_labels = nx.get_edge_attributes(G, 'net')
nx.draw_networkx_edge_labels(G, pos, edge_labels=edge_labels, font_color='red', font_size=8)
plt.title(f"Circuit Module Interconnection Graph (Source: {source})", fontsize=12, fontweight='bold')
plt.margins(0.2)
plt.show()