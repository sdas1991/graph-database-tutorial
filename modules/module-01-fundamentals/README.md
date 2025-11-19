# Module 1 — Graph Database Fundamentals

**Welcome to Module 1!** 🎓

In this module, you'll learn the foundational concepts of graph databases, when to use them, and the basic graph theory that powers them.

---

## 📖 Table of Contents

1. [What is a Graph Database?](#1-what-is-a-graph-database)
2. [Graph vs SQL vs NoSQL](#2-graph-vs-sql-vs-nosql)
3. [Graph Theory Basics](#3-graph-theory-basics)
4. [Graph Traversal Algorithms](#4-graph-traversal-algorithms)
5. [Exercises](#5-exercises)
6. [Summary](#6-summary)

---

## 1. What is a Graph Database?

A **graph database** is a database that uses graph structures for data modeling and querying. Data is stored as:

- **Nodes** (also called vertices) - Entities in your domain
- **Edges** (also called relationships) - Connections between entities
- **Properties** - Key-value pairs attached to nodes and edges

### Visual Comparison

**Traditional Relational Database (SQL):**

```
USERS Table
+----+-------+--------+
| id | name  | city   |
+----+-------+--------+
| 1  | Alice | NYC    |
| 2  | Bob   | LA     |
| 3  | Carol | NYC    |
+----+-------+--------+

FRIENDSHIPS Table
+---------+------------+--------+
| user_id | friend_id  | since  |
+---------+------------+--------+
| 1       | 2          | 2020   |
| 2       | 3          | 2021   |
| 1       | 3          | 2019   |
+---------+------------+--------+

To find friends: SELECT * FROM friendships WHERE user_id = 1
To find friends of friends: Complex JOIN queries
```

**Graph Database:**

```
(Alice {city: "NYC"})
   |
   |--[:KNOWS {since: 2020}]-->(Bob {city: "LA"})
   |                              |
   |                              |
   +--[:KNOWS {since: 2019}]-->(Carol {city: "NYC"})
                                  ^
                                  |
           [:KNOWS {since: 2021}]--+
```

**Key Difference:** In graphs, relationships are **first-class citizens** stored directly with the data, not in separate join tables.

---

## 2. Graph vs SQL vs NoSQL

### When to Use Each

| Use Case | Recommended DB | Reasoning |
|----------|---------------|-----------|
| Social network (friends, followers) | **Graph** | Deep relationship queries, path finding |
| E-commerce transactions | **SQL** | ACID guarantees, structured data, reporting |
| User profiles (simple lookup) | **NoSQL (Document)** | Fast key-value access, schema flexibility |
| Fraud detection | **Graph** | Pattern matching across connected entities |
| Product catalog | **SQL or NoSQL** | Structured or semi-structured data, simple queries |
| Recommendation engine | **Graph** | Collaborative filtering via graph structure |
| Time-series metrics | **NoSQL (Time-series)** | High write throughput, time-based queries |
| Knowledge graphs | **Graph** | Complex entity relationships, semantic queries |
| Session storage | **NoSQL (Key-Value)** | Fast read/write, TTL support |
| Identity resolution | **Graph** | Linking entities across multiple attributes |

### Decision Matrix

**Choose Graph Database When:**

✅ Your queries involve multiple hops (friends of friends)
✅ Relationships are as important as entities
✅ You need path finding or pattern matching
✅ Schema evolves frequently
✅ You want to ask "how are X and Y connected?"

**Stick with SQL When:**

✅ Data is highly structured and tabular
✅ You need complex aggregations and reporting
✅ ACID transactions are critical
✅ Queries mostly involve single-table or simple joins

**Use NoSQL When:**

✅ Schema is flexible or document-oriented
✅ You need horizontal scalability
✅ Queries are simple key-value lookups
✅ High write throughput is required

---

## 3. Graph Theory Basics

### 3.1 Nodes (Vertices)

**Nodes** represent entities in your domain.

```
(Alice)    (Bob)    (Movie: Matrix)    (Company: Acme)
```

Nodes can have:
- **Labels** - Categories (e.g., Person, Movie, Company)
- **Properties** - Attributes (e.g., name, age, founded_year)

**Example:**
```
(Alice:Person {
  name: "Alice Johnson",
  age: 30,
  city: "NYC",
  email: "alice@example.com"
})
```

### 3.2 Edges (Relationships)

**Edges** connect nodes and represent relationships.

```
(Alice)-[:KNOWS]->(Bob)
(Alice)-[:WATCHED]->(Matrix)
(Alice)-[:WORKS_AT]->(Acme)
```

Edges can have:
- **Type** - Describes the relationship (e.g., KNOWS, WATCHED, WORKS_AT)
- **Direction** - Points from source to target
- **Properties** - Attributes of the relationship

**Example:**
```
(Alice)-[:KNOWS {
  since: 2020,
  relationship: "friend",
  met_at: "conference"
}]->(Bob)
```

### 3.3 Directed vs Undirected Graphs

**Directed Graph:**
```
(Alice)--[:FOLLOWS]-->(Bob)
   Alice follows Bob (one-way)

(Tweet)--[:POSTED_BY]-->(User)
   Tweet was posted by User
```

**Undirected Graph (modeled with bidirectional edges):**
```
(Alice)--[:FRIENDS_WITH]-->(Bob)
(Bob)--[:FRIENDS_WITH]-->(Alice)
   Alice and Bob are mutual friends
```

**Note:** Most graph databases (like Neo4j) use directed graphs, but you can model undirected relationships by creating edges in both directions or ignoring direction in queries.

### 3.4 Properties

Both nodes and edges can have key-value properties:

```
(Person:User {
  name: "Alice",
  age: 30,
  verified: true,
  joined: "2020-01-15"
})

(Person)-[:RATED {
  score: 4.5,
  timestamp: "2024-03-10",
  review: "Great movie!"
}]->(Movie)
```

### 3.5 Degree

**Degree** is the number of edges connected to a node.

```
        (Bob)
         /  \
       /      \
  (Alice)    (Carol)
      \      /
       \    /
       (Dave)

Degrees:
- Alice: 2 (connected to Bob and Dave)
- Bob:   2 (connected to Alice and Carol)
- Carol: 2 (connected to Bob and Dave)
- Dave:  2 (connected to Alice and Carol)
```

**In-degree:** Number of incoming edges
**Out-degree:** Number of outgoing edges

```
(A)-->(B)-->(C)
      / \
    (D) (E)

B's in-degree:  1 (from A)
B's out-degree: 3 (to C, D, E)
B's total degree: 4
```

### 3.6 Paths

A **path** is a sequence of nodes connected by edges.

```
(Alice)-[:KNOWS]->(Bob)-[:KNOWS]->(Carol)-[:KNOWS]->(Dave)

Path from Alice to Dave:
  Alice → Bob → Carol → Dave
  Length: 3 (number of edges)
```

**Shortest Path:**
```
        (A)
       / | \
     /   |   \
   (B)  (C)  (D)
     \   |   /
       \ | /
        (E)

Shortest path from A to E:
  Option 1: A → B → E (length 2)
  Option 2: A → C → E (length 2)
  Option 3: A → D → E (length 2)

All are shortest paths (length 2)
Direct path A → B → C → D → E would be length 4
```

### 3.7 Cycles

A **cycle** is a path that starts and ends at the same node.

```
(A)-->(B)
 ^      |
 |      v
(D)<--(C)

Cycle: A → B → C → D → A
```

### 3.8 Connected Graphs

**Connected:** Every node is reachable from every other node.

```
CONNECTED:              NOT CONNECTED:

    (A)                     (A)---(B)
   / | \
  /  |  \                   (C)---(D)
(B)-(C)-(D)
                         Two separate components
```

---

## 4. Graph Traversal Algorithms

### 4.1 Breadth-First Search (BFS)

**BFS** explores neighbors level by level, like ripples in water.

```
Starting from A:

       (A)           Level 0
      /   \
    (B)   (C)        Level 1
    / \   / \
  (D)(E)(F)(G)       Level 2

Traversal order: A → B → C → D → E → F → G
```

**Algorithm:**
1. Start at source node
2. Visit all neighbors (distance 1)
3. Visit all neighbors of neighbors (distance 2)
4. Continue until target found or all nodes visited

**Use Cases:**
- Finding shortest path
- Six degrees of separation
- Friend recommendations (2nd degree connections)

**Example Query (Cypher):**
```cypher
// Find all friends within 2 hops of Alice
MATCH (alice:Person {name: "Alice"})-[:KNOWS*1..2]-(friend)
RETURN friend
```

### 4.2 Depth-First Search (DFS)

**DFS** explores as deep as possible before backtracking.

```
       (A)
      /   \
    (B)   (C)
    / \   / \
  (D)(E)(F)(G)

Traversal order: A → B → D → E → C → F → G
(Goes deep into B's branch before exploring C)
```

**Algorithm:**
1. Start at source node
2. Explore first neighbor completely
3. Backtrack and explore next neighbor
4. Continue until all nodes visited

**Use Cases:**
- Detecting cycles
- Topological sorting
- Dependency resolution
- Path enumeration

**Example Query (Cypher):**
```cypher
// Find all paths from Alice to Dave (DFS-like)
MATCH path = (alice:Person {name: "Alice"})-[:KNOWS*]-(dave:Person {name: "Dave"})
RETURN path
```

### 4.3 BFS vs DFS Comparison

| Aspect | BFS | DFS |
|--------|-----|-----|
| **Exploration** | Layer by layer | Deep first |
| **Data Structure** | Queue (FIFO) | Stack (LIFO) |
| **Shortest Path** | ✅ Guarantees shortest | ❌ May not find shortest |
| **Memory** | Higher (stores all neighbors) | Lower (stores current path) |
| **Use Case** | Social distance, recommendations | Cycle detection, dependencies |

### 4.4 Dijkstra's Algorithm

**Dijkstra's** finds the shortest path in **weighted graphs**.

```
     (A)
    2/ \4
   (B)  (C)
    1\  /3
      (D)

Shortest path from A to D:
  A → B → D (cost: 2 + 1 = 3)
  NOT A → C → D (cost: 4 + 3 = 7)
```

**Use Cases:**
- GPS routing (roads with distances)
- Network routing
- Cost optimization

**Example Query (Cypher with APOC):**
```cypher
// Find shortest weighted path
MATCH (start:Location {name: "NYC"}), (end:Location {name: "LA"})
CALL apoc.algo.dijkstra(start, end, 'CONNECTED_TO', 'distance')
YIELD path, weight
RETURN path, weight
```

---

## 5. Exercises

Test your understanding with these exercises! Solutions are in [solutions.md](./solutions.md).

### Exercise 1: Draw a Graph

Draw an ASCII graph representing:
- 4 people: Alice, Bob, Carol, Dave
- Alice knows Bob and Carol
- Bob knows Carol and Dave
- Carol knows Dave
- Alice watched "The Matrix"
- Bob watched "The Matrix" and "Inception"

**Use this format:**
```
(Node)-[:RELATIONSHIP]->(Node)
```

---

### Exercise 2: True or False

1. In a graph database, relationships require JOIN operations to traverse. **T/F?**
2. Graph databases are good for finding shortest paths between entities. **T/F?**
3. Every graph edge must have properties. **T/F?**
4. A node can have multiple labels (e.g., Person and Employee). **T/F?**
5. Relationships in graph databases are stored separately from nodes. **T/F?**
6. BFS always finds the shortest path in an unweighted graph. **T/F?**
7. Graph databases cannot handle transactional data. **T/F?**
8. A cycle is a path that visits every node exactly once. **T/F?**

---

### Exercise 3: Use Case Selection

For each scenario, choose the best database type (Graph / SQL / NoSQL):

1. Finding mutual friends on a social network
2. Storing bank account transactions with ACID guarantees
3. Product recommendation based on "users who bought X also bought Y"
4. Storing user session data with TTL expiration
5. Fraud detection by analyzing transaction patterns
6. Inventory management with complex reporting
7. Mapping company ownership structures (A owns B owns C)
8. Caching API responses

---

### Exercise 4: Calculate Degree

Given this graph:
```
    (A)-->(B)-->(C)
    |     |     ^
    v     v     |
    (D)-->(E)---+
```

Calculate:
1. A's out-degree
2. B's in-degree
3. C's in-degree
4. E's total degree

---

### Exercise 5: Find Paths

Given this graph:
```
(A)-->(B)-->(D)
 |           |
 v           v
(C)-------->(E)
```

1. List all paths from A to E
2. Which path is shortest?
3. How would BFS traverse this graph starting from A?
4. How would DFS traverse this graph starting from A?

---

### Exercise 6: Real-World Modeling

You're building a fraud detection system for a bank. Design a graph model including:
- Customers
- Bank accounts
- Transactions
- Devices (phones, computers)
- IP addresses
- Merchants

Draw the graph with at least 6 nodes and 5 relationships. Label the relationships appropriately.

---

## 6. Summary

### Key Takeaways

✅ **Graph databases** store data as nodes, edges, and properties
✅ **Use graphs** when relationships are central to your queries
✅ **Nodes** represent entities, **edges** represent relationships
✅ **BFS** finds shortest paths, **DFS** explores deeply
✅ **Properties** add attributes to both nodes and edges
✅ **Degree** measures connectedness
✅ **Paths** represent sequences of connections

### What You've Learned

- The fundamental structure of graph databases
- When to choose graphs over SQL or NoSQL
- Core graph theory concepts (nodes, edges, paths, cycles)
- BFS and DFS traversal algorithms
- How to think about data as a graph

---

## 🔁 Practice Assignment

**Task:** Model your workplace or favorite hobby as a graph.

Requirements:
- At least 5 different node types
- At least 7 relationships
- Include properties on nodes and edges
- Draw it using ASCII notation

**Example for a workplace:**
```
(Alice:Employee {role: "Engineer"})
  |
  |--[:WORKS_ON {since: "2024-01"}]-->(Project:Software {name: "GraphDB"})
  |
  |--[:REPORTS_TO]-->(Bob:Manager {department: "Engineering"})
  |
  |--[:USES]-->(Tool:Software {name: "Neo4j"})
```

---

## 🚀 Stretch Task

Research the following and write a 2-3 sentence explanation:

1. **Property Graph vs RDF Triple Store** - What's the difference?
2. **Labeled Property Graph (LPG)** - What does this term mean?
3. **Supernodes** - What problem do they cause in graph databases?

---

## 🧠 Preview Next Module

In **Module 2**, you'll learn **Cypher**, Neo4j's powerful query language. You'll:
- Create your first nodes and relationships
- Write MATCH patterns to query graphs
- Filter data with WHERE clauses
- Use MERGE to upsert data
- Master variable-length paths

---

## 📚 Additional Resources

- [Neo4j Graph Database Concepts](https://neo4j.com/docs/getting-started/current/graphdb-concepts/)
- [Graph Theory Basics (Khan Academy)](https://www.khanacademy.org/computing/computer-science/algorithms#graph-representation)
- [Visualizing Graph Algorithms](https://visualgo.net/en/graphds)

---

**Next:** [Module 2 - Cypher Language →](../module-02-cypher/README.md)
