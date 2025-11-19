# Module 5 — Real Graph Project: Movie Recommendation System

**Welcome to Module 5!** 🎬

In this hands-on project, you'll build a complete movie recommendation system using both Cypher and Gremlin. This is your first real-world graph application!

---

## 📖 Project Overview

**What You'll Build:**
- Movie database with actors, directors, genres
- Multiple recommendation algorithms:
  - Collaborative filtering
  - Content-based recommendations
  - Hybrid approach
- Data loading scripts
- Performance optimizations
- Query API

---

## 1. Graph Schema

### 1.1 Node Types

```
(:Movie {
  id: String,
  title: String,
  year: Integer,
  rating: Float,
  plot: String
})

(:Person {
  id: String,
  name: String,
  birthYear: Integer
})

(:Genre {
  name: String
})

(:User {
  id: String,
  name: String,
  email: String
})
```

### 1.2 Relationship Types

```
(Person)-[:ACTED_IN {role: String}]->(Movie)
(Person)-[:DIRECTED]->(Movie)
(Movie)-[:HAS_GENRE]->(Genre)
(User)-[:RATED {score: Integer, timestamp: DateTime}]->(Movie)
(User)-[:REVIEWED {text: String, timestamp: DateTime}]->(Movie)
```

### 1.3 Visual Schema

```
     (Person)
        |
    [:ACTED_IN {role}]
        |
        v
     (Movie)--[:HAS_GENRE]-->(Genre)
        ^
        |
  [:RATED {score}]
        |
      (User)
```

---

## 2. Data Loading

### 2.1 Sample Dataset (Cypher)

Save this as `data/load-movies.cypher`:

```cypher
// Create Movies
CREATE (matrix:Movie {
  id: "m1",
  title: "The Matrix",
  year: 1999,
  rating: 8.7,
  plot: "A hacker discovers reality is a simulation"
})

CREATE (inception:Movie {
  id: "m2",
  title: "Inception",
  year: 2010,
  rating: 8.8,
  plot: "Thieves enter dreams to steal secrets"
})

CREATE (interstellar:Movie {
  id: "m3",
  title: "Interstellar",
  year: 2014,
  rating: 8.6,
  plot: "Astronauts travel through a wormhole"
})

CREATE (dark_knight:Movie {
  id: "m4",
  title: "The Dark Knight",
  year: 2008,
  rating: 9.0,
  plot: "Batman faces the Joker"
})

CREATE (prestige:Movie {
  id: "m5",
  title: "The Prestige",
  year: 2006,
  rating: 8.5,
  plot: "Two magicians become rivals"
})

// Create Persons
CREATE (keanu:Person {id: "p1", name: "Keanu Reeves", birthYear: 1964})
CREATE (leonardo:Person {id: "p2", name: "Leonardo DiCaprio", birthYear: 1974})
CREATE (matthew:Person {id: "p3", name: "Matthew McConaughey", birthYear: 1969})
CREATE (christian:Person {id: "p4", name: "Christian Bale", birthYear: 1974})
CREATE (nolan:Person {id: "p5", name: "Christopher Nolan", birthYear: 1970})
CREATE (wachowski:Person {id: "p6", name: "Lana Wachowski", birthYear: 1965})

// Create Genres
CREATE (scifi:Genre {name: "Sci-Fi"})
CREATE (action:Genre {name: "Action"})
CREATE (thriller:Genre {name: "Thriller"})
CREATE (drama:Genre {name: "Drama"})

// Acting relationships
CREATE (keanu)-[:ACTED_IN {role: "Neo"}]->(matrix)
CREATE (leonardo)-[:ACTED_IN {role: "Cobb"}]->(inception)
CREATE (matthew)-[:ACTED_IN {role: "Cooper"}]->(interstellar)
CREATE (christian)-[:ACTED_IN {role: "Batman"}]->(dark_knight)
CREATE (christian)-[:ACTED_IN {role: "Alfred Borden"}]->(prestige)

// Directing relationships
CREATE (wachowski)-[:DIRECTED]->(matrix)
CREATE (nolan)-[:DIRECTED]->(inception)
CREATE (nolan)-[:DIRECTED]->(interstellar)
CREATE (nolan)-[:DIRECTED]->(dark_knight)
CREATE (nolan)-[:DIRECTED]->(prestige)

// Genre relationships
CREATE (matrix)-[:HAS_GENRE]->(scifi)
CREATE (matrix)-[:HAS_GENRE]->(action)
CREATE (inception)-[:HAS_GENRE]->(scifi)
CREATE (inception)-[:HAS_GENRE]->(thriller)
CREATE (interstellar)-[:HAS_GENRE]->(scifi)
CREATE (interstellar)-[:HAS_GENRE]->(drama)
CREATE (dark_knight)-[:HAS_GENRE]->(action)
CREATE (dark_knight)-[:HAS_GENRE]->(thriller)
CREATE (prestige)-[:HAS_GENRE]->(thriller)
CREATE (prestige)-[:HAS_GENRE]->(drama)

// Create Users
CREATE (alice:User {id: "u1", name: "Alice", email: "alice@example.com"})
CREATE (bob:User {id: "u2", name: "Bob", email: "bob@example.com"})
CREATE (carol:User {id: "u3", name: "Carol", email: "carol@example.com"})
CREATE (dave:User {id: "u4", name: "Dave", email: "dave@example.com"})

// User ratings
CREATE (alice)-[:RATED {score: 5, timestamp: datetime()}]->(matrix)
CREATE (alice)-[:RATED {score: 4, timestamp: datetime()}]->(inception)
CREATE (alice)-[:RATED {score: 5, timestamp: datetime()}]->(interstellar)

CREATE (bob)-[:RATED {score: 5, timestamp: datetime()}]->(matrix)
CREATE (bob)-[:RATED {score: 5, timestamp: datetime()}]->(dark_knight)
CREATE (bob)-[:RATED {score: 3, timestamp: datetime()}]->(interstellar)

CREATE (carol)-[:RATED {score: 4, timestamp: datetime()}]->(inception)
CREATE (carol)-[:RATED {score: 5, timestamp: datetime()}]->(prestige)
CREATE (carol)-[:RATED {score: 4, timestamp: datetime()}]->(dark_knight)

CREATE (dave)-[:RATED {score: 5, timestamp: datetime()}]->(interstellar)
CREATE (dave)-[:RATED {score: 4, timestamp: datetime()}]->(prestige)
CREATE (dave)-[:RATED {score: 5, timestamp: datetime()}]->(inception);
```

