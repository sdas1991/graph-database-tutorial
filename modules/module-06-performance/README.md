# Module 6 — Performance & Indexing

**Welcome to Module 6!** ⚡

Learn how to optimize graph database queries, create effective indexes, and handle large-scale graph data.

---

## 📖 Table of Contents

1. [Index Types](#1-index-types)
2. [Query Optimization](#2-query-optimization)
3. [Graph Partitioning](#3-graph-partitioning)
4. [Handling Supernodes](#4-handling-supernodes)
5. [Memory vs Disk](#5-memory-vs-disk)
6. [Monitoring & Profiling](#6-monitoring--profiling)

---

## 1. Index Types

### 1.1 Single Property Indexes

```cypher
// Create single property index
CREATE INDEX person_name IF NOT EXISTS FOR (p:Person) ON (p.name);
CREATE INDEX movie_title IF NOT EXISTS FOR (m:Movie) ON (m.title);
CREATE INDEX user_email IF NOT EXISTS FOR (u:User) ON (u.email);

// List all indexes
SHOW INDEXES;

// Drop index
DROP INDEX person_name IF EXISTS;
```

**When to use:** Frequently queried single properties (lookups, WHERE clauses)

### 1.2 Composite Indexes

```cypher
// Index on multiple properties
CREATE INDEX movie_year_rating IF NOT EXISTS
FOR (m:Movie) ON (m.year, m.rating);

// Query using composite index
MATCH (m:Movie)
WHERE m.year = 1999 AND m.rating > 8.0
RETURN m.title;
```

**When to use:** Queries that filter on multiple properties together

### 1.3 Text Indexes (Full-Text Search)

```cypher
// Create full-text index
CREATE FULLTEXT INDEX movieTitleSearch IF NOT EXISTS
FOR (m:Movie) ON EACH [m.title, m.plot];

// Use full-text search
CALL db.index.fulltext.queryNodes("movieTitleSearch", "matrix")
YIELD node, score
RETURN node.title, score;

// Search with wildcards
CALL db.index.fulltext.queryNodes("movieTitleSearch", "inter*")
YIELD node
RETURN node.title;
```

**When to use:** Searching text content, autocomplete, fuzzy matching

### 1.4 Unique Constraints

```cypher
// Create unique constraint (also creates index)
CREATE CONSTRAINT user_email_unique IF NOT EXISTS
FOR (u:User) REQUIRE u.email IS UNIQUE;

CREATE CONSTRAINT movie_id_unique IF NOT EXISTS
FOR (m:Movie) REQUIRE m.id IS UNIQUE;

// Query benefits from constraint's index
MATCH (u:User {email: "alice@example.com"})
RETURN u;
```

---

## 2. Query Optimization

### 2.1 Start with Specific Nodes

```cypher
// ❌ BAD: Scans all movies first
MATCH (m:Movie)
WHERE m.year > 2000
MATCH (u:User)-[:RATED]->(m)
RETURN u.name, m.title;

// ✅ GOOD: Start with indexed user lookup
MATCH (u:User {name: "Alice"})-[:RATED]->(m:Movie)
WHERE m.year > 2000
RETURN u.name, m.title;
```

### 2.2 Filter Early

```cypher
// ❌ BAD: Filter after traversal
MATCH (u:User)-[:RATED]->(m:Movie)-[:HAS_GENRE]->(g:Genre)
WHERE u.name = "Alice" AND m.rating > 8.0
RETURN g.name;

// ✅ GOOD: Filter before traversal
MATCH (u:User {name: "Alice"})-[:RATED]->(m:Movie)
WHERE m.rating > 8.0
MATCH (m)-[:HAS_GENRE]->(g:Genre)
RETURN g.name;
```

### 2.3 Use LIMIT Aggressively

```cypher
// Prevent runaway queries
MATCH (u:User)-[:RATED]->(m:Movie)
RETURN m.title
LIMIT 100;

// With variable-length paths
MATCH path = (a:Person)-[:KNOWS*1..5]-(b:Person)
RETURN path
LIMIT 50;
```

### 2.4 Avoid OPTIONAL MATCH When Possible

```cypher
// ❌ SLOW: Optional match can be expensive
MATCH (u:User)
OPTIONAL MATCH (u)-[:RATED]->(m:Movie)
RETURN u.name, collect(m.title);

// ✅ FASTER: Use count if existence is all you need
MATCH (u:User)
RETURN u.name, size((u)-[:RATED]->()) AS movieCount;
```

### 2.5 Use EXPLAIN and PROFILE

```cypher
// EXPLAIN: Show query plan without executing
EXPLAIN
MATCH (u:User {name: "Alice"})-[:RATED]->(m:Movie)
RETURN m.title;

// PROFILE: Execute and show actual performance
PROFILE
MATCH (u:User {name: "Alice"})-[:RATED]->(m:Movie)
RETURN m.title;
```

**Read PROFILE output:**
- **db hits**: Lower is better
- **rows**: Number of results at each step
- **Operator**: Index seek vs. label scan

---

## 3. Graph Partitioning

### 3.1 Vertical Partitioning (By Label)

Split different node types across databases:

```
Database 1: Users, Ratings
Database 2: Movies, Genres, Actors
```

**Pros:** Isolate workloads
**Cons:** Complex join queries

### 3.2 Horizontal Partitioning (By Property)

Split nodes by property value:

```
Database 1: Movies where year < 2000
Database 2: Movies where year >= 2000
```

**Implementation:**
```cypher
// Route query to correct shard
// In application code:
if movie.year < 2000:
    query_db1()
else:
    query_db2()
```

### 3.3 Graph Sharding Best Practices

- **Minimize cross-shard queries**
- **Shard by access patterns** (e.g., by user region)
- **Use distributed graph databases** (Neptune, JanusGraph) for automatic sharding

---

## 4. Handling Supernodes

### 4.1 Identify Supernodes

```cypher
// Find nodes with high degree
MATCH (n)
RETURN labels(n) AS label, n.name AS name, size((n)--()) AS degree
ORDER BY degree DESC
LIMIT 20;

// Find nodes with many outgoing relationships
MATCH (n)-[r]->()
RETURN labels(n) AS label, n.name AS name, count(r) AS outDegree
ORDER BY outDegree DESC
LIMIT 20;
```

### 4.2 Mitigation Strategy 1: Denormalize

```cypher
// ❌ BAD: Query supernode every time
MATCH (celebrity:Person)<-[:FOLLOWS]-(follower:User)
RETURN count(follower);

// ✅ GOOD: Cache count as property
MATCH (celebrity:Person {name: "TaylorSwift"})
RETURN celebrity.followerCount;

// Update count periodically
MATCH (celebrity:Person {name: "TaylorSwift"})<-[:FOLLOWS]-(follower)
WITH celebrity, count(follower) AS cnt
SET celebrity.followerCount = cnt;
```

### 4.2 Mitigation Strategy 2: Limit Traversal

```cypher
// Don't load all relationships
MATCH (celebrity:Person)<-[r:FOLLOWS]-(follower:User)
RETURN follower.name
LIMIT 100;

// Use WHERE for filtering before expansion
MATCH (celebrity:Person)<-[r:FOLLOWS]-(follower:User)
WHERE follower.country = "US"
RETURN follower.name;
```

### 4.3 Mitigation Strategy 3: Intermediate Nodes

```cypher
// ❌ BAD: Direct supernode
(Celebrity)<-[:FOLLOWS]-(User1)
(Celebrity)<-[:FOLLOWS]-(User2)
...10M edges...

// ✅ GOOD: Fan-out structure
(Celebrity)-[:HAS_FOLLOWER_GROUP]->(Group1)-[:CONTAINS]->(User1)
(Celebrity)-[:HAS_FOLLOWER_GROUP]->(Group2)-[:CONTAINS]->(User2)

// Group by country, date, etc.
```

### 4.4 Mitigation Strategy 4: Sampling

```cypher
// Random sample of followers
MATCH (celebrity:Person {name: "TaylorSwift"})<-[:FOLLOWS]-(follower:User)
WITH follower, rand() AS r
WHERE r < 0.01  // 1% sample
RETURN count(follower);
```

---

## 5. Memory vs Disk

### 5.1 Memory Configuration

```conf
# neo4j.conf

# Heap memory (for query execution)
dbms.memory.heap.initial_size=2g
dbms.memory.heap.max_size=4g

# Page cache (for graph storage)
dbms.memory.pagecache.size=4g

# Transaction state
dbms.memory.transaction.global_max_size=1g
```

### 5.2 Memory Recommendations

| Graph Size | Heap | Page Cache |
|------------|------|------------|
| < 1 GB | 2 GB | 2 GB |
| 1-10 GB | 4 GB | 8 GB |
| 10-100 GB | 8 GB | 32 GB |
| 100+ GB | 16 GB | 64+ GB |

**Formula:**
- Heap: 1/4 to 1/2 of available RAM
- Page Cache: Remaining RAM minus OS (2-4 GB)

### 5.3 Monitor Memory Usage

```cypher
// Check memory usage
CALL dbms.queryJmx('org.neo4j:instance=kernel#0,name=Memory Pool') YIELD attributes
RETURN attributes;

// Transaction memory
CALL dbms.listTransactions();
```

---

## 6. Monitoring & Profiling

### 6.1 Query Logging

```conf
# neo4j.conf

# Log slow queries
dbms.logs.query.enabled=true
dbms.logs.query.threshold=1s
dbms.logs.query.parameter_logging_enabled=true
```

### 6.2 Metrics to Monitor

1. **Query latency** (p50, p95, p99)
2. **DB hits per query**
3. **Cache hit ratio**
4. **Transaction throughput**
5. **Disk I/O**
6. **Memory usage**

### 6.3 Production Monitoring

```cypher
// Active queries
CALL dbms.listQueries();

// Kill long-running query
CALL dbms.killQuery('query-123');

// Database statistics
CALL apoc.meta.stats();

// Node/relationship counts
MATCH (n) RETURN count(n) AS nodes;
MATCH ()-[r]->() RETURN count(r) AS relationships;
```

### 6.4 Neo4j Query Log Analysis

```bash
# Parse query log for slow queries
grep "ms" /var/log/neo4j/query.log | sort -t'|' -k3 -nr | head -20

# Find most common queries
grep "ms" /var/log/neo4j/query.log | awk -F'|' '{print $2}' | sort | uniq -c | sort -nr
```

---

## 🎯 Performance Checklist

Before going to production:

- [ ] Create indexes on all frequently queried properties
- [ ] Add unique constraints for ID fields
- [ ] Profile all critical queries with `PROFILE`
- [ ] Configure appropriate heap and page cache
- [ ] Enable query logging
- [ ] Identify and mitigate supernodes
- [ ] Set up monitoring (Prometheus, Grafana)
- [ ] Establish query timeouts
- [ ] Test with production-scale data
- [ ] Document query performance baselines

---

## 🔁 Practice Assignment

**Optimize a slow query:**

1. Take a complex query from Module 5
2. Run PROFILE to identify bottlenecks
3. Add appropriate indexes
4. Rewrite query for better performance
5. Compare before/after metrics

---

## 🚀 Stretch Task

**Build a performance testing suite:**

1. Generate large dataset (1M+ nodes)
2. Benchmark query performance
3. Test different index strategies
4. Measure impact of supernodes
5. Document optimization recommendations

---

**Next:** [Module 7 - Advanced Concepts →](../module-07-advanced/README.md)

**Previous:** [← Module 5 - Movie Recommendation Project](../module-05-project-movie-recommendation/README.md)
