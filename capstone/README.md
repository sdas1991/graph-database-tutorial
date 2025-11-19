# Capstone Project — Production Graph-Backed Application

**Congratulations on reaching the final project!** 🎉

Build a production-ready application backed by a graph database, complete with backend API, data loaders, and web visualization.

---

## 📖 Project Overview

**Project:** Knowledge Graph Search & Recommendation Engine

Build a full-stack application that:
- Stores entities and relationships in Neo4j
- Provides REST/GraphQL API for queries
- Visualizes graph data in a web interface
- Implements search and recommendation features
- Includes authentication and authorization
- Is deployment-ready with Docker

---

## 🏗️ Architecture

```
┌─────────────┐
│   Frontend  │ (React + D3.js)
│   Port 3000 │
└──────┬──────┘
       │ HTTP
       ▼
┌─────────────┐
│   Backend   │ (FastAPI/Express)
│   Port 8000 │
└──────┬──────┘
       │ Bolt
       ▼
┌─────────────┐
│    Neo4j    │
│ Port 7687   │
└─────────────┘
```

---

## 1. Database Schema

### 1.1 Node Types

```cypher
(:Person {id, name, email, bio, avatar_url})
(:Organization {id, name, industry, website})
(:Technology {id, name, category, description})
(:Project {id, name, description, github_url})
(:Skill {id, name, level})
```

### 1.2 Relationships

```cypher
(Person)-[:WORKS_AT {role, since}]->(Organization)
(Person)-[:KNOWS {since, relationship_type}]->(Person)
(Person)-[:HAS_SKILL {proficiency}]->(Skill)
(Person)-[:WORKED_ON {role, duration}]->(Project)
(Project)-[:USES]->(Technology)
(Organization)-[:PARTNERS_WITH]->(Organization)
```

### 1.3 Indexes

```cypher
CREATE INDEX person_name IF NOT EXISTS FOR (p:Person) ON (p.name);
CREATE INDEX person_email IF NOT EXISTS FOR (p:Person) ON (p.email);
CREATE INDEX org_name IF NOT EXISTS FOR (o:Organization) ON (o.name);
CREATE INDEX tech_name IF NOT EXISTS FOR (t:Technology) ON (t.name);
CREATE INDEX project_name IF NOT EXISTS FOR (p:Project) ON (p.name);

CREATE FULLTEXT INDEX person_search IF NOT EXISTS
FOR (p:Person) ON EACH [p.name, p.bio];

CREATE FULLTEXT INDEX org_search IF NOT EXISTS
FOR (o:Organization) ON EACH [o.name, o.industry];
```

---

## 2. Backend (FastAPI)

### 2.1 Project Structure

```
backend/
├── app/
│   ├── __init__.py
│   ├── main.py
│   ├── database.py
│   ├── models.py
│   ├── routers/
│   │   ├── __init__.py
│   │   ├── persons.py
│   │   ├── organizations.py
│   │   ├── search.py
│   │   └── recommendations.py
│   └── utils.py
├── requirements.txt
├── Dockerfile
└── .env
```

### 2.2 Main Application (`backend/app/main.py`)

```python
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.routers import persons, organizations, search, recommendations
from app.database import driver

app = FastAPI(title="Knowledge Graph API", version="1.0.0")

# CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Include routers
app.include_router(persons.router, prefix="/api/persons", tags=["persons"])
app.include_router(organizations.router, prefix="/api/organizations", tags=["organizations"])
app.include_router(search.router, prefix="/api/search", tags=["search"])
app.include_router(recommendations.router, prefix="/api/recommendations", tags=["recommendations"])

@app.get("/")
def root():
    return {"message": "Knowledge Graph API", "version": "1.0.0"}

@app.get("/health")
def health_check():
    try:
        with driver.session() as session:
            session.run("RETURN 1")
        return {"status": "healthy", "database": "connected"}
    except Exception as e:
        return {"status": "unhealthy", "error": str(e)}

@app.on_event("shutdown")
def shutdown_event():
    driver.close()
```

### 2.3 Database Connection (`backend/app/database.py`)

