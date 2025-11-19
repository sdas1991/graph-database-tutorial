# Module 3 — Gremlin (Apache TinkerPop)

**Welcome to Module 3!** 🌐

In this module, you'll learn **Gremlin**, the graph traversal language used by AWS Neptune, JanusGraph, Azure Cosmos DB (Gremlin API), and other TinkerPop-compatible databases.

---

## 📖 Table of Contents

1. [Introduction to Gremlin](#1-introduction-to-gremlin)
2. [Gremlin vs Cypher](#2-gremlin-vs-cypher)
3. [Basic Traversals](#3-basic-traversals)
4. [Filtering and Predicates](#4-filtering-and-predicates)
5. [Modifying the Graph](#5-modifying-the-graph)
6. [Path Queries](#6-path-queries)
7. [Aggregations and Grouping](#7-aggregations-and-grouping)
8. [Advanced Traversals](#8-advanced-traversals)
9. [Practice Exercises](#9-practice-exercises)

---

## 1. Introduction to Gremlin

**Gremlin** is a graph traversal language and part of the Apache TinkerPop framework. Unlike Cypher's declarative approach, Gremlin is **imperative** - you describe the traversal steps explicitly.

### Key Concepts

- **Graph Traversal** - Navigate through vertices and edges step by step
- **Imperative Style** - Chain operations like functional programming
- **Universal** - Works across multiple graph databases (Neptune, JanusGraph, etc.)

### Gremlin Console

```groovy
// Start traversal from graph 'g'
g.V()           // All vertices
g.E()           // All edges
g.V(1)          // Vertex with ID 1
```

---

## 2. Gremlin vs Cypher

### Syntax Comparison

| Task | Cypher | Gremlin |
|------|--------|---------|
| All nodes | `MATCH (n) RETURN n` | `g.V()` |
| All edges | `MATCH ()-[r]->() RETURN r` | `g.E()` |
| Filter nodes | `MATCH (n:Person) WHERE n.age > 25 RETURN n` | `g.V().hasLabel('Person').has('age', gt(25))` |
| Traverse relationship | `MATCH (a)-[:KNOWS]->(b) RETURN b` | `g.V().out('knows')` |
| Count | `MATCH (n:Person) RETURN count(n)` | `g.V().hasLabel('Person').count()` |

### Philosophy

**Cypher:**
```cypher
// Declarative: "What you want"
MATCH (alice:Person {name: "Alice"})-[:KNOWS*1..2]-(friend)
WHERE friend.age > 25
RETURN friend.name
```

**Gremlin:**
```groovy
// Imperative: "How to get it"
g.V().has('Person', 'name', 'Alice')
  .repeat(both('knows')).times(2)
  .has('age', gt(25))
  .values('name')
```

---

## 3. Basic Traversals

### 3.1 Vertices (Nodes)

```groovy
// Get all vertices
g.V()

// Get vertex by ID
g.V(1)

// Get vertices with label
g.V().hasLabel('Person')

// Get vertices with property
g.V().has('name', 'Alice')
g.V().has('Person', 'name', 'Alice')  // With label

// Count vertices
g.V().count()
g.V().hasLabel('Person').count()
```

### 3.2 Edges (Relationships)

```groovy
// Get all edges
g.E()

// Get edge by ID
g.E('edge-123')

// Get edges with label
g.E().hasLabel('knows')

// Count edges
g.E().count()
```

### 3.3 Properties

```groovy
// Get property values
g.V().has('Person', 'name', 'Alice').values('age')

// Get multiple properties
g.V().has('Person', 'name', 'Alice').values('name', 'age', 'city')

// Get property map
g.V().has('Person', 'name', 'Alice').valueMap()

// Get properties with id
g.V().has('Person', 'name', 'Alice').valueMap(true)
```

### 3.4 Traversing Relationships

```groovy
// Outgoing edges (like --> in Cypher)
g.V().has('Person', 'name', 'Alice').out('knows')

// Incoming edges (like <-- in Cypher)
g.V().has('Person', 'name', 'Bob').in('knows')

// Both directions (like --- in Cypher)
g.V().has('Person', 'name', 'Alice').both('knows')

// Multiple edge types
g.V().has('Person', 'name', 'Alice').out('knows', 'follows')

// Edge traversal (get the edge, not target vertex)
g.V().has('Person', 'name', 'Alice').outE('knows')

// From edge to target vertex
g.V().has('Person', 'name', 'Alice').outE('knows').inV()
```

---

## 4. Filtering and Predicates

### 4.1 has() - Property Filtering

```groovy
// Single property
g.V().has('age', 30)

// With label
g.V().hasLabel('Person').has('age', 30)

// Multiple has() calls (AND logic)
g.V().hasLabel('Person')
  .has('age', 30)
  .has('city', 'NYC')
```

### 4.2 Predicates

```groovy
// Import predicates
import static org.apache.tinkerpop.gremlin.process.traversal.P.*

// Greater than / Less than
g.V().has('age', gt(25))        // age > 25
g.V().has('age', gte(25))       // age >= 25
g.V().has('age', lt(30))        // age < 30
g.V().has('age', lte(30))       // age <= 30

// Equal / Not equal
g.V().has('name', eq('Alice'))  // name = 'Alice'
g.V().has('name', neq('Alice')) // name != 'Alice'

// Range
g.V().has('age', between(25, 35))  // 25 <= age < 35
g.V().has('age', inside(25, 35))   // 25 < age < 35
g.V().has('age', outside(25, 35))  // age < 25 OR age > 35

// Within / Without (IN / NOT IN)
g.V().has('name', within('Alice', 'Bob', 'Carol'))
g.V().has('name', without('Alice', 'Bob'))

// Text predicates
g.V().has('name', containing('Ali'))  // name CONTAINS 'Ali'
g.V().has('name', startingWith('A'))  // name STARTS WITH 'A'
g.V().has('name', endingWith('e'))    // name ENDS WITH 'e'
```

### 4.3 where() - Complex Filtering

```groovy
// Filter on traversal result
g.V().hasLabel('Person')
  .where(out('knows').count().is(gt(5)))  // More than 5 friends

// Filter with by()
g.V().hasLabel('Person').as('person')
  .out('knows').as('friend')
  .where('person', neq('friend'))

// Not pattern
g.V().hasLabel('Person')
  .where(not(out('knows')))  // People with no friends
```

### 4.4 is() - Value Testing

```groovy
// Test values in traversal
g.V().values('age').is(30)
g.V().values('age').is(gt(25))
g.V().values('age').is(inside(25, 35))
```

---

## 5. Modifying the Graph

### 5.1 Adding Vertices

```groovy
// Add vertex with label
g.addV('Person')

// Add vertex with properties
g.addV('Person')
  .property('name', 'Alice')
  .property('age', 30)
  .property('city', 'NYC')

// Add multiple vertices
g.addV('Person').property('name', 'Alice').next()
g.addV('Person').property('name', 'Bob').next()
```

### 5.2 Adding Edges

```groovy
// Add edge between vertices
g.V().has('Person', 'name', 'Alice').as('a')
  .V().has('Person', 'name', 'Bob').as('b')
  .addE('knows')
  .from('a')
  .to('b')
  .property('since', 2020)

// Alternative syntax
g.addE('knows')
  .from(g.V().has('name', 'Alice'))
  .to(g.V().has('name', 'Bob'))
  .property('since', 2020)
```

### 5.3 Updating Properties

```groovy
// Set property
g.V().has('Person', 'name', 'Alice')
  .property('age', 31)

// Add property to edge
g.V().has('name', 'Alice')
  .outE('knows')
  .has('targetName', 'Bob')
  .property('updated', '2024-03-15')

// Remove property
g.V().has('name', 'Alice')
  .properties('middleName')
  .drop()
```

### 5.4 Deleting Elements

```groovy
// Delete vertices
g.V().has('name', 'Alice').drop()

// Delete edges
g.E().hasLabel('knows').drop()

// Delete specific edge
g.V().has('name', 'Alice')
  .outE('knows')
  .where(inV().has('name', 'Bob'))
  .drop()

// Delete all (DANGEROUS!)
g.V().drop()  // Delete all vertices and edges
```

---

## 6. Path Queries

### 6.1 Multi-Hop Traversals

```groovy
// Friends of friends (2 hops)
g.V().has('Person', 'name', 'Alice')
  .out('knows')
  .out('knows')

// 3 hops
g.V().has('name', 'Alice')
  .out('knows')
  .out('knows')
  .out('knows')

// Variable-length paths with repeat()
g.V().has('name', 'Alice')
  .repeat(out('knows')).times(2)

// Until condition
g.V().has('name', 'Alice')
  .repeat(out('knows')).until(has('name', 'Bob'))
```

### 6.2 path() - Capturing Paths

```groovy
// Get full path
g.V().has('name', 'Alice')
  .out('knows')
  .out('knows')
  .path()

// Path with specific values
g.V().has('name', 'Alice')
  .out('knows')
  .out('knows')
  .path().by('name')

// Path with labels
g.V().has('name', 'Alice').as('start')
  .out('knows').as('friend')
  .out('knows').as('fof')
  .path()
```

### 6.3 Shortest Path

```groovy
// Shortest path
g.V().has('name', 'Alice')
  .repeat(out('knows').simplePath()).until(has('name', 'Dave'))
  .path()
  .limit(1)

// All shortest paths
g.V().has('name', 'Alice')
  .repeat(out('knows').simplePath()).until(has('name', 'Dave'))
  .path()
  .group().by(count(local)).unfold()
  .order().by(keys)
  .limit(1).select(values).unfold()
```

### 6.4 simplePath() - Avoid Cycles

```groovy
// Prevent revisiting nodes
g.V().has('name', 'Alice')
  .repeat(out('knows').simplePath()).times(3)
  .path()
```

---

## 7. Aggregations and Grouping

### 7.1 Count, Sum, Mean, Min, Max

```groovy
// Count
g.V().hasLabel('Person').count()

// Sum
g.V().hasLabel('Person').values('age').sum()

// Mean (average)
g.V().hasLabel('Person').values('age').mean()

// Min and Max
g.V().hasLabel('Person').values('age').min()
g.V().hasLabel('Person').values('age').max()
```

### 7.2 Grouping with group()

```groovy
// Group by property
g.V().hasLabel('Person')
  .group().by('city')

// Group and count
g.V().hasLabel('Person')
  .group().by('city').by(count())

// Group with multiple aggregations
g.V().hasLabel('Person')
  .group()
  .by('city')
  .by(values('age').mean())
```

### 7.3 Collecting with fold()

```groovy
// Collect all names
g.V().hasLabel('Person')
  .values('name')
  .fold()

// Collect friends per person
g.V().hasLabel('Person').as('person')
  .out('knows').values('name').fold().as('friends')
  .select('person', 'friends').by('name')
```

---

## 8. Advanced Traversals

### 8.1 Branching with choose()

```groovy
// If-then-else
g.V().hasLabel('Person')
  .choose(values('age'))
    .option(gt(30), constant('senior'))
    .option(lte(30), constant('junior'))

// Multiple branches
g.V().hasLabel('Person')
  .choose(values('city'))
    .option('NYC', constant('East Coast'))
    .option('LA', constant('West Coast'))
    .option('SF', constant('West Coast'))
    .option(none, constant('Other'))
```

### 8.2 Union - Multiple Traversals

```groovy
// Combine results from different traversals
g.V().has('name', 'Alice')
  .union(
    out('knows'),
    out('follows')
  )

// Friends and followers
g.V().has('name', 'Alice')
  .union(
    out('knows').values('name'),
    in('follows').values('name')
  ).dedup()
```

### 8.3 Loops with repeat()

```groovy
// Repeat until condition
g.V().has('name', 'Alice')
  .repeat(out('knows'))
  .until(has('name', 'Dave'))

// Limit iterations
g.V().has('name', 'Alice')
  .repeat(out('knows')).times(3)

// Emit intermediate results
g.V().has('name', 'Alice')
  .repeat(out('knows')).times(3).emit()
```

### 8.4 Side Effects with sideEffect()

```groovy
// Execute side effect during traversal
g.V().hasLabel('Person')
  .sideEffect(properties('visitCount').drop())
  .sideEffect(property('visitCount', 0))
```

---

## 9. Practice Exercises

### Exercise 1: Basic Queries

Using Gremlin, write queries to:
1. Find all vertices with label 'Movie'
2. Find all people older than 28
3. Find all people in NYC
4. Count total number of 'knows' relationships

### Exercise 2: Traversals

1. Find all friends of Alice
2. Find friends of friends of Alice
3. Find all movies watched by Alice's friends
4. Find people who have no friends

### Exercise 3: Aggregations

1. Calculate average age of all people
2. Count how many friends each person has
3. Group people by city and count per city
4. Find the person with the most friends

### Exercise 4: Path Queries

1. Find shortest path from Alice to Dave
2. Find all paths of length 3 starting from Alice
3. Find all people within 2 hops of Alice

### Exercise 5: Graph Modifications

1. Create a new person named "Frank" aged 35
2. Create a 'knows' relationship from Alice to Frank
3. Update Frank's age to 36
4. Delete all 'watched' relationships

---

## 🔄 Cypher to Gremlin Translation Examples

| Cypher | Gremlin |
|--------|---------|
| `MATCH (n:Person) RETURN n` | `g.V().hasLabel('Person')` |
| `MATCH (n) WHERE n.age > 25` | `g.V().has('age', gt(25))` |
| `MATCH (a)-[:KNOWS]->(b)` | `g.V().outE('knows').inV()` |
| `MATCH (a)-[:KNOWS*1..3]->(b)` | `g.V().repeat(out('knows')).times(3)` |
| `RETURN count(n)` | `.count()` |
| `RETURN collect(n.name)` | `.values('name').fold()` |
| `CREATE (n:Person {name: "Alice"})` | `g.addV('Person').property('name', 'Alice')` |

---

## 🎯 Practice Dataset

Create this in Gremlin Console or AWS Neptune:

```groovy
// Create vertices
alice = g.addV('Person').property('name', 'Alice').property('age', 30).property('city', 'NYC').next()
bob = g.addV('Person').property('name', 'Bob').property('age', 28).property('city', 'LA').next()
carol = g.addV('Person').property('name', 'Carol').property('age', 32).property('city', 'NYC').next()
dave = g.addV('Person').property('name', 'Dave').property('age', 27).property('city', 'SF').next()

matrix = g.addV('Movie').property('title', 'The Matrix').property('year', 1999).next()
inception = g.addV('Movie').property('title', 'Inception').property('year', 2010).next()

// Create edges
g.V(alice).addE('knows').to(g.V(bob)).property('since', 2020).next()
g.V(alice).addE('knows').to(g.V(carol)).property('since', 2019).next()
g.V(bob).addE('knows').to(g.V(dave)).property('since', 2021).next()

g.V(alice).addE('watched').to(g.V(matrix)).property('rating', 5).next()
g.V(bob).addE('watched').to(g.V(matrix)).property('rating', 4).next()
g.V(carol).addE('watched').to(g.V(inception)).property('rating', 5).next()
```

---

## 🔁 Practice Assignment

**Port your Module 2 movie database to Gremlin:**

1. Create the same graph using Gremlin syntax
2. Rewrite all your Cypher queries in Gremlin
3. Compare performance and readability

---

## 🚀 Stretch Task

**Advanced Gremlin:**

1. Implement PageRank algorithm using Gremlin
2. Find strongly connected components
3. Implement a collaborative filtering recommendation engine

---

## 🧠 Preview Next Module

In **Module 4**, you'll learn **Graph Modeling** - how to design graph schemas for real-world use cases like fraud detection, knowledge graphs, and recommendation engines.

---

## 📚 Resources

- [TinkerPop Documentation](https://tinkerpop.apache.org/docs/current/reference/)
- [Gremlin Recipes](https://tinkerpop.apache.org/docs/current/recipes/)
- [AWS Neptune Gremlin](https://docs.aws.amazon.com/neptune/latest/userguide/access-graph-gremlin.html)

---

**Next:** [Module 4 - Graph Modeling →](../module-04-modeling/README.md)

**Previous:** [← Module 2 - Cypher](../module-02-cypher/README.md)
