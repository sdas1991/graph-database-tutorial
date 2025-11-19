# Module 8 — Deployment & Integration

**Welcome to Module 8!** 🚀

Learn how to deploy graph databases in production, secure them, and integrate with modern backends.

---

## 📖 Table of Contents

1. [Running Neo4j Locally](#1-running-neo4j-locally)
2. [Docker Deployment](#2-docker-deployment)
3. [AWS Neptune Setup](#3-aws-neptune-setup)
4. [Security & Authentication](#4-security--authentication)
5. [Backend Integration](#5-backend-integration)
6. [Building REST APIs](#6-building-rest-apis)
7. [Production Best Practices](#7-production-best-practices)

---

## 1. Running Neo4j Locally

### 1.1 Neo4j Desktop

**Download:** https://neo4j.com/download/

1. Install Neo4j Desktop
2. Create new project
3. Add database
4. Start database
5. Open Neo4j Browser (http://localhost:7474)

### 1.2 Neo4j Community Server

```bash
# Download
wget https://neo4j.com/artifact.php?name=neo4j-community-5.15.0-unix.tar.gz

# Extract
tar -xzf neo4j-community-5.15.0-unix.tar.gz
cd neo4j-community-5.15.0

# Start
./bin/neo4j start

# Stop
./bin/neo4j stop

# Status
./bin/neo4j status
```

---

## 2. Docker Deployment

### 2.1 Single Container

```bash
# Run Neo4j in Docker
docker run \
  --name neo4j \
  -p 7474:7474 \
  -p 7687:7687 \
  -e NEO4J_AUTH=neo4j/graphdb123 \
  -v $HOME/neo4j/data:/data \
  -v $HOME/neo4j/logs:/logs \
  neo4j:5.15.0
```

### 2.2 Docker Compose

Save as `docker/docker-compose.yml`:

```yaml
version: '3.8'

services:
  neo4j:
    image: neo4j:5.15.0
    container_name: neo4j
    ports:
      - "7474:7474"  # HTTP
      - "7687:7687"  # Bolt
    environment:
      - NEO4J_AUTH=neo4j/graphdb123
      - NEO4J_dbms_memory_heap_max__size=2G
      - NEO4J_dbms_memory_pagecache_size=2G
      - NEO4JLABS_PLUGINS=["apoc", "graph-data-science"]
      - NEO4J_apoc_export_file_enabled=true
      - NEO4J_apoc_import_file_enabled=true
    volumes:
      - ./data:/data
      - ./logs:/logs
      - ./import:/var/lib/neo4j/import
      - ./plugins:/plugins
    networks:
      - graph-network

networks:
  graph-network:
    driver: bridge
```

**Usage:**

```bash
# Start
docker-compose up -d

# Stop
docker-compose down

# View logs
docker-compose logs -f neo4j

# Restart
docker-compose restart
```

### 2.3 Production Docker Configuration

```yaml
# docker-compose.prod.yml
version: '3.8'

services:
  neo4j:
    image: neo4j:5.15.0-enterprise
    container_name: neo4j-prod
    restart: unless-stopped
    ports:
      - "7474:7474"
      - "7687:7687"
    environment:
      - NEO4J_AUTH=neo4j/${NEO4J_PASSWORD}
      - NEO4J_ACCEPT_LICENSE_AGREEMENT=yes
      - NEO4J_dbms_memory_heap_max__size=8G
      - NEO4J_dbms_memory_pagecache_size=16G
      - NEO4J_dbms_security_procedures_unrestricted=apoc.*,gds.*
      - NEO4J_dbms_logs_query_enabled=true
      - NEO4J_dbms_logs_query_threshold=1s
    volumes:
      - ./data:/data
      - ./logs:/logs
      - ./backups:/backups
    networks:
      - graph-network
    healthcheck:
      test: ["CMD-SHELL", "cypher-shell -u neo4j -p ${NEO4J_PASSWORD} 'RETURN 1'"]
      interval: 30s
      timeout: 10s
      retries: 3

networks:
  graph-network:
    driver: bridge
```

---

## 3. AWS Neptune Setup

### 3.1 Create Neptune Cluster

```bash
# Install AWS CLI
pip install awscli

# Create Neptune cluster
aws neptune create-db-cluster \
  --db-cluster-identifier my-graph-cluster \
  --engine neptune \
  --engine-version 1.3.0.0 \
  --master-username admin \
  --master-user-password YourPassword123 \
  --vpc-security-group-ids sg-12345678 \
  --db-subnet-group-name my-subnet-group

# Create Neptune instance
aws neptune create-db-instance \
  --db-instance-identifier my-graph-instance \
  --db-instance-class db.r5.large \
  --engine neptune \
  --db-cluster-identifier my-graph-cluster
```

### 3.2 Neptune Configuration

```python
# Python Neptune connection
from gremlin_python.driver import client, serializer

neptune_endpoint = "my-graph-cluster.cluster-xyz.us-east-1.neptune.amazonaws.com"
neptune_port = 8182

gremlin_client = client.Client(
    f'wss://{neptune_endpoint}:{neptune_port}/gremlin',
    'g',
    message_serializer=serializer.GraphSONSerializersV2d0()
)

# Query
result = gremlin_client.submit("g.V().count()").all().result()
print(f"Vertex count: {result[0]}")
```

### 3.3 Neptune with Terraform

```hcl
# main.tf
resource "aws_neptune_cluster" "graph" {
  cluster_identifier              = "my-graph-cluster"
  engine                          = "neptune"
  backup_retention_period         = 7
  preferred_backup_window         = "03:00-04:00"
  preferred_maintenance_window    = "mon:04:00-mon:05:00"
  skip_final_snapshot            = true
  vpc_security_group_ids         = [aws_security_group.neptune.id]
  neptune_subnet_group_name      = aws_neptune_subnet_group.graph.name
}

resource "aws_neptune_cluster_instance" "graph" {
  count              = 2
  identifier         = "my-graph-instance-${count.index}"
  cluster_identifier = aws_neptune_cluster.graph.id
  engine             = "neptune"
  instance_class     = "db.r5.large"
}
```

---

## 4. Security & Authentication

### 4.1 Neo4j Authentication

```cypher
// Create user
CREATE USER alice SET PASSWORD 'password123';

// Grant roles
GRANT ROLE reader TO alice;
GRANT ROLE editor TO alice;
GRANT ROLE admin TO alice;

// List users
SHOW USERS;

// Change password
ALTER USER alice SET PASSWORD 'newpassword456';

// Drop user
DROP USER alice;
```

### 4.2 Role-Based Access Control

```cypher
// Create custom role
CREATE ROLE data_analyst;

// Grant read access
GRANT MATCH {*} ON GRAPH * NODES * TO data_analyst;
GRANT MATCH {*} ON GRAPH * RELATIONSHIPS * TO data_analyst;

// Deny write access
DENY CREATE ON GRAPH * TO data_analyst;
DENY DELETE ON GRAPH * TO data_analyst;

// Assign role
GRANT ROLE data_analyst TO alice;
```

### 4.3 SSL/TLS Configuration

```conf
# neo4j.conf

# Enable SSL
dbms.connector.bolt.tls_level=REQUIRED
dbms.ssl.policy.bolt.enabled=true

# Certificate paths
dbms.ssl.policy.bolt.base_directory=certificates/bolt
dbms.ssl.policy.bolt.private_key=private.key
dbms.ssl.policy.bolt.public_certificate=public.crt
```

### 4.4 Network Security

```bash
# Firewall rules (iptables)
# Allow only specific IPs
iptables -A INPUT -p tcp --dport 7687 -s 192.168.1.0/24 -j ACCEPT
iptables -A INPUT -p tcp --dport 7687 -j DROP

# AWS Security Group
aws ec2 authorize-security-group-ingress \
  --group-id sg-12345678 \
  --protocol tcp \
  --port 7687 \
  --cidr 10.0.0.0/16
```

---

## 5. Backend Integration

### 5.1 Python Driver

```python
# Install: pip install neo4j

from neo4j import GraphDatabase

class Neo4jConnection:
    def __init__(self, uri, user, password):
        self.driver = GraphDatabase.driver(uri, auth=(user, password))

    def close(self):
        self.driver.close()

    def query(self, query, params=None):
        with self.driver.session() as session:
            result = session.run(query, params or {})
            return [record.data() for record in result]

# Usage
conn = Neo4jConnection("bolt://localhost:7687", "neo4j", "graphdb123")

# Query
users = conn.query("""
    MATCH (u:User)
    RETURN u.name AS name, u.email AS email
    LIMIT 10
""")

print(users)
conn.close()
```

### 5.2 Node.js Driver

```javascript
// Install: npm install neo4j-driver

const neo4j = require('neo4j-driver');

const driver = neo4j.driver(
  'bolt://localhost:7687',
  neo4j.auth.basic('neo4j', 'graphdb123')
);

async function getUsers() {
  const session = driver.session();
  try {
    const result = await session.run(`
      MATCH (u:User)
      RETURN u.name AS name, u.email AS email
      LIMIT 10
    `);

    return result.records.map(record => ({
      name: record.get('name'),
      email: record.get('email')
    }));
  } finally {
    await session.close();
  }
}

// Usage
getUsers().then(users => {
  console.log(users);
  driver.close();
});
```

### 5.3 Java Driver

```java
// Maven dependency
// <dependency>
//   <groupId>org.neo4j.driver</groupId>
//   <artifactId>neo4j-java-driver</artifactId>
//   <version>5.15.0</version>
// </dependency>

import org.neo4j.driver.*;

public class Neo4jConnection {
    private final Driver driver;

    public Neo4jConnection(String uri, String user, String password) {
        driver = GraphDatabase.driver(uri, AuthTokens.basic(user, password));
    }

    public void close() {
        driver.close();
    }

    public List<Map<String, Object>> query(String query) {
        try (Session session = driver.session()) {
            return session.readTransaction(tx -> {
                Result result = tx.run(query);
                return result.list(record -> record.asMap());
            });
        }
    }

    public static void main(String[] args) {
        Neo4jConnection conn = new Neo4jConnection(
            "bolt://localhost:7687",
            "neo4j",
            "graphdb123"
        );

        List<Map<String, Object>> users = conn.query(
            "MATCH (u:User) RETURN u.name AS name LIMIT 10"
        );

        users.forEach(System.out::println);
        conn.close();
    }
}
```

---

## 6. Building REST APIs

### 6.1 FastAPI (Python)

```python
from fastapi import FastAPI, HTTPException
from neo4j import GraphDatabase
from pydantic import BaseModel

app = FastAPI()

driver = GraphDatabase.driver(
    "bolt://localhost:7687",
    auth=("neo4j", "graphdb123")
)

class User(BaseModel):
    name: str
    email: str

@app.get("/users")
def get_users(limit: int = 10):
    with driver.session() as session:
        result = session.run("""
            MATCH (u:User)
            RETURN u.name AS name, u.email AS email
            LIMIT $limit
        """, limit=limit)
        return [dict(record) for record in result]

@app.get("/users/{name}")
def get_user(name: str):
    with driver.session() as session:
        result = session.run("""
            MATCH (u:User {name: $name})
            RETURN u.name AS name, u.email AS email
        """, name=name)
        record = result.single()
        if not record:
            raise HTTPException(status_code=404, detail="User not found")
        return dict(record)

@app.post("/users")
def create_user(user: User):
    with driver.session() as session:
        result = session.run("""
            CREATE (u:User {name: $name, email: $email})
            RETURN u.name AS name, u.email AS email
        """, name=user.name, email=user.email)
        return dict(result.single())

@app.get("/users/{name}/friends")
def get_friends(name: str):
    with driver.session() as session:
        result = session.run("""
            MATCH (u:User {name: $name})-[:KNOWS]->(friend:User)
            RETURN friend.name AS name
        """, name=name)
        return [dict(record) for record in result]

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
```

### 6.2 Express (Node.js)

```javascript
const express = require('express');
const neo4j = require('neo4j-driver');

const app = express();
app.use(express.json());

const driver = neo4j.driver(
  'bolt://localhost:7687',
  neo4j.auth.basic('neo4j', 'graphdb123')
);

app.get('/users', async (req, res) => {
  const session = driver.session();
  try {
    const result = await session.run(`
      MATCH (u:User)
      RETURN u.name AS name, u.email AS email
      LIMIT 10
    `);
    res.json(result.records.map(r => r.toObject()));
  } finally {
    await session.close();
  }
});

app.post('/users', async (req, res) => {
  const session = driver.session();
  try {
    const { name, email } = req.body;
    const result = await session.run(`
      CREATE (u:User {name: $name, email: $email})
      RETURN u.name AS name, u.email AS email
    `, { name, email });
    res.json(result.records[0].toObject());
  } finally {
    await session.close();
  }
});

app.listen(3000, () => {
  console.log('API running on port 3000');
});
```

---

## 7. Production Best Practices

### 7.1 Monitoring

```python
# Healthcheck endpoint
@app.get("/health")
def health_check():
    try:
        with driver.session() as session:
            session.run("RETURN 1")
        return {"status": "healthy"}
    except Exception as e:
        return {"status": "unhealthy", "error": str(e)}
```

### 7.2 Connection Pooling

```python
# Configure driver with connection pool
driver = GraphDatabase.driver(
    "bolt://localhost:7687",
    auth=("neo4j", "graphdb123"),
    max_connection_lifetime=3600,
    max_connection_pool_size=50,
    connection_acquisition_timeout=60
)
```

### 7.3 Backup Strategy

```bash
# Neo4j backup
neo4j-admin backup \
  --backup-dir=/backups \
  --database=neo4j \
  --verbose

# Automated backup script
#!/bin/bash
DATE=$(date +%Y%m%d_%H%M%S)
neo4j-admin backup --backup-dir=/backups/backup_$DATE --database=neo4j
find /backups -type d -mtime +7 -exec rm -rf {} \;
```

### 7.4 High Availability Setup

```yaml
# Neo4j Causal Cluster (3 nodes)
version: '3.8'
services:
  neo4j-core-1:
    image: neo4j:5.15.0-enterprise
    environment:
      - NEO4J_ACCEPT_LICENSE_AGREEMENT=yes
      - NEO4J_dbms_mode=CORE
      - NEO4J_causal__clustering_initial__discovery__members=neo4j-core-1:5000,neo4j-core-2:5000,neo4j-core-3:5000

  neo4j-core-2:
    image: neo4j:5.15.0-enterprise
    environment:
      - NEO4J_ACCEPT_LICENSE_AGREEMENT=yes
      - NEO4J_dbms_mode=CORE
      - NEO4J_causal__clustering_initial__discovery__members=neo4j-core-1:5000,neo4j-core-2:5000,neo4j-core-3:5000

  neo4j-core-3:
    image: neo4j:5.15.0-enterprise
    environment:
      - NEO4J_ACCEPT_LICENSE_AGREEMENT=yes
      - NEO4J_dbms_mode=CORE
      - NEO4J_causal__clustering_initial__discovery__members=neo4j-core-1:5000,neo4j-core-2:5000,neo4j-core-3:5000
```

---

## 🎯 Deployment Checklist

- [ ] Configure appropriate memory (heap + page cache)
- [ ] Enable SSL/TLS
- [ ] Set up authentication and RBAC
- [ ] Configure backups (automated, tested)
- [ ] Set up monitoring and alerts
- [ ] Enable query logging
- [ ] Configure firewall rules
- [ ] Test disaster recovery
- [ ] Document connection strings
- [ ] Load test with production-scale data

---

## 🔁 Practice Assignment

**Deploy a production-ready Neo4j instance:**

1. Set up Neo4j with Docker Compose
2. Enable SSL/TLS
3. Create users with different roles
4. Build a REST API with authentication
5. Set up automated backups
6. Monitor with Prometheus/Grafana

---

## 🚀 Stretch Task

**Multi-region deployment:**

1. Deploy Neo4j cluster across multiple AWS regions
2. Set up read replicas
3. Implement geo-routing
4. Test failover scenarios

---

**Next:** [Capstone Project →](../../capstone/README.md)

**Previous:** [← Module 7 - Advanced Concepts](../module-07-advanced/README.md)