```python
from neo4j import GraphDatabase
import os

NEO4J_URI = os.getenv("NEO4J_URI", "bolt://localhost:7687")
NEO4J_USER = os.getenv("NEO4J_USER", "neo4j")
NEO4J_PASSWORD = os.getenv("NEO4J_PASSWORD", "graphdb123")

driver = GraphDatabase.driver(
    NEO4J_URI,
    auth=(NEO4J_USER, NEO4J_PASSWORD),
    max_connection_pool_size=50
)

def get_db():
    return driver.session()
```

### 2.4 Persons Router (`backend/app/routers/persons.py`)

```python
from fastapi import APIRouter, HTTPException
from app.database import get_db
from pydantic import BaseModel
from typing import List, Optional

router = APIRouter()

class Person(BaseModel):
    id: Optional[str] = None
    name: str
    email: str
    bio: Optional[str] = None

class Connection(BaseModel):
    name: str
    relationship: str

@router.get("/")
def list_persons(limit: int = 10):
    """List all persons"""
    with get_db() as session:
        result = session.run("""
            MATCH (p:Person)
            RETURN p.id AS id, p.name AS name, p.email AS email, p.bio AS bio
            LIMIT $limit
        """, limit=limit)
        return [dict(record) for record in result]

@router.get("/{person_id}")
def get_person(person_id: str):
    """Get person by ID"""
    with get_db() as session:
        result = session.run("""
            MATCH (p:Person {id: $id})
            RETURN p.id AS id, p.name AS name, p.email AS email, p.bio AS bio
        """, id=person_id)
        record = result.single()
        if not record:
            raise HTTPException(status_code=404, detail="Person not found")
        return dict(record)

@router.post("/")
def create_person(person: Person):
    """Create new person"""
    with get_db() as session:
        result = session.run("""
            CREATE (p:Person {
                id: randomUUID(),
                name: $name,
                email: $email,
                bio: $bio
            })
            RETURN p.id AS id, p.name AS name, p.email AS email, p.bio AS bio
        """, name=person.name, email=person.email, bio=person.bio)
        return dict(result.single())

@router.get("/{person_id}/connections")
def get_connections(person_id: str):
    """Get person's network connections"""
    with get_db() as session:
        result = session.run("""
            MATCH (p:Person {id: $id})-[r:KNOWS]->(other:Person)
            RETURN other.name AS name, type(r) AS relationship, properties(r) AS props
        """, id=person_id)
        return [dict(record) for record in result]

@router.get("/{person_id}/skills")
def get_skills(person_id: str):
    """Get person's skills"""
    with get_db() as session:
        result = session.run("""
            MATCH (p:Person {id: $id})-[r:HAS_SKILL]->(s:Skill)
            RETURN s.name AS skill, r.proficiency AS proficiency
            ORDER BY r.proficiency DESC
        """, id=person_id)
        return [dict(record) for record in result]

@router.get("/{person_id}/graph")
def get_person_graph(person_id: str, depth: int = 2):
    """Get subgraph around person"""
    with get_db() as session:
        result = session.run("""
            MATCH path = (p:Person {id: $id})-[*1..$depth]-(connected)
            RETURN nodes(path) AS nodes, relationships(path) AS relationships
        """, id=person_id, depth=depth)

        nodes = {}
        edges = []

        for record in result:
            for node in record["nodes"]:
                node_id = node.element_id
                if node_id not in nodes:
                    nodes[node_id] = {
                        "id": node_id,
                        "label": list(node.labels)[0],
                        "properties": dict(node)
                    }

            for rel in record["relationships"]:
                edges.append({
                    "source": rel.start_node.element_id,
                    "target": rel.end_node.element_id,
                    "type": rel.type,
                    "properties": dict(rel)
                })

        return {
            "nodes": list(nodes.values()),
            "edges": edges
        }
```

### 2.5 Search Router (`backend/app/routers/search.py`)

