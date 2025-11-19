# Docker Setup for Neo4j

This directory contains Docker configuration for running Neo4j locally for the graph database tutorial.

---

## 🚀 Quick Start

### Start Neo4j

```bash
cd docker
docker-compose up -d
```

### Access Neo4j Browser

Open your browser and go to:
- **URL:** http://localhost:7474
- **Username:** neo4j
- **Password:** graphdb123

### Stop Neo4j

```bash
docker-compose down
```

### View Logs

```bash
docker-compose logs -f neo4j
```

---

## 📁 Directory Structure

```
docker/
├── docker-compose.yml    # Docker Compose configuration
├── README.md            # This file
├── data/                # Neo4j data (persisted)
├── logs/                # Neo4j logs
├── import/              # CSV files for import
└── plugins/             # Custom plugins (optional)
```

---

## ⚙️ Configuration

### Memory Settings

Current configuration:
- **Heap Size:** 2 GB
- **Page Cache:** 2 GB

For larger datasets, edit `docker-compose.yml`:

```yaml
environment:
  - NEO4J_dbms_memory_heap_max__size=4G
  - NEO4J_dbms_memory_pagecache_size=8G
```

### Plugins

Included plugins:
- **APOC** - Utility procedures and functions
- **Graph Data Science (GDS)** - Graph algorithms

---

## 🔒 Security

### Change Default Password

1. **Via Neo4j Browser:**
   - Login with default credentials
   - Run: `:server change-password`

2. **Via cypher-shell:**
   ```bash
   docker exec -it graph-tutorial-neo4j cypher-shell -u neo4j -p graphdb123
   ALTER CURRENT USER SET PASSWORD FROM 'graphdb123' TO 'newpassword';
   ```

3. **Update docker-compose.yml:**
   ```yaml
   - NEO4J_AUTH=neo4j/newpassword
   ```

---

## 📊 Loading Data

### Load Cypher Script

```bash
# Load from file
cat ../modules/module-02-cypher/examples/01-basic-create.cypher | \
  docker exec -i graph-tutorial-neo4j cypher-shell -u neo4j -p graphdb123

# Or copy file to container and execute
docker cp data.cypher graph-tutorial-neo4j:/var/lib/neo4j/import/
docker exec -it graph-tutorial-neo4j cypher-shell -u neo4j -p graphdb123 \
  -f /var/lib/neo4j/import/data.cypher
```

### Load CSV Files

Place CSV files in `./import/` directory and use `LOAD CSV`:

```cypher
LOAD CSV WITH HEADERS FROM 'file:///people.csv' AS row
CREATE (p:Person {name: row.name, age: toInteger(row.age)})
```

---

## 🔧 Troubleshooting

### Container Won't Start

**Check logs:**
```bash
docker-compose logs neo4j
```

**Common issues:**
1. Port already in use: Change ports in docker-compose.yml
2. Insufficient memory: Reduce heap/page cache settings
3. Permission issues: Check volume mount permissions

### Reset Database

**⚠️ WARNING: This deletes all data**

```bash
docker-compose down -v
rm -rf data/ logs/
docker-compose up -d
```

### Access Cypher Shell

```bash
docker exec -it graph-tutorial-neo4j cypher-shell -u neo4j -p graphdb123
```

---

## 📚 Useful Commands

```bash
# View running containers
docker ps

# View Neo4j version
docker exec graph-tutorial-neo4j neo4j version

# Check database status
docker exec graph-tutorial-neo4j neo4j status

# View container resource usage
docker stats graph-tutorial-neo4j

# Backup database
docker exec graph-tutorial-neo4j neo4j-admin database dump neo4j --to=/backups/neo4j.dump

# Restore database
docker exec graph-tutorial-neo4j neo4j-admin database load neo4j --from=/backups/neo4j.dump
```

---

## 🚀 Production Deployment

For production, see [Module 8: Deployment & Integration](../modules/module-08-deployment/README.md)

Key changes needed:
- Use strong passwords
- Enable SSL/TLS
- Configure backup strategy
- Set up monitoring
- Use Neo4j Enterprise for clustering

---

## 📖 Additional Resources

- [Neo4j Docker Documentation](https://neo4j.com/docs/operations-manual/current/docker/)
- [Docker Compose Documentation](https://docs.docker.com/compose/)
- [Neo4j Configuration Reference](https://neo4j.com/docs/operations-manual/current/configuration/)

---

**Happy Learning!** 🎓
