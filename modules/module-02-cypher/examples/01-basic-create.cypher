// 01 - Basic Node and Relationship Creation
// This file contains examples of creating nodes and relationships in Neo4j

// ============================================
// CREATING INDIVIDUAL NODES
// ============================================

// Create a simple node with label
CREATE (p:Person)
RETURN p;

// Create node with properties
CREATE (alice:Person {
  name: "Alice Johnson",
  age: 30,
  email: "alice@example.com"
})
RETURN alice;

// Create node with multiple labels
CREATE (john:Person:Employee {
  name: "John Smith",
  empId: "E12345",
  department: "Engineering"
})
RETURN john;

// ============================================
// CREATING MULTIPLE NODES AT ONCE
// ============================================

CREATE
  (bob:Person {name: "Bob", age: 28}),
  (carol:Person {name: "Carol", age: 32}),
  (dave:Person {name: "Dave", age: 27})
RETURN bob, carol, dave;

// ============================================
// CREATING NODES WITH VARIOUS DATA TYPES
// ============================================

CREATE (example:DataTypes {
  // Strings
  name: "Example",
  description: "A node with various data types",

  // Numbers
  age: 30,
  height: 5.9,

  // Boolean
  active: true,
  verified: false,

  // Lists
  tags: ["technology", "graph", "database"],
  scores: [95, 87, 92, 88],

  // Temporal types
  birthDate: date("1993-05-15"),
  createdAt: datetime("2024-01-15T10:30:00"),

  // NULL values are omitted
  middleName: null
})
RETURN example;

// ============================================
// CREATING RELATIONSHIPS
// ============================================

// Create nodes and relationship together
CREATE (alice:Person {name: "Alice"})-[:KNOWS {since: 2020}]->(bob:Person {name: "Bob"})
RETURN alice, bob;

// Create relationship between existing nodes
MATCH (alice:Person {name: "Alice"}), (carol:Person {name: "Carol"})
CREATE (alice)-[:KNOWS {since: 2019, type: "friend"}]->(carol)
RETURN alice, carol;

// ============================================
// CREATING A COMPLETE GRAPH
// ============================================

CREATE
  (alice:Person {name: "Alice", age: 30, city: "NYC"}),
  (bob:Person {name: "Bob", age: 28, city: "LA"}),
  (carol:Person {name: "Carol", age: 32, city: "NYC"}),
  (dave:Person {name: "Dave", age: 27, city: "SF"}),

  (matrix:Movie {title: "The Matrix", year: 1999, rating: 8.7}),
  (inception:Movie {title: "Inception", year: 2010, rating: 8.8}),

  (alice)-[:KNOWS {since: 2020}]->(bob),
  (alice)-[:KNOWS {since: 2019}]->(carol),
  (bob)-[:KNOWS {since: 2021}]->(dave),
  (carol)-[:KNOWS {since: 2022}]->(dave),

  (alice)-[:WATCHED {date: date("2024-01-15"), rating: 5}]->(matrix),
  (alice)-[:WATCHED {date: date("2024-02-01"), rating: 5}]->(inception),
  (bob)-[:WATCHED {date: date("2024-01-20"), rating: 4}]->(matrix),
  (carol)-[:WATCHED {date: date("2024-01-25"), rating: 5}]->(inception);

// ============================================
// CREATING WITH EXPRESSIONS
// ============================================

// Use timestamp functions
CREATE (p:Person {
  name: "Dynamic",
  createdAt: datetime(),
  createdDate: date(),
  randomId: randomUUID()
})
RETURN p;

// ============================================
// TIP: Clear database before practicing
// ============================================
// WARNING: This deletes ALL data
// MATCH (n) DETACH DELETE n;