```python
from fastapi import APIRouter
from app.database import get_db

router = APIRouter()

@router.get("/")
def search(q: str, limit: int = 10):
    """Full-text search across entities"""
    with get_db() as session:
        # Search persons
        persons = session.run("""
            CALL db.index.fulltext.queryNodes("person_search", $query)
            YIELD node, score
            RETURN node.id AS id, node.name AS name, "Person" AS type, score
            LIMIT $limit
        """, query=q, limit=limit)

        # Search organizations
        orgs = session.run("""
            CALL db.index.fulltext.queryNodes("org_search", $query)
            YIELD node, score
            RETURN node.id AS id, node.name AS name, "Organization" AS type, score
            LIMIT $limit
        """, query=q, limit=limit)

        results = []
        results.extend([dict(r) for r in persons])
        results.extend([dict(r) for r in orgs])

        # Sort by score
        results.sort(key=lambda x: x["score"], reverse=True)
        return results[:limit]
```

### 2.6 Recommendations Router (`backend/app/routers/recommendations.py`)

```python
from fastapi import APIRouter
from app.database import get_db

router = APIRouter()

@router.get("/connections/{person_id}")
def recommend_connections(person_id: str, limit: int = 5):
    """Recommend people to connect with"""
    with get_db() as session:
        result = session.run("""
            MATCH (me:Person {id: $id})-[:KNOWS]->(friend)-[:KNOWS]->(recommendation:Person)
            WHERE NOT (me)-[:KNOWS]-(recommendation) AND me <> recommendation

            WITH recommendation, count(DISTINCT friend) AS commonFriends

            OPTIONAL MATCH (me)-[:HAS_SKILL]->(skill:Skill)<-[:HAS_SKILL]-(recommendation)
            WITH recommendation, commonFriends, count(DISTINCT skill) AS commonSkills

            RETURN
                recommendation.id AS id,
                recommendation.name AS name,
                recommendation.email AS email,
                commonFriends,
                commonSkills,
                (commonFriends * 2 + commonSkills) AS score
            ORDER BY score DESC
            LIMIT $limit
        """, id=person_id, limit=limit)
        return [dict(record) for record in result]

@router.get("/projects/{person_id}")
def recommend_projects(person_id: str, limit: int = 5):
    """Recommend projects based on skills"""
    with get_db() as session:
        result = session.run("""
            MATCH (me:Person {id: $id})-[:HAS_SKILL]->(skill:Skill)

            WITH me, collect(skill) AS mySkills

            MATCH (project:Project)-[:REQUIRES]->(skill:Skill)
            WHERE skill IN mySkills
              AND NOT (me)-[:WORKED_ON]->(project)

            RETURN
                project.id AS id,
                project.name AS name,
                project.description AS description,
                count(DISTINCT skill) AS matchingSkills
            ORDER BY matchingSkills DESC
            LIMIT $limit
        """, id=person_id, limit=limit)
        return [dict(record) for record in result]
```

### 2.7 Requirements (`backend/requirements.txt`)

```
fastapi==0.109.0
uvicorn==0.27.0
neo4j==5.16.0
pydantic==2.5.3
python-dotenv==1.0.0
```

---

## 3. Data Loader (`database/load-data.cypher`)

