# Module 2 — Cypher Language (Neo4j)

**Welcome to Module 2!** 🚀

In this module, you'll master **Cypher**, Neo4j's powerful and intuitive graph query language. By the end, you'll be writing complex queries to create, query, update, and analyze graph data.

---

## 📖 Table of Contents

1. [Introduction to Cypher](#1-introduction-to-cypher)
2. [Creating Nodes and Relationships](#2-creating-nodes-and-relationships)
3. [MATCH - Querying the Graph](#3-match---querying-the-graph)
4. [WHERE - Filtering Results](#4-where---filtering-results)
5. [MERGE - Upsert Operations](#5-merge---upsert-operations)
6. [RETURN - Projections](#6-return---projections)
7. [Variable-Length Paths](#7-variable-length-paths)
8. [Aggregations](#8-aggregations)
9. [Subqueries](#9-subqueries)
10. [APOC Procedures](#10-apoc-procedures)
11. [Exercises](#11-exercises)

---

## 1. Introduction to Cypher

**Cypher** is a declarative query language for property graphs. It uses ASCII-art syntax that mirrors the visual representation of graphs.

### Why Cypher?

✅ **Readable** - Looks like the graph you're querying
✅ **Declarative** - Describe what you want, not how to get it
✅ **Powerful** - Complex graph patterns in simple syntax
✅ **Optimized** - Neo4j's query planner optimizes execution

### Basic Syntax

```cypher
// Nodes: ()
(n)                    // Anonymous node
(n:Person)             // Node with label
(n:Person {name: "Alice"})  // Node with label and properties

// Relationships: -->
(a)-[:KNOWS]->(b)      // Directed relationship
(a)-[:KNOWS]-(b)       // Undirected (matches both directions)
(a)-[r:KNOWS {since: 2020}]->(b)  // Relationship with properties
```

---

## 2. Creating Nodes and Relationships

### 2.1 CREATE - Creating Nodes

```cypher
// Create a single node
CREATE (n:Person {name: "Alice", age: 30})

// Create multiple nodes
CREATE
  (alice:Person {name: "Alice", age: 30}),
  (bob:Person {name: "Bob", age: 28})

// Create node with multiple labels
CREATE (n:Person:Employee {name: "Carol", empId: "E123"})
```

**Example:**
```cypher
// Create a complete person profile
CREATE (p:Person {
  name: "Alice Johnson",
  age: 30,
  email: "alice@example.com",
  city: "NYC",
  joined: date("2020-01-15")
})
RETURN p
```

### 2.2 CREATE - Creating Relationships

```cypher
// Create nodes and relationship in one statement
CREATE (alice:Person {name: "Alice"})-[:KNOWS {since: 2020}]->(bob:Person {name: "Bob"})

// Create relationship between existing nodes (if you know they exist)
MATCH (alice:Person {name: "Alice"}), (bob:Person {name: "Bob"})
CREATE (alice)-[:KNOWS {since: 2020}]->(bob)
```

**Example:**
```cypher
// Create a social network
CREATE
  (alice:Person {name: "Alice"}),
  (bob:Person {name: "Bob"}),
  (carol:Person {name: "Carol"}),
  (alice)-[:KNOWS {since: 2020}]->(bob),
  (alice)-[:KNOWS {since: 2019}]->(carol),
  (bob)-[:KNOWS {since: 2021}]->(carol)
RETURN alice, bob, carol
```

### 2.3 Data Types in Cypher

```cypher
CREATE (n:Example {
  // Primitives
  name: "Alice",              // String
  age: 30,                    // Integer
  height: 5.6,                // Float
  active: true,               // Boolean

  // Temporal
  joined: date("2020-01-15"),
  lastLogin: datetime("2024-03-15T10:30:00"),

  // Collections
  tags: ["developer", "architect"],
  scores: [95, 87, 92]
})
```

---

## 3. MATCH - Querying the Graph

`MATCH` is used to find patterns in the graph.

### 3.1 Basic MATCH

```cypher
// Find all persons
MATCH (p:Person)
RETURN p

// Find a specific person
MATCH (p:Person {name: "Alice"})
RETURN p

// Find all relationships of a type
MATCH (a:Person)-[:KNOWS]->(b:Person)
RETURN a, b
```

### 3.2 Pattern Matching

```cypher
// Friends of Alice
MATCH (alice:Person {name: "Alice"})-[:KNOWS]->(friend)
RETURN friend.name

// Mutual friends (undirected)
MATCH (alice:Person {name: "Alice"})-[:KNOWS]-(friend)
RETURN friend.name

// Friends of friends
MATCH (alice:Person {name: "Alice"})-[:KNOWS]->()-[:KNOWS]->(fof)
RETURN fof.name

// Chain of relationships
MATCH (a:Person)-[:KNOWS]->(b)-[:KNOWS]->(c)-[:KNOWS]->(d)
RETURN a, b, c, d
```

### 3.3 Multiple Patterns

```cypher
// People who know each other AND live in the same city
MATCH (a:Person)-[:KNOWS]->(b:Person)
WHERE a.city = b.city
RETURN a.name, b.name, a.city

// Find common friends
MATCH (alice:Person {name: "Alice"})-[:KNOWS]->(friend),
      (bob:Person {name: "Bob"})-[:KNOWS]->(friend)
RETURN friend.name
```

### 3.4 Optional MATCH

```cypher
// Find people and their friends (if any)
MATCH (p:Person)
OPTIONAL MATCH (p)-[:KNOWS]->(friend)
RETURN p.name, collect(friend.name) as friends

// Similar to LEFT JOIN in SQL
```

---

## 4. WHERE - Filtering Results

### 4.1 Basic Filtering

```cypher
// Age filter
MATCH (p:Person)
WHERE p.age > 25
RETURN p.name, p.age

// String comparison
MATCH (p:Person)
WHERE p.name STARTS WITH "A"
RETURN p.name

// Multiple conditions
MATCH (p:Person)
WHERE p.age > 25 AND p.city = "NYC"
RETURN p.name
```

### 4.2 String Operations

```cypher
// STARTS WITH, ENDS WITH, CONTAINS
MATCH (p:Person)
WHERE p.name STARTS WITH "A"
RETURN p.name

MATCH (p:Person)
WHERE p.email ENDS WITH "@gmail.com"
RETURN p.name

MATCH (p:Person)
WHERE p.name CONTAINS "son"
RETURN p.name

// Case-insensitive with toLower()
MATCH (p:Person)
WHERE toLower(p.name) CONTAINS "alice"
RETURN p.name
```

### 4.3 Pattern Filtering in WHERE

```cypher
// Find people who don't know anyone
MATCH (p:Person)
WHERE NOT (p)-[:KNOWS]->()
RETURN p.name

// Find people who know Bob but not Carol
MATCH (p:Person), (bob:Person {name: "Bob"}), (carol:Person {name: "Carol"})
WHERE (p)-[:KNOWS]->(bob) AND NOT (p)-[:KNOWS]->(carol)
RETURN p.name
```

### 4.4 Range and List Operations

```cypher
// IN operator
MATCH (p:Person)
WHERE p.name IN ["Alice", "Bob", "Carol"]
RETURN p.name

// Range checks
MATCH (p:Person)
WHERE p.age >= 25 AND p.age <= 35
RETURN p.name, p.age

// NULL checks
MATCH (p:Person)
WHERE p.email IS NOT NULL
RETURN p.name, p.email
```

---

## 5. MERGE - Upsert Operations

`MERGE` finds or creates a pattern. It's like "find or create".

### 5.1 Basic MERGE

```cypher
// Find or create a person
MERGE (p:Person {name: "Alice"})
RETURN p

// This won't create duplicates
MERGE (p:Person {name: "Alice"})  // Finds existing
MERGE (p:Person {name: "Bob"})    // Creates new
```

### 5.2 MERGE vs CREATE

```cypher
// CREATE always creates (can cause duplicates)
CREATE (p:Person {name: "Alice"})  // Creates even if exists

// MERGE finds or creates (no duplicates)
MERGE (p:Person {name: "Alice"})   // Finds if exists, creates if not
```

### 5.3 ON CREATE and ON MATCH

```cypher
// Set properties based on whether node was created or matched
MERGE (p:Person {email: "alice@example.com"})
ON CREATE SET
  p.name = "Alice",
  p.createdAt = datetime()
ON MATCH SET
  p.lastSeen = datetime()
RETURN p
```

### 5.4 MERGE Relationships

```cypher
// Ensure relationship exists
MATCH (alice:Person {name: "Alice"}), (bob:Person {name: "Bob"})
MERGE (alice)-[:KNOWS]->(bob)

// With properties
MATCH (alice:Person {name: "Alice"}), (bob:Person {name: "Bob"})
MERGE (alice)-[r:KNOWS {since: 2020}]->(bob)
ON CREATE SET r.createdAt = datetime()
RETURN r
```

---

## 6. RETURN - Projections

### 6.1 Basic RETURN

```cypher
// Return nodes
MATCH (p:Person)
RETURN p

// Return specific properties
MATCH (p:Person)
RETURN p.name, p.age

// Alias columns
MATCH (p:Person)
RETURN p.name AS name, p.age AS age

// Return distinct values
MATCH (p:Person)
RETURN DISTINCT p.city
```

### 6.2 Return Calculations

```cypher
// Computed values
MATCH (p:Person)
RETURN p.name, p.age, p.age + 10 AS ageIn10Years

// String concatenation
MATCH (p:Person)
RETURN p.name + " (" + p.city + ")" AS description
```

### 6.3 Ordering and Limiting

```cypher
// ORDER BY
MATCH (p:Person)
RETURN p.name, p.age
ORDER BY p.age DESC

// LIMIT
MATCH (p:Person)
RETURN p.name
LIMIT 10

// SKIP (pagination)
MATCH (p:Person)
RETURN p.name
ORDER BY p.name
SKIP 10
LIMIT 10
```

### 6.4 Return Paths

```cypher
// Return entire path
MATCH path = (alice:Person {name: "Alice"})-[:KNOWS*1..3]-(friend)
RETURN path

// Return nodes and relationships in path
MATCH path = (a)-[:KNOWS*]-(b)
RETURN nodes(path), relationships(path)
```

---

## 7. Variable-Length Paths

Find patterns with variable number of hops.

### 7.1 Basic Variable-Length Patterns

```cypher
// Friends within 1-3 hops
MATCH (alice:Person {name: "Alice"})-[:KNOWS*1..3]-(friend)
RETURN DISTINCT friend.name

// Any length (use carefully!)
MATCH (alice:Person {name: "Alice"})-[:KNOWS*]-(everyone)
RETURN DISTINCT everyone.name
```

### 7.2 Shortest Path

```cypher
// Find shortest path between two people
MATCH path = shortestPath(
  (alice:Person {name: "Alice"})-[:KNOWS*]-(bob:Person {name: "Bob"})
)
RETURN path, length(path)

// All shortest paths
MATCH path = allShortestPaths(
  (alice:Person {name: "Alice"})-[:KNOWS*]-(bob:Person {name: "Bob"})
)
RETURN path
```

### 7.3 Path with Filtering

```cypher
// Find paths where all intermediate nodes have age > 25
MATCH path = (alice:Person {name: "Alice"})-[:KNOWS*]-(bob:Person {name: "Bob"})
WHERE ALL(n IN nodes(path) WHERE n.age > 25)
RETURN path

// Path with relationship filtering
MATCH path = (a)-[rels:KNOWS*]-(b)
WHERE ALL(r IN rels WHERE r.since >= 2020)
RETURN path
```

---

## 8. Aggregations

### 8.1 COUNT, SUM, AVG, MIN, MAX

```cypher
// Count people
MATCH (p:Person)
RETURN count(p) AS totalPeople

// Average age
MATCH (p:Person)
RETURN avg(p.age) AS averageAge

// Min and max
MATCH (p:Person)
RETURN min(p.age) AS youngest, max(p.age) AS oldest

// Sum
MATCH (p:Person)
RETURN sum(p.salary) AS totalSalaries
```

### 8.2 COLLECT

```cypher
// Collect names into a list
MATCH (p:Person)
RETURN collect(p.name) AS allNames

// Collect friends per person
MATCH (p:Person)-[:KNOWS]->(friend)
RETURN p.name, collect(friend.name) AS friends
```

### 8.3 WITH - Chaining Queries

```cypher
// Calculate and filter on aggregate
MATCH (p:Person)-[:KNOWS]->(friend)
WITH p, count(friend) AS friendCount
WHERE friendCount > 5
RETURN p.name, friendCount

// Multi-step aggregation
MATCH (p:Person)-[:KNOWS]->(friend)
WITH p, collect(friend) AS friends
RETURN p.name, size(friends) AS friendCount, friends
```

### 8.4 GROUP BY (implicit)

```cypher
// Group by city, count people
MATCH (p:Person)
RETURN p.city, count(p) AS population
ORDER BY population DESC

// Group by relationship count
MATCH (p:Person)-[:KNOWS]->(friend)
RETURN p.name, count(friend) AS friendCount
ORDER BY friendCount DESC
```

---

## 9. Subqueries

### 9.1 CALL Subqueries

```cypher
// Use CALL for complex subqueries
MATCH (p:Person)
CALL {
  WITH p
  MATCH (p)-[:KNOWS]->(friend)
  RETURN count(friend) AS friendCount
}
RETURN p.name, friendCount

// Subquery with UNION
MATCH (p:Person)
CALL {
  WITH p
  MATCH (p)-[:KNOWS]->(friend)
  RETURN friend
  UNION
  MATCH (p)-[:FOLLOWS]->(friend)
  RETURN friend
}
RETURN p.name, collect(friend.name) AS connections
```

### 9.2 EXISTS Subqueries

```cypher
// Find people who have friends
MATCH (p:Person)
WHERE EXISTS {
  MATCH (p)-[:KNOWS]->()
}
RETURN p.name

// Find people with friends in NYC
MATCH (p:Person)
WHERE EXISTS {
  MATCH (p)-[:KNOWS]->(friend:Person)
  WHERE friend.city = "NYC"
}
RETURN p.name
```

---

## 10. APOC Procedures

**APOC** (Awesome Procedures on Cypher) is a library of utility functions for Neo4j.

### 10.1 Installing APOC

APOC is included in Neo4j Desktop. For Docker:
```yaml
# docker-compose.yml
environment:
  - NEO4J_apoc_export_file_enabled=true
  - NEO4J_apoc_import_file_enabled=true
  - NEO4JLABS_PLUGINS=["apoc"]
```

### 10.2 Common APOC Procedures

```cypher
// Create nodes from list
CALL apoc.create.nodes(['Person', 'Person'], [{name: "Alice"}, {name: "Bob"}])

// JSON import/export
CALL apoc.export.json.all("export.json", {})

// Periodic commit for large imports
CALL apoc.periodic.iterate(
  "LOAD CSV WITH HEADERS FROM 'file:///people.csv' AS row RETURN row",
  "CREATE (p:Person {name: row.name, age: toInteger(row.age)})",
  {batchSize: 1000}
)

// Generate UUID
MATCH (p:Person {name: "Alice"})
SET p.uuid = apoc.create.uuid()
RETURN p
```

### 10.3 APOC Path Finding

```cypher
// Dijkstra shortest path with weights
MATCH (start:Location {name: "NYC"}), (end:Location {name: "LA"})
CALL apoc.algo.dijkstra(start, end, 'CONNECTED_TO', 'distance')
YIELD path, weight
RETURN path, weight

// Expand subgraph
MATCH (p:Person {name: "Alice"})
CALL apoc.path.subgraphAll(p, {
  relationshipFilter: "KNOWS>",
  minLevel: 1,
  maxLevel: 3
})
YIELD nodes, relationships
RETURN nodes, relationships
```

---

## 11. Exercises

Complete exercises are in [exercises/](./exercises/) with solutions in [solutions/](./solutions/).

### Quick Practice

**Exercise 1:** Create 5 people and 6 KNOWS relationships to form a connected graph.

**Exercise 2:** Find all people who know someone named "Bob".

**Exercise 3:** Find the shortest path between any two people.

**Exercise 4:** Calculate the average number of friends per person.

**Exercise 5:** Find people who have more than 3 friends.

**Exercise 6:** Create a MERGE query that ensures no duplicate friendships.

---

## 🎯 Practice Dataset

Load this sample data to practice:

```cypher
// Create social network
CREATE
  (alice:Person {name: "Alice", age: 30, city: "NYC"}),
  (bob:Person {name: "Bob", age: 28, city: "LA"}),
  (carol:Person {name: "Carol", age: 32, city: "NYC"}),
  (dave:Person {name: "Dave", age: 27, city: "SF"}),
  (eve:Person {name: "Eve", age: 29, city: "NYC"}),

  (alice)-[:KNOWS {since: 2020}]->(bob),
  (alice)-[:KNOWS {since: 2019}]->(carol),
  (bob)-[:KNOWS {since: 2021}]->(dave),
  (carol)-[:KNOWS {since: 2022}]->(eve),
  (dave)-[:KNOWS {since: 2020}]->(eve),
  (eve)-[:KNOWS {since: 2021}]->(alice);
```

---

## 🔁 Practice Assignment

**Build a movie database:**

1. Create nodes: `(:Person)`, `(:Movie)`, `(:Genre)`
2. Create relationships: `[:ACTED_IN]`, `[:DIRECTED]`, `(:Movie)-[:HAS_GENRE]->(:Genre)`
3. Write queries to:
   - Find all actors in a movie
   - Find all movies in a genre
   - Find actors who worked together in multiple movies
   - Find the shortest path between two actors through movies

---

## 🚀 Stretch Task

**Advanced Queries:**

1. Find the "Kevin Bacon number" (degrees of separation from Kevin Bacon through movies)
2. Recommend movies based on friends' watching history
3. Find clusters of people who all know each other (cliques)

---

## 🧠 Preview Next Module

In **Module 3**, you'll learn **Gremlin**, the traversal language used by AWS Neptune, JanusGraph, and other TinkerPop-compatible databases.

---

**Next:** [Module 3 - Gremlin (Apache TinkerPop) →](../module-03-gremlin/README.md)

**Previous:** [← Module 1 - Fundamentals](../module-01-fundamentals/README.md)