### 2.2 Load Data

```bash
# Using Neo4j Browser (http://localhost:7474)
# Copy and paste the content of load-movies.cypher

# Or using cypher-shell
cat data/load-movies.cypher | cypher-shell -u neo4j -p graphdb123
```

---

## 3. Recommendation Algorithms

### 3.1 Collaborative Filtering

**Concept:** "Users who liked similar movies will like similar movies in the future"

```cypher
// Find recommendations for Alice based on similar users
MATCH (me:User {name: "Alice"})-[r1:RATED]->(m:Movie)<-[r2:RATED]-(other:User)
WHERE r1.score >= 4 AND r2.score >= 4

WITH me, other, COUNT(m) AS commonMovies, SUM(abs(r1.score - r2.score)) AS scoreDiff
WHERE commonMovies >= 2
ORDER BY commonMovies DESC, scoreDiff ASC

WITH me, other, commonMovies
LIMIT 5

MATCH (other)-[r:RATED]->(rec:Movie)
WHERE NOT (me)-[:RATED]->(rec) AND r.score >= 4

RETURN
  rec.title AS movie,
  rec.year AS year,
  COUNT(DISTINCT other) AS recommendedBy,
  AVG(r.score) AS avgScore
ORDER BY recommendedBy DESC, avgScore DESC
LIMIT 10;
```

### 3.2 Content-Based Recommendations

**Concept:** "Recommend movies similar to what the user has liked"

```cypher
// Find movies with similar genres
MATCH (me:User {name: "Alice"})-[r:RATED]->(liked:Movie)-[:HAS_GENRE]->(genre:Genre)
WHERE r.score >= 4

WITH me, genre, COUNT(liked) AS genreCount
ORDER BY genreCount DESC
LIMIT 3

MATCH (genre)<-[:HAS_GENRE]-(rec:Movie)
WHERE NOT (me)-[:RATED]->(rec)

RETURN
  rec.title AS movie,
  rec.year AS year,
  COLLECT(DISTINCT genre.name) AS genres,
  rec.rating AS imdbRating,
  COUNT(genre) AS genreMatches
ORDER BY genreMatches DESC, imdbRating DESC
LIMIT 10;
```

### 3.3 Actor-Based Recommendations

**Concept:** "Recommend movies with actors from movies the user liked"

