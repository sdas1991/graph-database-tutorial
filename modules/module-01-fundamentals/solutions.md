# Module 1 - Solutions

Complete solutions to all exercises from Module 1.

---

## Exercise 1: Draw a Graph

**Question:** Draw an ASCII graph representing the given scenario.

**Solution:**

```
(Alice:Person)
   |
   |--[:KNOWS]-->(Bob:Person)
   |                |
   |                |--[:KNOWS]-->(Dave:Person)
   |                |                ^
   |                |                |
   |                +--[:WATCHED]-->(Matrix:Movie)
   |                |                ^
   |                |                |
   |                +--[:WATCHED]-->(Inception:Movie)
   |                |
   +--[:KNOWS]-->(Carol:Person)
                    |
                    |--[:KNOWS]-->(Dave)
                    |
                    +--[:WATCHED]-->(Matrix)
```

**Alternative compact representation:**
```
(Alice)-[:KNOWS]->(Bob)-[:KNOWS]->(Dave)
   |               |
   |               +--[:KNOWS]-->(Carol)-[:KNOWS]->(Dave)
   |               |              |
   +--[:WATCHED]  |              +--[:WATCHED]
   |               |              |
(Matrix)<---------+<-------------+

(Bob)-[:WATCHED]->(Inception)
```

---

## Exercise 2: True or False

1. **False** - Graph databases do NOT require JOINs. Relationships are stored directly and traversed efficiently.

2. **True** - Graph databases excel at pathfinding algorithms like shortest path.

3. **False** - Properties on edges are optional. An edge can exist with just a type and no properties.

4. **True** - Nodes can have multiple labels (e.g., `:Person:Employee:Developer`).

5. **False** - While stored internally in a way that's optimized for traversal, relationships are conceptually "part of" the graph structure, not separate join tables.

6. **True** - BFS explores layer by layer, guaranteeing the shortest path in unweighted graphs.

7. **False** - Modern graph databases like Neo4j support full ACID transactions.

8. **False** - A cycle is a path that starts and ends at the same node. Visiting every node exactly once is a "Hamiltonian path."

---

## Exercise 3: Use Case Selection

1. **Graph** - Social networks with friend relationships are ideal for graphs
2. **SQL** - ACID guarantees and transaction history suit relational databases
3. **Graph** - Recommendation via graph traversal (collaborative filtering)
4. **NoSQL** - Key-value stores like Redis excel at session management with TTL
5. **Graph** - Pattern matching across connected transactions and entities
6. **SQL** - Complex reporting and aggregations are SQL's strength
7. **Graph** - Hierarchical ownership structures are naturally modeled as graphs
8. **NoSQL** - Simple key-value caching (Redis, Memcached)

---

## Exercise 4: Calculate Degree

Given this graph:
```
    (A)-->(B)-->(C)
    |     |     ^
    v     v     |
    (D)-->(E)---+
```

**Answers:**

1. **A's out-degree:** 2 (A → B, A → D)

2. **B's in-degree:** 1 (A → B)

3. **C's in-degree:** 2 (B → C, E → C)

4. **E's total degree:** 3
   - In-degree: 2 (B → E, D → E)
   - Out-degree: 1 (E → C)
   - Total: 3

---

## Exercise 5: Find Paths

Given this graph:
```
(A)-->(B)-->(D)
 |           |
 v           v
(C)-------->(E)
```

**1. All paths from A to E:**

- Path 1: A → B → D → E (length 3)
- Path 2: A → C → E (length 2)

**2. Shortest path:**

**A → C → E** (length 2)

**3. BFS traversal from A:**

```
Level 0: A
Level 1: B, C
Level 2: D, E (E might be discovered via C first)

Order: A → B → C → D → E (or A → B → C → E → D depending on discovery order)
```

**4. DFS traversal from A:**

```
Follow first branch completely:
A → B → D → E → (backtrack) → C

Order: A → B → D → E → C
```

Note: DFS would explore the B → D → E path before backtracking to explore C.

---

## Exercise 6: Real-World Modeling (Fraud Detection)

**Solution:**

```
                    (Alice:Customer {id: "C001", name: "Alice"})
                            |
                            |--[:OWNS]-->(Acct1:Account {number: "12345"})
                            |                    |
                            |                    |
                            |                    +--[:TRANSACTION {amount: 1000, timestamp: "2024-03-15"}]
                            |                                      |
                            +--[:USES]-->(iPhone:Device)            |
                                    |                               v
                                    |                    (Merchant1:Merchant {name: "Amazon"})
                                    |
                                    +--[:CONNECTED_FROM]-->(IP1:IPAddress {address: "192.168.1.1"})


                    (Bob:Customer {id: "C002"})
                            |
                            +--[:OWNS]-->(Acct2:Account {number: "67890"})
                                              |
                                              +--[:TRANSACTION {amount: 1000, timestamp: "2024-03-15"}]
                                                              |
                                                              v
                                                        (Merchant1:Merchant)
                                                              ^
                                                              |
                    (Hacker:Customer {flagged: true})         |
                            |                                 |
                            +--[:OWNS]-->(Acct3:Account)------+
                                    |
                                    +--[:USES]-->(iPhone:Device)
                                    |
                                    +--[:CONNECTED_FROM]-->(IP2:IPAddress {address: "203.0.113.45"})
```