```cypher
// Create sample knowledge graph

// Clear existing data (optional)
// MATCH (n) DETACH DELETE n;

// Create persons
CREATE (alice:Person {
  id: randomUUID(),
  name: "Alice Johnson",
  email: "alice@example.com",
  bio: "Software engineer specializing in graph databases"
})

CREATE (bob:Person {
  id: randomUUID(),
  name: "Bob Smith",
  email: "bob@example.com",
  bio: "Data scientist and machine learning expert"
})

CREATE (carol:Person {
  id: randomUUID(),
  name: "Carol Davis",
  email: "carol@example.com",
  bio: "Product manager with focus on AI products"
})

// Create organizations
CREATE (acme:Organization {
  id: randomUUID(),
  name: "Acme Corp",
  industry: "Technology",
  website: "https://acme.com"
})

CREATE (techstart:Organization {
  id: randomUUID(),
  name: "TechStart Inc",
  industry: "Startup",
  website: "https://techstart.io"
})

// Create skills
CREATE (python:Skill {id: randomUUID(), name: "Python", level: "Programming"})
CREATE (neo4j:Skill {id: randomUUID(), name: "Neo4j", level: "Database"})
CREATE (ml:Skill {id: randomUUID(), name: "Machine Learning", level: "Data Science"})
CREATE (product:Skill {id: randomUUID(), name: "Product Management", level: "Business"})

// Create projects
CREATE (graphProject:Project {
  id: randomUUID(),
  name: "Graph Database Tutorial",
  description: "Educational platform for learning graph databases",
  github_url: "https://github.com/example/graph-tutorial"
})

// Create relationships
CREATE (alice)-[:WORKS_AT {role: "Senior Engineer", since: date("2020-01-01")}]->(acme)
CREATE (bob)-[:WORKS_AT {role: "Data Scientist", since: date("2021-06-01")}]->(acme)
CREATE (carol)-[:WORKS_AT {role: "Product Manager", since: date("2019-03-01")}]->(techstart)

CREATE (alice)-[:KNOWS {since: date("2020-01-01"), relationship_type: "colleague"}]->(bob)
CREATE (bob)-[:KNOWS {since: date("2021-01-01"), relationship_type: "friend"}]->(carol)

CREATE (alice)-[:HAS_SKILL {proficiency: 9}]->(python)
CREATE (alice)-[:HAS_SKILL {proficiency: 10}]->(neo4j)
CREATE (bob)-[:HAS_SKILL {proficiency: 10}]->(python)
CREATE (bob)-[:HAS_SKILL {proficiency: 8}]->(ml)
CREATE (carol)-[:HAS_SKILL {proficiency: 7}]->(product)

CREATE (alice)-[:WORKED_ON {role: "Lead Developer", duration: "6 months"}]->(graphProject)
CREATE (bob)-[:WORKED_ON {role: "Contributor", duration: "3 months"}]->(graphProject)

CREATE (graphProject)-[:USES]->(neo4j)
CREATE (graphProject)-[:USES]->(python);
```

---

## 4. Docker Setup

### 4.1 Docker Compose (`docker-compose.yml`)

```yaml
version: '3.8'

services:
  neo4j:
    image: neo4j:5.15.0
    container_name: capstone-neo4j
    ports:
      - "7474:7474"
      - "7687:7687"
    environment:
      - NEO4J_AUTH=neo4j/graphdb123
      - NEO4J_dbms_memory_heap_max__size=2G
      - NEO4JLABS_PLUGINS=["apoc"]
    volumes:
      - ./data:/data
      - ./database:/var/lib/neo4j/import
    networks:
      - capstone-network

  backend:
    build: ./backend
    container_name: capstone-backend
    ports:
      - "8000:8000"
    environment:
      - NEO4J_URI=bolt://neo4j:7687
      - NEO4J_USER=neo4j
      - NEO4J_PASSWORD=graphdb123
    depends_on:
      - neo4j
    networks:
      - capstone-network

  frontend:
    build: ./frontend
    container_name: capstone-frontend
    ports:
      - "3000:3000"
    depends_on:
      - backend
    networks:
      - capstone-network

networks:
  capstone-network:
    driver: bridge
```

---

## 5. Running the Project

```bash
# Start all services
docker-compose up -d

# Load data
cat database/load-data.cypher | docker exec -i capstone-neo4j cypher-shell -u neo4j -p graphdb123

# View logs
docker-compose logs -f

# Stop services
docker-compose down
```

---

## 🎯 Features to Implement

### Phase 1: Core Features
- [ ] User authentication (JWT)
- [ ] CRUD operations for all entities
- [ ] Full-text search
- [ ] Basic graph visualization

### Phase 2: Advanced Features
- [ ] Connection recommendations
- [ ] Skill-based project matching
- [ ] Graph analytics (centrality, community detection)
- [ ] Export graph data (JSON, CSV)

### Phase 3: Production Features
- [ ] Rate limiting
- [ ] Caching (Redis)
- [ ] Monitoring (Prometheus)
- [ ] Logging (ELK stack)
- [ ] CI/CD pipeline

---

## 🚀 Deployment

```bash
# Build for production
docker-compose -f docker-compose.prod.yml build

# Deploy to cloud
# AWS ECS, Google Cloud Run, or Azure Container Instances
```

---

**Congratulations!** You've completed the Graph Database Mastery Program. You now have production-ready skills in graph databases! 🎓