```cypher
MATCH (me:User {name: "Alice"})-[r:RATED]->(liked:Movie)<-[:ACTED_IN]-(actor:Person)
WHERE r.score >= 4

WITH me, actor, COUNT(liked) AS moviesWithActor
ORDER BY moviesWithActor DESC

MATCH (actor)-[:ACTED_IN]->(rec:Movie)
WHERE NOT (me)-[:RATED]->(rec)

RETURN
  rec.title AS movie,
  rec.year AS year,
  COLLECT(DISTINCT actor.name) AS actors,
  COUNT(DISTINCT actor) AS actorMatches
ORDER BY actorMatches DESC
LIMIT 10;
```

### 3.4 Director-Based Recommendations

```cypher
MATCH (me:User {name: "Alice"})-[r:RATED]->(liked:Movie)<-[:DIRECTED]-(director:Person)
WHERE r.score >= 4

WITH me, director, COUNT(liked) AS likedByDirector
WHERE likedByDirector >= 1

MATCH (director)-[:DIRECTED]->(rec:Movie)
WHERE NOT (me)-[:RATED]->(rec)

RETURN
  rec.title AS movie,
  director.name AS director,
  rec.rating AS imdbRating
ORDER BY imdbRating DESC
LIMIT 10;
```

### 3.5 Hybrid Recommendation

**Combine multiple signals:**

```cypher
MATCH (me:User {name: "Alice"})-[r:RATED]->(liked:Movie)
WHERE r.score >= 4

// Collaborative filtering score
OPTIONAL MATCH (liked)<-[r2:RATED]-(other:User)-[r3:RATED]->(rec:Movie)
WHERE r2.score >= 4 AND r3.score >= 4 AND NOT (me)-[:RATED]->(rec)
WITH me, rec, COUNT(DISTINCT other) AS collaborativeScore

// Content-based score (genres)
OPTIONAL MATCH (me)-[r:RATED]->(liked2:Movie)-[:HAS_GENRE]->(g:Genre)<-[:HAS_GENRE]-(rec)
WHERE r.score >= 4
WITH me, rec, collaborativeScore, COUNT(DISTINCT g) AS genreScore

// Actor-based score
OPTIONAL MATCH (me)-[r:RATED]->(liked3:Movie)<-[:ACTED_IN]-(actor:Person)-[:ACTED_IN]->(rec)
WHERE r.score >= 4
WITH rec, collaborativeScore, genreScore, COUNT(DISTINCT actor) AS actorScore

// Weighted hybrid score
WITH rec,
  (collaborativeScore * 2.0) + (genreScore * 1.5) + (actorScore * 1.0) AS hybridScore

WHERE hybridScore > 0

RETURN
  rec.title AS movie,
  rec.year AS year,
  rec.rating AS imdbRating,
  hybridScore
ORDER BY hybridScore DESC, imdbRating DESC
LIMIT 10;
```

---

## 4. Gremlin Implementation

### 4.1 Collaborative Filtering (Gremlin)

```groovy
// Find recommendations for Alice
g.V().has('User', 'name', 'Alice').as('me')
  .outE('rated').has('score', gte(4)).inV().as('liked')
  .inE('rated').has('score', gte(4)).outV().as('other')
  .where('other', neq('me'))
  .select('me', 'other')
  .by('name')
  .groupCount()
  .unfold()
  .order().by(values, desc)
  .limit(5)
  .select(keys)
  .unfold()
  .out('rated')
  .where(without('liked'))
  .groupCount()
  .unfold()
  .order().by(values, desc)
  .limit(10)
```

### 4.2 Content-Based (Gremlin)

```groovy
g.V().has('User', 'name', 'Alice')
  .outE('rated').has('score', gte(4))
  .inV()
  .out('hasGenre')
  .groupCount()
  .unfold()
  .order().by(values, desc)
  .limit(3)
  .select(keys)
  .in('hasGenre')
  .dedup()
  .values('title', 'year', 'rating')
  .fold()
```

---

## 5. Performance Optimization

### 5.1 Create Indexes

```cypher
// Create indexes for faster lookups
CREATE INDEX user_name IF NOT EXISTS FOR (u:User) ON (u.name);
CREATE INDEX user_email IF NOT EXISTS FOR (u:User) ON (u.email);
CREATE INDEX movie_title IF NOT EXISTS FOR (m:Movie) ON (m.title);
CREATE INDEX movie_id IF NOT EXISTS FOR (m:Movie) ON (m.id);
CREATE INDEX person_name IF NOT EXISTS FOR (p:Person) ON (p.name);
CREATE INDEX genre_name IF NOT EXISTS FOR (g:Genre) ON (g.name);

// Create composite indexes
CREATE INDEX movie_year_rating IF NOT EXISTS FOR (m:Movie) ON (m.year, m.rating);
```

### 5.2 Query Optimization Tips