**Relationships:**
1. `:OWNS` - Customer owns Account
2. `:TRANSACTION` - Account made transaction to Merchant
3. `:USES` - Customer/Account uses Device
4. `:CONNECTED_FROM` - Transaction originated from IP Address
5. `:SAME_DEVICE` - Multiple accounts using same device (fraud indicator)

**Fraud Detection Queries:**

```cypher
// Find accounts sharing devices
MATCH (a1:Account)-[:USES]->(d:Device)<-[:USES]-(a2:Account)
WHERE a1 <> a2
RETURN a1, a2, d

// Find suspicious patterns: same device, different locations
MATCH (a1:Account)-[:USES]->(d:Device),
      (a1)-[:CONNECTED_FROM]->(ip1:IPAddress),
      (a2:Account)-[:USES]->(d),
      (a2)-[:CONNECTED_FROM]->(ip2:IPAddress)
WHERE a1 <> a2 AND ip1.address <> ip2.address
RETURN a1, a2, d, ip1, ip2

// Find accounts with rapid transactions to same merchant
MATCH (a:Account)-[t:TRANSACTION]->(m:Merchant)
WITH a, m, collect(t) as transactions
WHERE size(transactions) > 5
RETURN a, m, transactions
```

**Why this model works for fraud detection:**

1. **Device sharing** - Multiple accounts using the same device suggests account takeover or fraudulent activity
2. **IP anomalies** - Same account from different countries suggests compromised credentials
3. **Transaction patterns** - Rapid transactions or unusual amounts trigger alerts
4. **Network effects** - Can find rings of fraudulent accounts through shared devices/IPs
5. **Graph queries** - Pattern matching reveals complex fraud schemes that SQL queries would miss

---

## Stretch Task Solutions

### 1. Property Graph vs RDF Triple Store

**Property Graph:**
- Used by Neo4j, JanusGraph, TigerGraph
- Nodes and edges can have multiple properties (key-value pairs)
- Edges have a single type/label
- Example: `(Alice {age: 30})-[:KNOWS {since: 2020}]->(Bob)`

**RDF Triple Store:**
- Used in semantic web, knowledge graphs (Stardog, Apache Jena)
- Data modeled as triples: `(Subject, Predicate, Object)`
- Each statement is atomic
- Example: `(Alice, age, 30)`, `(Alice, knows, Bob)`, `(Alice, knows_since, 2020)`

**Key Difference:** Property graphs allow multiple properties per element, while RDF represents each fact as a separate triple.

---

### 2. Labeled Property Graph (LPG)

**Definition:** A graph model where:
- **Nodes** have labels (types) and properties
- **Relationships** have types and properties
- Multiple labels per node are allowed

**Example:**
```
(Alice:Person:Employee {
  name: "Alice",
  age: 30,
  emp_id: "E123"
})-[:WORKS_ON {role: "Lead", since: "2024-01"}]->(Project:Software {name: "GraphDB"})
```

This is the most popular graph model, used by Neo4j and most modern graph databases.

---

### 3. Supernodes

**Definition:** A node with an extremely high degree (millions of edges).

**Example:** On Twitter, a celebrity account might be followed by millions of users:
```
(Celebrity)
   ^
   |--[:FOLLOWS]-- (User1)
   |--[:FOLLOWS]-- (User2)
   |--[:FOLLOWS]-- (User3)
   ...
   |--[:FOLLOWS]-- (User10000000)
```

**Problems:**
1. **Query performance** - Traversing millions of relationships slows down queries
2. **Memory consumption** - Loading all relationships into memory is expensive
3. **Lock contention** - Updates to the supernode create bottlenecks
4. **Traversal overhead** - Algorithms must process all edges, even if irrelevant

**Solutions:**
1. **Denormalization** - Cache aggregates (e.g., follower count) separately
2. **Partitioning** - Split supernodes across multiple nodes
3. **Time-based filtering** - Only traverse recent relationships
4. **Indexing** - Create indexes to avoid full scans
5. **Query optimization** - Use `LIMIT` to cap relationship traversal

**Example:**
```
// BAD: Loads all followers
MATCH (celebrity:Person {name: "TaylorSwift"})<-[:FOLLOWS]-(follower)
RETURN count(follower)

// GOOD: Use cached count
MATCH (celebrity:Person {name: "TaylorSwift"})
RETURN celebrity.follower_count
```

---

## Key Learning Outcomes

After completing these exercises, you should be able to:

✅ Draw graph models using ASCII notation
✅ Identify when to use graph vs SQL vs NoSQL databases
✅ Calculate degree and identify paths in graphs
✅ Design graph schemas for real-world use cases
✅ Understand graph traversal algorithms (BFS/DFS)
✅ Recognize the difference between property graphs and RDF
✅ Identify and plan for supernode challenges

---

**Ready for more?** Continue to [Module 2: Cypher Language](../module-02-cypher/README.md) to start writing queries!
