# Database Course Setup Guide

## Prerequisites
- **Operating System**: Windows 10+, macOS 10.14+, or Linux (Ubuntu 18.04+)
- **RAM**: Minimum 8GB, recommended 16GB+
- **Storage**: 10GB free space for databases and tools
- **Internet Connection**: Required for downloading software and accessing online resources

## Required Software

### 1. Docker & Docker Compose
Docker provides containerized database environments for consistent setup across different systems.

#### Installation
- **Windows/Mac**: Download Docker Desktop from [docker.com](https://www.docker.com/products/docker-desktop)
- **Linux**: Follow the official Docker installation guide for your distribution

#### Verification
```bash
docker --version
docker-compose --version
```

### 2. Database Client Tools

#### DBeaver (Recommended)
Universal database client supporting multiple database types.
- Download from [dbeaver.io](https://dbeaver.io/download/)
- Free Community Edition includes all features needed for this course

#### Alternative Clients
- **pgAdmin**: PostgreSQL-specific admin tool
- **TablePlus**: Premium multi-database client (macOS/Windows)
- **DataGrip**: JetBrains IDE for databases (paid)

### 3. Code Editor
Choose one of these editors for SQL and configuration files:
- **VS Code** (recommended): Free, with excellent database extensions
- **Sublime Text**: Lightweight editor with SQL syntax highlighting
- **Atom**: GitHub's editor with database packages

#### VS Code Extensions
Install these extensions for better database development:
- **PostgreSQL** by Chris Kolkman
- **SQLTools** by Matheus Teixeira
- **Docker** by Microsoft
- **GitLens** by GitKraken

### 4. Git Version Control
Required for tracking your progress and submitting assignments.
- Download from [git-scm.com](https://git-scm.com/)
- Configure with your name and email:
```bash
git config --global user.name "Your Name"
git config --global user.email "your.email@example.com"
```

## Database Setup

### 1. PostgreSQL
PostgreSQL is our primary database for the course.

#### Using Docker (Recommended)
```bash
# Create a docker-compose.yml file
cat > docker-compose.yml << EOF
version: '3.8'
services:
  postgres:
    image: postgres:15
    container_name: course-postgres
    environment:
      POSTGRES_DB: course_db
      POSTGRES_USER: course_user
      POSTGRES_PASSWORD: course_password
    ports:
      - "5432:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data
      - ./init-scripts:/docker-entrypoint-initdb.d
    restart: unless-stopped

  pgadmin:
    image: dpage/pgadmin4:latest
    container_name: course-pgadmin
    environment:
      PGADMIN_DEFAULT_EMAIL: admin@course.com
      PGADMIN_DEFAULT_PASSWORD: admin
    ports:
      - "8080:80"
    depends_on:
      - postgres
    restart: unless-stopped

volumes:
  postgres_data:
EOF

# Start the services
docker-compose up -d
```

#### Connection Details
- **Host**: localhost
- **Port**: 5432
- **Database**: course_db
- **Username**: course_user
- **Password**: course_password

### 2. MongoDB (for NoSQL sections)
```bash
# Add MongoDB to docker-compose.yml
cat >> docker-compose.yml << EOF
  mongodb:
    image: mongo:6.0
    container_name: course-mongodb
    environment:
      MONGO_INITDB_ROOT_USERNAME: admin
      MONGO_INITDB_ROOT_PASSWORD: admin
    ports:
      - "27017:27017"
    volumes:
      - mongodb_data:/data/db
    restart: unless-stopped

volumes:
  postgres_data:
  mongodb_data:
EOF
```

### 3. Redis (for caching examples)
```bash
# Add Redis to docker-compose.yml
cat >> docker-compose.yml << EOF
  redis:
    image: redis:7-alpine
    container_name: course-redis
    ports:
      - "6379:6379"
    volumes:
      - redis_data:/data
    restart: unless-stopped

volumes:
  postgres_data:
  mongodb_data:
  redis_data:
EOF
```

### 4. InfluxDB (for time-series data)
```bash
# Add InfluxDB to docker-compose.yml
cat >> docker-compose.yml << EOF
  influxdb:
    image: influxdb:2.6
    container_name: course-influxdb
    ports:
      - "8086:8086"
    environment:
      DOCKER_INFLUXDB_INIT_MODE: setup
      DOCKER_INFLUXDB_INIT_USERNAME: admin
      DOCKER_INFLUXDB_INIT_PASSWORD: adminpassword
      DOCKER_INFLUXDB_INIT_ORG: course
      DOCKER_INFLUXDB_INIT_BUCKET: course_metrics
    volumes:
      - influxdb_data:/var/lib/influxdb2
    restart: unless-stopped

volumes:
  postgres_data:
  mongodb_data:
  redis_data:
  influxdb_data:
EOF
```

## Complete Docker Setup

### Final docker-compose.yml
```yaml
version: '3.8'
services:
  postgres:
    image: postgres:15
    container_name: course-postgres
    environment:
      POSTGRES_DB: course_db
      POSTGRES_USER: course_user
      POSTGRES_PASSWORD: course_password
    ports:
      - "5432:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data
      - ./init-scripts:/docker-entrypoint-initdb.d
    restart: unless-stopped

  pgadmin:
    image: dpage/pgadmin4:latest
    container_name: course-pgadmin
    environment:
      PGADMIN_DEFAULT_EMAIL: admin@course.com
      PGADMIN_DEFAULT_PASSWORD: admin
    ports:
      - "8080:80"
    depends_on:
      - postgres
    restart: unless-stopped

  mongodb:
    image: mongo:6.0
    container_name: course-mongodb
    environment:
      MONGO_INITDB_ROOT_USERNAME: admin
      MONGO_INITDB_ROOT_PASSWORD: admin
    ports:
      - "27017:27017"
    volumes:
      - mongodb_data:/data/db
    restart: unless-stopped

  redis:
    image: redis:7-alpine
    container_name: course-redis
    ports:
      - "6379:6379"
    volumes:
      - redis_data:/data
    restart: unless-stopped

  influxdb:
    image: influxdb:2.6
    container_name: course-influxdb
    ports:
      - "8086:8086"
    environment:
      DOCKER_INFLUXDB_INIT_MODE: setup
      DOCKER_INFLUXDB_INIT_USERNAME: admin
      DOCKER_INFLUXDB_INIT_PASSWORD: adminpassword
      DOCKER_INFLUXDB_INIT_ORG: course
      DOCKER_INFLUXDB_INIT_BUCKET: course_metrics
    volumes:
      - influxdb_data:/var/lib/influxdb2
    restart: unless-stopped

volumes:
  postgres_data:
  mongodb_data:
  redis_data:
  influxdb_data:
```

### Start All Services
```bash
docker-compose up -d
```

### Verify Services
```bash
docker-compose ps
```

## Client Configuration

### DBeaver Setup
1. Open DBeaver
2. Click "New Database Connection"
3. Select PostgreSQL
4. Enter connection details:
   - Host: localhost
   - Port: 5432
   - Database: course_db
   - Username: course_user
   - Password: course_password
5. Test connection and save

### MongoDB Connection
1. Install MongoDB Compass (optional GUI)
2. Connect to: mongodb://admin:admin@localhost:27017

### Redis Connection
1. Install Redis Desktop Manager (optional)
2. Connect to: localhost:6379

## Directory Structure

Create this folder structure for your course work:
```
database-course/
├── docker-compose.yml
├── init-scripts/
│   └── 01-initial-setup.sql
├── week-01/
├── week-02/
├── ...
├── datasets/
├── progress/
└── final-project/
```

## Initial Database Setup

Create an initialization script:
```sql
-- init-scripts/01-initial-setup.sql
-- Create additional databases for course modules
CREATE DATABASE week01_library;
CREATE DATABASE week02_ecommerce;
CREATE DATABASE week03_analytics;
CREATE DATABASE week04_university;

-- Create a user for each database
CREATE USER week01_user WITH PASSWORD 'week01_pass';
CREATE USER week02_user WITH PASSWORD 'week02_pass';
CREATE USER week03_user WITH PASSWORD 'week03_pass';
CREATE USER week04_user WITH PASSWORD 'week04_pass';

-- Grant permissions
GRANT ALL PRIVILEGES ON DATABASE week01_library TO week01_user;
GRANT ALL PRIVILEGES ON DATABASE week02_ecommerce TO week02_user;
GRANT ALL PRIVILEGES ON DATABASE week03_analytics TO week03_user;
GRANT ALL PRIVILEGES ON DATABASE week04_university TO week04_user;

-- Install useful extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "pg_stat_statements";
```

## Testing Your Setup

### 1. PostgreSQL Test
```sql
-- Connect to PostgreSQL and run:
SELECT version();
SELECT current_database();
SELECT current_user;
```

### 2. MongoDB Test
```javascript
// Connect to MongoDB and run:
use course_db
db.test.insertOne({name: "test", created: new Date()})
db.test.find()
```

### 3. Redis Test
```bash
# Connect to Redis and run:
redis-cli ping
# Should return "PONG"
```

## Troubleshooting

### Common Issues

#### Docker Issues
- **Port conflicts**: Change ports in docker-compose.yml if needed
- **Permission errors**: Ensure Docker has proper permissions
- **Container startup failures**: Check logs with `docker-compose logs servicename`

#### Connection Issues
- **Database not accepting connections**: Wait for containers to fully start
- **Authentication failures**: Double-check passwords and usernames
- **Network issues**: Ensure Docker networks are properly configured

#### Performance Issues
- **Slow queries**: Increase Docker memory allocation
- **High CPU usage**: Monitor resource usage with `docker stats`

### Getting Help
- Check Docker logs: `docker-compose logs`
- Restart services: `docker-compose restart`
- Reset everything: `docker-compose down -v && docker-compose up -d`

## Course Data

### Sample Datasets
The course includes several sample datasets:
- **Northwind**: Classic database for learning SQL
- **Sakila**: DVD rental database
- **Employees**: Large dataset for performance testing
- **E-commerce**: Modern e-commerce platform data

### Loading Sample Data
```bash
# Download sample datasets
curl -o datasets/northwind.sql https://example.com/northwind.sql
curl -o datasets/sakila.sql https://example.com/sakila.sql

# Load into PostgreSQL
docker exec -i course-postgres psql -U course_user -d course_db < datasets/northwind.sql
```

## Next Steps

1. ✅ Complete this setup guide
2. ✅ Verify all connections work
3. ✅ Start with Week 1 materials
4. 📝 Track your progress in the progress/ folder
5. 🎯 Join the course community for support

## Resources

### Documentation
- [PostgreSQL Documentation](https://www.postgresql.org/docs/)
- [MongoDB Documentation](https://docs.mongodb.com/)
- [Redis Documentation](https://redis.io/documentation)
- [Docker Documentation](https://docs.docker.com/)

### Tools
- [DBeaver Documentation](https://dbeaver.io/docs/)
- [VS Code Database Extensions](https://marketplace.visualstudio.com/search?term=database&target=VSCode)

### Community
- [Course Discussion Forum](https://github.com/your-repo/discussions)
- [Stack Overflow](https://stackoverflow.com/questions/tagged/postgresql)
- [Reddit r/PostgreSQL](https://www.reddit.com/r/PostgreSQL/)

---

**Setup complete! You're ready to begin your database journey.** 🚀