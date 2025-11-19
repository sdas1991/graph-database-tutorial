// 02 - MATCH Queries
// This file demonstrates various MATCH patterns for querying graphs

// ============================================
// SETUP: Sample Data
// ============================================
// Run this first to create sample data

CREATE
  (alice:Person {name: "Alice", age: 30, city: "NYC", email: "alice@example.com"}),
  (bob:Person {name: "Bob", age: 28, city: "LA", email: "bob@example.com"}),
  (carol:Person {name: "Carol", age: 32, city: "NYC", email: "carol@example.com"}),
  (dave:Person {name: "Dave", age: 27, city: "SF", email: "dave@example.com"}),
  (eve:Person {name: "Eve", age: 29, city: "NYC", email: "eve@example.com"}),

  (matrix:Movie {title: "The Matrix", year: 1999, genre: "Sci-Fi"}),
  (inception:Movie {title: "Inception", year: 2010, genre: "Sci-Fi"}),
  (titanic:Movie {title: "Titanic", year: 1997, genre: "Drama"}),

  (alice)-[:KNOWS {since: 2020}]->(bob),
  (alice)-[:KNOWS {since: 2019}]->(carol),
  (bob)-[:KNOWS {since: 2021}]->(dave),
  (carol)-[:KNOWS {since: 2022}]->(eve),
  (dave)-[:KNOWS {since: 2020}]->(eve),
  (eve)-[:KNOWS {since: 2021}]->(alice),

  (alice)-[:WATCHED {rating: 5}]->(matrix),
  (alice)-[:WATCHED {rating: 4}]->(inception),
  (bob)-[:WATCHED {rating: 4}]->(matrix),
  (carol)-[:WATCHED {rating: 5}]->(inception),
  (dave)-[:WATCHED {rating: 3}]->(titanic),
  (eve)-[:WATCHED {rating: 5}]->(matrix);

// ============================================
// BASIC MATCH QUERIES
// ============================================

// Find all persons
MATCH (p:Person)
RETURN p;

// Find all movies
MATCH (m:Movie)
RETURN m.title, m.year, m.genre;

// Find a specific person by name
MATCH (p:Person {name: "Alice"})
RETURN p;

// Find all people in NYC
MATCH (p:Person {city: "NYC"})
RETURN p.name, p.age;

// ============================================
// RELATIONSHIP PATTERNS
// ============================================

// Find who Alice knows
MATCH (alice:Person {name: "Alice"})-[:KNOWS]->(friend)
RETURN friend.name;

// Find all KNOWS relationships
MATCH (a:Person)-[:KNOWS]->(b:Person)
RETURN a.name AS person, b.name AS knows;

// Find who knows Alice (incoming relationships)
MATCH (person:Person)-[:KNOWS]->(alice:Person {name: "Alice"})
RETURN person.name;

// Find mutual knowledge (bidirectional)
MATCH (alice:Person {name: "Alice"})-[:KNOWS]-(friend)
RETURN DISTINCT friend.name;

// ============================================
// MULTI-HOP PATTERNS
// ============================================

// Find friends of friends (2 hops)
MATCH (alice:Person {name: "Alice"})-[:KNOWS]->()-[:KNOWS]->(fof)
RETURN DISTINCT fof.name;

// Friends of friends who are not direct friends
MATCH (alice:Person {name: "Alice"})-[:KNOWS]->()-[:KNOWS]->(fof)
WHERE NOT (alice)-[:KNOWS]->(fof) AND alice <> fof
RETURN DISTINCT fof.name;

// 3-hop pattern
MATCH (alice:Person {name: "Alice"})-[:KNOWS]->()-[:KNOWS]->()-[:KNOWS]->(distant)
RETURN DISTINCT distant.name;

// ============================================
// MULTIPLE PATTERNS
// ============================================

// Find common friends
MATCH (alice:Person {name: "Alice"})-[:KNOWS]->(commonFriend:Person),
      (bob:Person {name: "Bob"})-[:KNOWS]->(commonFriend)
RETURN commonFriend.name;

// Find people who watched the same movie
MATCH (p1:Person)-[:WATCHED]->(m:Movie)<-[:WATCHED]-(p2:Person)
WHERE p1.name = "Alice" AND p1 <> p2
RETURN p2.name, m.title;

// ============================================
// VARIABLE-LENGTH PATHS
// ============================================

// Friends within 1-2 hops
MATCH (alice:Person {name: "Alice"})-[:KNOWS*1..2]-(friend)
RETURN DISTINCT friend.name;

// Friends within 1-3 hops
MATCH (alice:Person {name: "Alice"})-[:KNOWS*1..3]-(friend)
RETURN DISTINCT friend.name;

// All connected people (any distance)
MATCH (alice:Person {name: "Alice"})-[:KNOWS*]-(connected)
RETURN DISTINCT connected.name;

// ============================================
// SHORTEST PATH
// ============================================

// Shortest path between Alice and Dave
MATCH path = shortestPath(
  (alice:Person {name: "Alice"})-[:KNOWS*]-(dave:Person {name: "Dave"})
)
RETURN path, length(path) AS hops;

// All shortest paths
MATCH path = allShortestPaths(
  (alice:Person {name: "Alice"})-[:KNOWS*]-(dave:Person {name: "Dave"})
)
RETURN path;

// ============================================
// OPTIONAL MATCH
// ============================================

// Find all people and their friends (even if they have none)
MATCH (p:Person)
OPTIONAL MATCH (p)-[:KNOWS]->(friend)
RETURN p.name, collect(friend.name) AS friends;

// Find people and movies they watched (even if they watched none)
MATCH (p:Person)
OPTIONAL MATCH (p)-[:WATCHED]->(m:Movie)
RETURN p.name, collect(m.title) AS moviesWatched;

// ============================================
// NAMED PATHS
// ============================================

// Store path in variable
MATCH path = (alice:Person {name: "Alice"})-[:KNOWS*1..2]-(friend)
RETURN path;

// Get nodes and relationships from path
MATCH path = (a:Person)-[:KNOWS*1..3]-(b:Person)
WHERE a.name = "Alice" AND b.name = "Eve"
RETURN nodes(path), relationships(path), length(path);

// ============================================
// RELATIONSHIP PROPERTIES IN MATCH
// ============================================

// Match relationships with specific properties
MATCH (a:Person)-[k:KNOWS]->(b:Person)
WHERE k.since >= 2020
RETURN a.name, b.name, k.since;

// Get relationship details
MATCH (a:Person)-[r:KNOWS]->(b:Person)
RETURN a.name, type(r) AS relType, properties(r) AS relProps, b.name;

// ============================================
// COMBINING DIFFERENT RELATIONSHIP TYPES
// ============================================

// Find social connections and movie preferences
MATCH (p:Person {name: "Alice"})-[:KNOWS]->(friend)-[:WATCHED]->(movie)
RETURN friend.name, movie.title;

// ============================================
// TIP: View results in Neo4j Browser
// ============================================
// These queries are best visualized in Neo4j Browser at http://localhost:7474
// The graph visualization helps understand relationship patterns
