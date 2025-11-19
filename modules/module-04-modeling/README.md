# Module 4 — Graph Modeling Deep Dive

**Welcome to Module 4!** 🎨

In this module, you'll learn how to design effective graph data models for real-world use cases. Good modeling is critical for performance and query expressiveness.

---

## 📖 Table of Contents

1. [Graph Modeling Principles](#1-graph-modeling-principles)
2. [Social Networks](#2-social-networks)
3. [Identity Graphs](#3-identity-graphs)
4. [Fraud Detection](#4-fraud-detection)
5. [Knowledge Graphs](#5-knowledge-graphs)
6. [Recommendation Engines](#6-recommendation-engines)
7. [Hierarchical Data](#7-hierarchical-data)
8. [SQL vs Graph Comparisons](#8-sql-vs-graph-comparisons)

---

## 1. Graph Modeling Principles

### 1.1 Core Principles

**✅ DO:**
- Model **relationships explicitly** as edges
- Use **labels** to categorize nodes
- Store **attributes as properties**
- Keep the **graph normalized** (avoid redundancy)
- Think about **query patterns** when designing

**❌ DON'T:**
- Store relationships in node properties (use edges instead)
- Create overly generic models (use specific labels)
- Duplicate data unnecessarily
- Create supernodes without mitigation strategies

### 1.2 Modeling Questions to Ask

Before designing your graph schema:

1. **What are the entities?** → Become nodes
2. **What are the relationships?** → Become edges
3. **What queries will I run?** → Influences structure
4. **What are the access patterns?** → Affects indexing
5. **What are the cardinalities?** → One-to-many, many-to-many

### 1.3 Nodes vs Properties vs Edges

**When to use a Node:**
- Entity has its own identity
- You'll query it independently
- It has relationships to other entities

**When to use a Property:**
- Simple attribute
- Not queried independently
- No relationships to other entities

**When to use an Edge:**
- Connection between entities
- Has meaning (friendship, purchase, etc.)
- May have properties (since, weight, etc.)

**Example:**

```
❌ BAD: City as property
(Alice:Person {name: "Alice", city: "NYC"})

✅ GOOD: City as node
(Alice:Person {name: "Alice"})-[:LIVES_IN]->(NYC:City {name: "NYC", population: 8000000})
```

**Why?** Now you can query "all people in NYC" efficiently and model city-to-city relationships.

---

## 2. Social Networks

### 2.1 Basic Social Graph

```
(User)-[:FOLLOWS]->(User)
(User)-[:FRIENDS_WITH]-(User)
(User)-[:POSTED]->(Post)
(User)-[:LIKED]->(Post)
(Post)-[:TAGGED]->(User)
(User)-[:COMMENTED]->(Post)
```

**Cypher Implementation:**

```cypher
// Users
CREATE (alice:User {id: "u1", name: "Alice", email: "alice@example.com"})
CREATE (bob:User {id: "u2", name: "Bob", email: "bob@example.com"})

// Social relationships
CREATE (alice)-[:FOLLOWS {since: datetime()}]->(bob)
CREATE (alice)-[:FRIENDS_WITH {since: date("2020-01-15")}]-(bob)

// Posts
CREATE (post1:Post {
  id: "p1",
  content: "My first post!",
  createdAt: datetime(),
  likes: 0
})

CREATE (alice)-[:POSTED]->(post1)
CREATE (bob)-[:LIKED {timestamp: datetime()}]->(post1)
```

### 2.2 Common Social Queries

```cypher
// Find mutual friends
MATCH (me:User {name: "Alice"})-[:FRIENDS_WITH]-(friend)-[:FRIENDS_WITH]-(mutualFriend)
WHERE NOT (me)-[:FRIENDS_WITH]-(mutualFriend)
RETURN mutualFriend.name, count(friend) AS commonFriends
ORDER BY commonFriends DESC
LIMIT 10

// Friend recommendations (friends of friends)
MATCH (me:User {name: "Alice"})-[:FRIENDS_WITH*2]-(recommended:User)
WHERE NOT (me)-[:FRIENDS_WITH]-(recommended) AND me <> recommended
RETURN recommended.name, count(*) AS score
ORDER BY score DESC
LIMIT 5

// Find influencers (most followed)
MATCH (u:User)<-[:FOLLOWS]-()
RETURN u.name, count(*) AS followers
ORDER BY followers DESC
LIMIT 10

// Activity feed (posts from friends)
MATCH (me:User {name: "Alice"})-[:FRIENDS_WITH]-(friend)-[:POSTED]->(post:Post)
RETURN friend.name, post.content, post.createdAt
ORDER BY post.createdAt DESC
LIMIT 20
```

### 2.3 Extending the Model

```
(User)-[:JOINED]->(Group)
(Group)-[:HAS_ADMIN]->(User)
(User)-[:SHARED]->(Post)
(Post)-[:MENTIONS]->(User)
(Post)-[:CONTAINS]->(Hashtag)
```

---

## 3. Identity Graphs

Identity graphs link multiple identifiers to a single person across systems.

### 3.1 Identity Graph Model

```
(Person)
  ├─[:HAS_EMAIL]->(Email)
  ├─[:HAS_PHONE]->(Phone)
  ├─[:HAS_DEVICE]->(Device)
  ├─[:HAS_ACCOUNT]->(Account)
  └─[:HAS_ADDRESS]->(Address)

(Device)-[:CONNECTED_FROM]->(IPAddress)
```

**Cypher Schema:**

```cypher
// Create identity nodes
CREATE (person:Person {id: "p1", name: "Alice Johnson"})

CREATE (email1:Email {address: "alice@personal.com"})
CREATE (email2:Email {address: "alice.j@work.com"})
CREATE (phone:Phone {number: "+1234567890"})
CREATE (device:Device {id: "iPhone-12-ABC123", type: "mobile"})
CREATE (ip:IPAddress {address: "192.168.1.1"})

// Link identity
CREATE (person)-[:HAS_EMAIL]->(email1)
CREATE (person)-[:HAS_EMAIL]->(email2)
CREATE (person)-[:HAS_PHONE]->(phone)
CREATE (person)-[:HAS_DEVICE]->(device)
CREATE (device)-[:CONNECTED_FROM]->(ip)
```

### 3.2 Identity Resolution Queries

```cypher
// Find all identities linked to an email
MATCH (email:Email {address: "alice@personal.com"})<-[:HAS_EMAIL]-(person:Person)
MATCH (person)-[:HAS_EMAIL|HAS_PHONE|HAS_DEVICE|HAS_ADDRESS]->(identity)
RETURN person, collect(identity) AS allIdentities

// Find possible duplicate persons (same device)
MATCH (p1:Person)-[:HAS_DEVICE]->(device:Device)<-[:HAS_DEVICE]-(p2:Person)
WHERE p1 <> p2
RETURN p1, p2, device

// Merge duplicate persons
MATCH (p1:Person {id: "p1"}), (p2:Person {id: "p2_duplicate"})
MATCH (p2)-[r]->(identity)
CREATE (p1)-[r2:rel_type]->(identity)
SET r2 = properties(r)
DETACH DELETE p2
```

---

## 4. Fraud Detection

Graph databases excel at finding fraud patterns through connected data.

### 4.1 Fraud Detection Model

```
(Customer)
  ├─[:OWNS]->(Account)
  ├─[:USES]->(Device)
  ├─[:HAS_ADDRESS]->(Address)
  └─[:HAS_PHONE]->(Phone)

(Account)
  └─[:TRANSACTION {amount, timestamp}]->(Merchant)

(Device)
  └─[:CONNECTED_FROM]->(IPAddress)
```

**Cypher Schema:**

```cypher
CREATE (alice:Customer {id: "c1", name: "Alice", risk_score: 0})
CREATE (bob:Customer {id: "c2", name: "Bob", risk_score: 0})
CREATE (fraudster:Customer {id: "c3", name: "Fraudster", flagged: true})

CREATE (acct1:Account {number: "12345"})
CREATE (acct2:Account {number: "67890"})
CREATE (acct3:Account {number: "11111"})

CREATE (device1:Device {id: "iPhone-ABC"})
CREATE (device2:Device {id: "Android-XYZ"})

CREATE (ip1:IPAddress {address: "192.168.1.1", country: "US"})
CREATE (ip2:IPAddress {address: "203.0.113.45", country: "RU"})

CREATE (merchant:Merchant {name: "Amazon", category: "retail"})

// Relationships
CREATE (alice)-[:OWNS]->(acct1)
CREATE (bob)-[:OWNS]->(acct2)
CREATE (fraudster)-[:OWNS]->(acct3)

CREATE (alice)-[:USES]->(device1)
CREATE (fraudster)-[:USES]->(device1)  // Shared device - FRAUD SIGNAL

CREATE (device1)-[:CONNECTED_FROM]->(ip1)
CREATE (device2)-[:CONNECTED_FROM]->(ip2)

CREATE (acct1)-[:TRANSACTION {amount: 100, timestamp: datetime()}]->(merchant)
CREATE (acct3)-[:TRANSACTION {amount: 1000, timestamp: datetime()}]->(merchant)
```

### 4.2 Fraud Detection Queries

```cypher
// Find accounts sharing devices (fraud ring)
MATCH (a1:Account)<-[:OWNS]-(c1:Customer)-[:USES]->(device:Device)<-[:USES]-(c2:Customer)-[:OWNS]->(a2:Account)
WHERE a1 <> a2
RETURN c1, c2, device, a1, a2

// Find rapid transactions from different locations
MATCH (acct:Account)-[:TRANSACTION]->(merchant)
WITH acct, collect(merchant) AS transactions
WHERE size(transactions) > 10
MATCH (acct)<-[:OWNS]-(customer)-[:USES]->(device)-[:CONNECTED_FROM]->(ip)
WITH customer, acct, count(DISTINCT ip.country) AS countries
WHERE countries > 2
RETURN customer, acct, countries

// First-party fraud (customer opens multiple accounts)
MATCH (c1:Customer)-[:HAS_PHONE]->(phone:Phone)<-[:HAS_PHONE]-(c2:Customer)
WHERE c1 <> c2
RETURN c1, c2, phone

// Mule account detection (receives/sends quickly)
MATCH (acct:Account)-[t:TRANSACTION]->(merchant)
WITH acct, collect(t) AS transactions,
     min(t.timestamp) AS firstTx,
     max(t.timestamp) AS lastTx
WHERE size(transactions) > 5
  AND duration.between(firstTx, lastTx).hours < 1
RETURN acct, size(transactions) AS txCount, firstTx, lastTx

// Graph-based risk scoring
MATCH (customer:Customer)-[:OWNS]->(acct:Account)
OPTIONAL MATCH (customer)-[:USES]->(device:Device)<-[:USES]-(other:Customer)
WHERE other.flagged = true
WITH customer, count(DISTINCT other) AS fraudConnections
SET customer.risk_score = fraudConnections * 10
RETURN customer.name, customer.risk_score
```

---

## 5. Knowledge Graphs

Knowledge graphs model entities and their semantic relationships.

### 5.1 Knowledge Graph Model

```
(Entity)-[:IS_A]->(Category)
(Entity)-[:PART_OF]->(Entity)
(Entity)-[:RELATED_TO]->(Entity)
(Entity)-[:LOCATED_IN]->(Location)
```

**Example: Movie Knowledge Graph**

```cypher
// Entities
CREATE (neo:Person {name: "Keanu Reeves", birthYear: 1964})
CREATE (matrix:Movie {title: "The Matrix", year: 1999})
CREATE (sciFi:Genre {name: "Sci-Fi"})
CREATE (action:Genre {name: "Action"})
CREATE (wachowski:Person {name: "Lana Wachowski"})

// Relationships
CREATE (neo)-[:ACTED_IN {role: "Neo"}]->(matrix)
CREATE (wachowski)-[:DIRECTED]->(matrix)
CREATE (matrix)-[:HAS_GENRE]->(sciFi)
CREATE (matrix)-[:HAS_GENRE]->(action)

// Semantic relationships
CREATE (neo)-[:KNOWN_FOR]->(matrix)
CREATE (matrix)-[:INFLUENCED]->(inception:Movie {title: "Inception"})
```

### 5.2 Knowledge Graph Queries

```cypher
// Find similar movies (shared genres and actors)
MATCH (m1:Movie {title: "The Matrix"})-[:HAS_GENRE]->(genre)<-[:HAS_GENRE]-(m2:Movie)
MATCH (m1)<-[:ACTED_IN]-(actor)-[:ACTED_IN]->(m2)
WHERE m1 <> m2
RETURN m2.title, count(DISTINCT genre) + count(DISTINCT actor) AS similarity
ORDER BY similarity DESC

// Find career connections
MATCH path = (actor:Person)-[:ACTED_IN]->(:Movie)<-[:DIRECTED]-(director:Person)
RETURN actor.name, director.name, count(path) AS collaborations
ORDER BY collaborations DESC
```

---

## 6. Recommendation Engines

### 6.1 Collaborative Filtering Model

```
(User)-[:RATED {score}]->(Item)
(User)-[:VIEWED]->(Item)
(User)-[:PURCHASED]->(Item)
(Item)-[:SIMILAR_TO]->(Item)
(Item)-[:IN_CATEGORY]->(Category)
```

**Cypher Implementation:**

```cypher
CREATE (alice:User {name: "Alice"})
CREATE (bob:User {name: "Bob"})

CREATE (movie1:Movie {title: "The Matrix"})
CREATE (movie2:Movie {title: "Inception"})
CREATE (movie3:Movie {title: "Interstellar"})

CREATE (alice)-[:RATED {score: 5}]->(movie1)
CREATE (alice)-[:RATED {score: 4}]->(movie2)
CREATE (bob)-[:RATED {score: 5}]->(movie1)
CREATE (bob)-[:RATED {score: 5}]->(movie3)
```

### 6.2 Recommendation Queries

```cypher
// Collaborative filtering: Users who liked X also liked Y
MATCH (me:User {name: "Alice"})-[:RATED]->(movie:Movie)<-[:RATED]-(similar:User)
MATCH (similar)-[:RATED]->(recommendation:Movie)
WHERE NOT (me)-[:RATED]->(recommendation)
RETURN recommendation.title, count(*) AS score
ORDER BY score DESC
LIMIT 5

// Content-based: Similar items
MATCH (item:Movie {title: "The Matrix"})-[:HAS_GENRE]->(genre)<-[:HAS_GENRE]-(similar:Movie)
WHERE item <> similar
RETURN similar.title, count(genre) AS sharedGenres
ORDER BY sharedGenres DESC

// Personalized PageRank
MATCH (me:User {name: "Alice"})
CALL gds.pageRank.stream({
  nodeProjection: ['User', 'Movie'],
  relationshipProjection: 'RATED',
  seedProperty: 'seed'
})
YIELD nodeId, score
RETURN gds.util.asNode(nodeId).title AS movie, score
ORDER BY score DESC
LIMIT 10
```

---

## 7. Hierarchical Data

### 7.1 Organization Chart

```
(Company)
  └─[:HAS_DEPARTMENT]->(Department)
       └─[:HAS_EMPLOYEE]->(Employee)
            └─[:REPORTS_TO]->(Manager:Employee)
```

**Cypher Implementation:**

```cypher
CREATE (acme:Company {name: "Acme Corp"})
CREATE (eng:Department {name: "Engineering"})
CREATE (sales:Department {name: "Sales"})

CREATE (ceo:Employee {name: "CEO Alice", level: 1})
CREATE (cto:Employee {name: "CTO Bob", level: 2})
CREATE (dev1:Employee {name: "Dev Carol", level: 3})
CREATE (dev2:Employee {name: "Dev Dave", level: 3})

CREATE (acme)-[:HAS_DEPARTMENT]->(eng)
CREATE (eng)-[:HAS_EMPLOYEE]->(cto)
CREATE (cto)-[:REPORTS_TO]->(ceo)
CREATE (dev1)-[:REPORTS_TO]->(cto)
CREATE (dev2)-[:REPORTS_TO]->(cto)

// Find all reports under CTO (recursive)
MATCH (cto:Employee {name: "CTO Bob"})<-[:REPORTS_TO*]-(subordinate)
RETURN subordinate.name
```

### 7.2 Product Categories

```
(Category)-[:PARENT]->(Category)
(Product)-[:IN_CATEGORY]->(Category)
```

---

## 8. SQL vs Graph Comparisons

### 8.1 Friends of Friends

**SQL (complex joins):**
```sql
SELECT f2.name
FROM friendships f1
JOIN friendships f2 ON f1.friend_id = f2.user_id
WHERE f1.user_id = 1
  AND f2.friend_id NOT IN (
    SELECT friend_id FROM friendships WHERE user_id = 1
  )
  AND f2.friend_id <> 1;
```

**Graph (natural):**
```cypher
MATCH (me:Person)-[:KNOWS]->()-[:KNOWS]->(fof)
WHERE NOT (me)-[:KNOWS]->(fof) AND me <> fof
RETURN fof.name
```

### 8.2 Recommendation

**SQL:**
```sql
SELECT p.title, COUNT(*) as score
FROM purchases u1_purchases
JOIN purchases u2_purchases ON u1_purchases.product_id = u2_purchases.product_id
JOIN products p ON p.id = u2_purchases.product_id
WHERE u1_purchases.user_id = 1
  AND u2_purchases.user_id <> 1
  AND p.id NOT IN (SELECT product_id FROM purchases WHERE user_id = 1)
GROUP BY p.title
ORDER BY score DESC;
```

**Graph:**
```cypher
MATCH (me:User)-[:PURCHASED]->(p:Product)<-[:PURCHASED]-(other:User)
MATCH (other)-[:PURCHASED]->(rec:Product)
WHERE NOT (me)-[:PURCHASED]->(rec)
RETURN rec.title, count(*) AS score
ORDER BY score DESC
```

---

## 🎯 Modeling Exercise

**Design a graph model for a ride-sharing app (Uber/Lyft):**

Entities:
- Drivers
- Riders
- Trips
- Locations
- Payments
- Vehicles
- Ratings

Include:
- Relationships
- Properties
- Sample queries

---

## 🔁 Practice Assignment

**Choose one domain and build a complete model:**

1. E-commerce platform
2. Healthcare system (patients, doctors, treatments)
3. Supply chain (suppliers, warehouses, products)
4. Educational platform (students, courses, assignments)

---

## 🚀 Stretch Task

**Model a real production system:**

Take a production SQL database and:
1. Convert the schema to a graph model
2. Write equivalent queries in Cypher
3. Benchmark performance differences
4. Identify queries that became simpler

---

**Next:** [Module 5 - Movie Recommendation Project →](../module-05-project-movie-recommendation/README.md)

**Previous:** [← Module 3 - Gremlin](../module-03-gremlin/README.md)