```cypher
// ❌ BAD: Scan all movies first
MATCH (m:Movie)
WHERE m.year > 2000
MATCH (u:User)-[:RATED]->(m)
RETURN m.title

// ✅ GOOD: Start with user
MATCH (u:User)-[:RATED]->(m:Movie)
WHERE m.year > 2000
RETURN m.title

// Use EXPLAIN to analyze query plans
EXPLAIN MATCH (u:User {name: "Alice"})-[:RATED]->(m:Movie)
RETURN m.title

// Use PROFILE for runtime stats
PROFILE MATCH (u:User {name: "Alice"})-[:RATED]->(m:Movie)
RETURN m.title
```

---

## 6. API Integration

### 6.1 Python Backend (FastAPI)

Save as `api/main.py`:

```python
from fastapi import FastAPI
from neo4j import GraphDatabase

app = FastAPI()

driver = GraphDatabase.driver(
    "bolt://localhost:7687",
    auth=("neo4j", "graphdb123")
)

@app.get("/recommendations/{username}")
def get_recommendations(username: str, limit: int = 10):
    with driver.session() as session:
        query = """
        MATCH (me:User {name: $username})-[r:RATED]->(liked:Movie)<-[r2:RATED]-(other:User)
        WHERE r.score >= 4 AND r2.score >= 4
        WITH me, other, COUNT(liked) AS commonMovies
        WHERE commonMovies >= 2
        ORDER BY commonMovies DESC
        LIMIT 5

        MATCH (other)-[r3:RATED]->(rec:Movie)
        WHERE NOT (me)-[:RATED]->(rec) AND r3.score >= 4

        RETURN rec.title AS movie, COUNT(other) AS score
        ORDER BY score DESC
        LIMIT $limit
        """

        result = session.run(query, username=username, limit=limit)
        return [{"movie": record["movie"], "score": record["score"]}
                for record in result]

@app.get("/movies/{title}/similar")
def similar_movies(title: str, limit: int = 5):
    with driver.session() as session:
        query = """
        MATCH (m:Movie {title: $title})-[:HAS_GENRE]->(g:Genre)<-[:HAS_GENRE]-(similar:Movie)
        WHERE m <> similar
        RETURN similar.title AS movie, COUNT(g) AS sharedGenres, similar.rating AS rating
        ORDER BY sharedGenres DESC, rating DESC
        LIMIT $limit
        """

        result = session.run(query, title=title, limit=limit)
        return [dict(record) for record in result]

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
```

### 6.2 Run the API

```bash
pip install fastapi uvicorn neo4j
python api/main.py

# Test it
curl http://localhost:8000/recommendations/Alice
curl http://localhost:8000/movies/The%20Matrix/similar
```

---

## 7. Testing Recommendations

```cypher
// Test collaborative filtering
CALL {
  MATCH (u:User)
  RETURN u.name AS userName
}
WITH userName
CALL {
  WITH userName
  MATCH (me:User {name: userName})-[r:RATED]->(m:Movie)<-[r2:RATED]-(other:User)
  WHERE r.score >= 4 AND r2.score >= 4
  WITH me, other, COUNT(m) AS common
  WHERE common >= 2
  MATCH (other)-[r3:RATED]->(rec:Movie)
  WHERE NOT (me)-[:RATED]->(rec) AND r3.score >= 4
  RETURN rec.title AS recommendation
  LIMIT 3
}
RETURN userName, COLLECT(recommendation) AS recommendations;
```

---

## 🎯 Project Challenges

1. **Add more data**: Load 1000+ movies from a CSV file
2. **Implement rating prediction**: Predict what score a user would give a movie
3. **Add temporal awareness**: Recommend recent movies higher
4. **Implement diversity**: Ensure recommendations span multiple genres
5. **Cold start problem**: Handle new users with no ratings

---

## 🔁 Practice Assignment

**Extend the recommendation system:**

1. Add a `(:User)-[:FOLLOWS]->(:User)` relationship
2. Recommend movies that friends have watched
3. Build a "trending" query (most rated in last 7 days)
4. Create a recommendation explanation ("Recommended because...")

---

## 🚀 Stretch Task

**Build a production-ready system:**

1. Deploy Neo4j on AWS/GCP
2. Build a React frontend with graph visualization
3. Implement real-time recommendation updates
4. Add A/B testing for recommendation algorithms
5. Monitor query performance with metrics

---

**Next:** [Module 6 - Performance & Indexing →](../module-06-performance/README.md)

**Previous:** [← Module 4 - Graph Modeling](../module-04-modeling/README.md)
