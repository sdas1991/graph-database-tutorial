# Module 7 — Advanced Concepts

**Welcome to Module 7!** 🚀

Explore advanced graph database concepts including knowledge graphs, graph embeddings, and Graph Neural Networks.

---

## 📖 Table of Contents

1. [Knowledge Graphs & Ontologies](#1-knowledge-graphs--ontologies)
2. [Graph Algorithms](#2-graph-algorithms)
3. [Graph Embeddings (Node2Vec)](#3-graph-embeddings-node2vec)
4. [Graph Neural Networks (GNNs)](#4-graph-neural-networks-gnns)
5. [Temporal Graphs](#5-temporal-graphs)
6. [Real-World Case Studies](#6-real-world-case-studies)

---

## 1. Knowledge Graphs & Ontologies

### 1.1 What is a Knowledge Graph?

A **knowledge graph** represents entities and their semantic relationships with explicit meaning.

**Examples:**
- **Google Knowledge Graph** - Powers search results
- **Wikidata** - Structured data from Wikipedia
- **Medical Knowledge Graphs** - Drug interactions, diseases

### 1.2 Ontology Basics

**Ontology:** A formal representation of knowledge with defined concepts and relationships.

```cypher
// Hierarchical ontology
CREATE (animal:Class {name: "Animal"})
CREATE (mammal:Class {name: "Mammal"})
CREATE (dog:Class {name: "Dog"})
CREATE (labrador:Class {name: "Labrador"})

CREATE (mammal)-[:SUBCLASS_OF]->(animal)
CREATE (dog)-[:SUBCLASS_OF]->(mammal)
CREATE (labrador)-[:SUBCLASS_OF]->(dog)

// Instances
CREATE (buddy:Individual {name: "Buddy"})
CREATE (buddy)-[:INSTANCE_OF]->(labrador)
```

### 1.3 Semantic Relationships

```cypher
// Semantic triples (Subject-Predicate-Object)
CREATE (einstein:Person {name: "Albert Einstein"})
CREATE (relativity:Theory {name: "Theory of Relativity"})
CREATE (physics:Field {name: "Physics"})

CREATE (einstein)-[:DEVELOPED]->(relativity)
CREATE (relativity)-[:BELONGS_TO]->(physics)
CREATE (einstein)-[:EXPERT_IN]->(physics)
```

### 1.4 RDFS/OWL Concepts in Property Graphs

```cypher
// Classes and properties
CREATE (:Class {name: "Person", properties: ["name", "birthDate", "email"]})
CREATE (:Class {name: "Organization", properties: ["name", "founded"]})

// Property relationships
MATCH (person:Class {name: "Person"}), (org:Class {name: "Organization"})
CREATE (person)-[:WORKS_FOR {cardinality: "many-to-one"}]->(org)
```

### 1.5 Knowledge Graph Queries

```cypher
// Infer transitive relationships
MATCH path = (entity)-[:SUBCLASS_OF*]->(root:Class)
WHERE NOT (root)-[:SUBCLASS_OF]->()
RETURN entity.name, root.name, length(path) AS depth;

// Find all ancestors
MATCH (labrador:Class {name: "Labrador"})-[:SUBCLASS_OF*]->(ancestor)
RETURN ancestor.name;

// Reasoning: If A is subclass of B, and B has property P, then A has property P
MATCH (specific:Class)-[:SUBCLASS_OF*]->(general:Class)
WHERE specific.name = "Labrador"
RETURN specific.name, collect(general.properties) AS inheritedProperties;
```

---

## 2. Graph Algorithms

### 2.1 Graph Data Science Library (GDS)

```cypher
// Install Neo4j GDS plugin
// https://neo4j.com/docs/graph-data-science/current/

// Create in-memory graph projection
CALL gds.graph.project(
  'myGraph',
  'Person',
  'KNOWS'
);
```

### 2.2 PageRank

**Use case:** Identify influential nodes

```cypher
// Run PageRank
CALL gds.pageRank.stream('myGraph')
YIELD nodeId, score
RETURN gds.util.asNode(nodeId).name AS person, score
ORDER BY score DESC
LIMIT 10;

// Write results back to graph
CALL gds.pageRank.write('myGraph', {
  writeProperty: 'pageRank'
});
```

### 2.3 Community Detection (Louvain)

**Use case:** Find groups/clusters

```cypher
// Detect communities
CALL gds.louvain.stream('myGraph')
YIELD nodeId, communityId
RETURN communityId, collect(gds.util.asNode(nodeId).name) AS members
ORDER BY size(members) DESC;
```

### 2.4 Centrality Algorithms

```cypher
// Betweenness Centrality (bridges in network)
CALL gds.betweenness.stream('myGraph')
YIELD nodeId, score
RETURN gds.util.asNode(nodeId).name, score
ORDER BY score DESC;

// Closeness Centrality (how close to all other nodes)
CALL gds.closeness.stream('myGraph')
YIELD nodeId, score
RETURN gds.util.asNode(nodeId).name, score
ORDER BY score DESC;

// Degree Centrality (most connected)
CALL gds.degree.stream('myGraph')
YIELD nodeId, score
RETURN gds.util.asNode(nodeId).name, score
ORDER BY score DESC;
```

### 2.5 Pathfinding

```cypher
// Shortest Path (weighted)
MATCH (start:Location {name: "NYC"}), (end:Location {name: "LA"})
CALL gds.shortestPath.dijkstra.stream('locationGraph', {
  sourceNode: start,
  targetNode: end,
  relationshipWeightProperty: 'distance'
})
YIELD path
RETURN path;

// All Shortest Paths
CALL gds.allShortestPaths.stream('myGraph')
YIELD sourceNodeId, targetNodeId, distance
RETURN gds.util.asNode(sourceNodeId).name AS from,
       gds.util.asNode(targetNodeId).name AS to,
       distance;
```

---

## 3. Graph Embeddings (Node2Vec)

### 3.1 What are Graph Embeddings?

**Graph embedding:** Represent nodes as vectors in low-dimensional space while preserving graph structure.

**Use cases:**
- Node classification
- Link prediction
- Graph similarity
- Machine learning on graphs

### 3.2 Node2Vec Algorithm

**Concept:** Random walks through graph to learn node representations

```cypher
// Run Node2Vec
CALL gds.node2vec.stream('myGraph', {
  embeddingDimension: 128,
  walkLength: 10,
  iterations: 5
})
YIELD nodeId, embedding
RETURN gds.util.asNode(nodeId).name AS person, embedding
LIMIT 10;

// Write embeddings to database
CALL gds.node2vec.write('myGraph', {
  embeddingDimension: 128,
  writeProperty: 'embedding'
});
```

### 3.3 Using Embeddings for ML

```python
# Python example with embeddings
from neo4j import GraphDatabase
import numpy as np
from sklearn.cluster import KMeans

driver = GraphDatabase.driver("bolt://localhost:7687", auth=("neo4j", "password"))

# Get embeddings
with driver.session() as session:
    result = session.run("""
        MATCH (p:Person)
        WHERE p.embedding IS NOT NULL
        RETURN p.name AS name, p.embedding AS embedding
    """)

    nodes = []
    embeddings = []
    for record in result:
        nodes.append(record["name"])
        embeddings.append(record["embedding"])

# Cluster nodes based on embeddings
embeddings_array = np.array(embeddings)
kmeans = KMeans(n_clusters=3)
clusters = kmeans.fit_predict(embeddings_array)

for node, cluster in zip(nodes, clusters):
    print(f"{node} -> Cluster {cluster}")
```

### 3.4 Link Prediction

```cypher
// Predict missing relationships
MATCH (a:Person), (b:Person)
WHERE a <> b AND NOT (a)-[:KNOWS]-(b)
WITH a, b,
     gds.similarity.cosine(a.embedding, b.embedding) AS similarity
WHERE similarity > 0.8
RETURN a.name, b.name, similarity
ORDER BY similarity DESC
LIMIT 10;
```

---

## 4. Graph Neural Networks (GNNs)

### 4.1 What are GNNs?

**Graph Neural Networks:** Deep learning models that operate on graph-structured data.

**Key idea:** Learn node representations by aggregating information from neighbors.

### 4.2 GNN Architecture

```
Input Graph → GNN Layers → Node Embeddings → Task-specific Head

GNN Layer:
1. Aggregate neighbor features
2. Update node representation
3. Repeat for multiple layers
```

### 4.3 Use Cases

1. **Node Classification** - Predict node labels (fraud detection)
2. **Link Prediction** - Predict missing edges (recommendations)
3. **Graph Classification** - Classify entire graphs (molecule properties)
4. **Node Regression** - Predict continuous values (user engagement score)

### 4.4 Practical GNN with PyTorch Geometric

```python
# Install: pip install torch torch-geometric

import torch
from torch_geometric.data import Data
from torch_geometric.nn import GCNConv

# Create graph data
edge_index = torch.tensor([
    [0, 1, 1, 2],  # source nodes
    [1, 0, 2, 1]   # target nodes
], dtype=torch.long)

x = torch.tensor([
    [1.0, 0.5],  # Node 0 features
    [0.8, 0.3],  # Node 1 features
    [0.2, 0.9]   # Node 2 features
], dtype=torch.float)

data = Data(x=x, edge_index=edge_index)

# Simple GCN model
class GCN(torch.nn.Module):
    def __init__(self):
        super(GCN, self).__init__()
        self.conv1 = GCNConv(2, 16)
        self.conv2 = GCNConv(16, 8)

    def forward(self, data):
        x, edge_index = data.x, data.edge_index
        x = self.conv1(x, edge_index)
        x = torch.relu(x)
        x = self.conv2(x, edge_index)
        return x

model = GCN()
embeddings = model(data)
print(embeddings)
```

### 4.5 GNN for Fraud Detection

```python
# Fraud detection with GNN
class FraudDetectionGNN(torch.nn.Module):
    def __init__(self, in_channels, hidden_channels, out_channels):
        super().__init__()
        self.conv1 = GCNConv(in_channels, hidden_channels)
        self.conv2 = GCNConv(hidden_channels, hidden_channels)
        self.classifier = torch.nn.Linear(hidden_channels, out_channels)

    def forward(self, x, edge_index):
        x = self.conv1(x, edge_index).relu()
        x = self.conv2(x, edge_index).relu()
        return self.classifier(x)

# Predict fraud probability
model = FraudDetectionGNN(in_channels=10, hidden_channels=64, out_channels=1)
fraud_scores = torch.sigmoid(model(data.x, data.edge_index))
```

---

## 5. Temporal Graphs

### 5.1 Modeling Time in Graphs

```cypher
// Time-stamped relationships
CREATE (alice:Person {name: "Alice"})
CREATE (bob:Person {name: "Bob"})
CREATE (alice)-[:KNOWS {from: date("2020-01-01"), to: date("2022-12-31")}]->(bob)

// Time-series events
CREATE (alice)-[:LOGGED_IN {timestamp: datetime("2024-03-15T10:30:00")}]->(system:System)
```

### 5.2 Temporal Queries

```cypher
// Find relationships active at specific time
MATCH (a)-[r:KNOWS]->(b)
WHERE r.from <= date("2021-06-01") <= r.to
RETURN a.name, b.name

// Find recent activity
MATCH (u:User)-[r:LOGGED_IN]->(s:System)
WHERE r.timestamp > datetime() - duration('P7D')
RETURN u.name, count(r) AS loginCount
ORDER BY loginCount DESC

// Time-based aggregation
MATCH (u:User)-[t:TRANSACTION]->(m:Merchant)
WHERE t.timestamp >= datetime() - duration('P30D')
WITH date(t.timestamp) AS day, sum(t.amount) AS dailyTotal
RETURN day, dailyTotal
ORDER BY day
```

---

## 6. Real-World Case Studies

### 6.1 LinkedIn - Social Graph

**Scale:** 900M+ users, 50B+ connections

**Architecture:**
- Distributed graph (partitioned by user)
- Real-time friend recommendations
- Path queries for "how you're connected"

**Key techniques:**
- Follower count caching
- Sampling for large-degree nodes
- Precomputed 2nd-degree connections

### 6.2 PayPal - Fraud Detection

**Use case:** Detect fraudulent transactions

**Model:**
```
(Account)-[:USES]->(Device)
(Account)-[:HAS_ADDRESS]->(Address)
(Account)-[:TRANSACTION]->(Merchant)
```

**Algorithms:**
- Community detection (fraud rings)
- Pattern matching (suspicious sequences)
- Graph-based risk scoring

### 6.3 Google - Knowledge Graph

**Scale:** 500B+ facts

**Applications:**
- Search result enrichment
- Question answering
- Entity disambiguation

**Technologies:**
- RDF triples
- Freebase integration
- Schema.org ontologies

### 6.4 Netflix - Recommendation Graph

**Model:**
```
(User)-[:WATCHED]->(Title)
(User)-[:RATED]->(Title)
(Title)-[:SIMILAR_TO]->(Title)
(Actor)-[:ACTS_IN]->(Title)
```

**Algorithms:**
- Collaborative filtering
- Personalized PageRank
- Deep learning on embeddings

---

## 🎯 Advanced Project Ideas

1. **Build a knowledge graph** from Wikipedia dumps
2. **Implement Node2Vec** and visualize embeddings in 2D
3. **Train a GNN** for link prediction
4. **Build a temporal graph** to track relationship changes over time
5. **Implement a fraud detection system** using graph algorithms

---

## 🔁 Practice Assignment

**Implement PageRank from scratch:**

Write a Cypher query that implements the PageRank algorithm iteratively (without GDS library).

---

## 🚀 Stretch Task

**Research paper implementation:**

Choose a graph ML paper and implement it:
- GraphSAGE
- GAT (Graph Attention Networks)
- Graph Transformers

---

**Next:** [Module 8 - Deployment & Integration →](../module-08-deployment/README.md)

**Previous:** [← Module 6 - Performance & Indexing](../module-06-performance/README.md)
