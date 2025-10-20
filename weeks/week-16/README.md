# Week 16: Graph Databases and Neo4j

## Learning Objectives
By the end of this week, you will:
- Understand graph database concepts (nodes, edges, properties)
- Master Cypher query language for graph traversal
- Learn graph data modeling patterns
- Implement relationship-based queries efficiently
- Understand graph algorithms (shortest path, PageRank, community detection)
- Model complex relationships that are difficult in relational databases
- Optimize graph queries and indexing strategies

## Learning Materials

### 📖 Reading Materials
1. **Graph Database Fundamentals**
   - [Graph Database Concepts](https://neo4j.com/developer/graph-database/)
   - [Property Graph Model](https://neo4j.com/docs/getting-started/current/graphdb-concepts/)

2. **Cypher Query Language**
   - [Cypher Fundamentals](https://neo4j.com/developer/cypher/)
   - [Cypher Query Patterns](https://neo4j.com/docs/cypher-manual/current/)

3. **Graph Algorithms**
   - [Graph Data Science Library](https://neo4j.com/docs/graph-data-science/current/)
   - [Graph Algorithm Patterns](https://neo4j.com/graph-algorithms-book/)

### 🎥 Video Resources
- [Introduction to Graph Databases](https://www.youtube.com/watch?v=5Tl8WcaqZoc)
- [Cypher Query Language Tutorial](https://www.youtube.com/watch?v=l76udM3wB4U)

## Core Concepts

### Graph Database Model

#### Property Graph Components
- **Nodes**: Entities with labels and properties
- **Relationships**: Directed connections between nodes
- **Properties**: Key-value pairs on nodes and relationships
- **Labels**: Categories for nodes

#### Advantages Over Relational
- **Natural Relationships**: Direct relationship representation
- **Performance**: O(1) relationship traversal vs O(n) joins
- **Flexibility**: Easy schema evolution
- **Intuitive**: Models match real-world connections

### Graph Patterns

#### Common Patterns
- **Friend of Friend**: Social network connections
- **Recommendation**: "People who bought X also bought Y"
- **Path Finding**: Shortest route between entities
- **Hierarchies**: Organization structures, taxonomies
- **Networks**: Dependencies, workflows, lineage

### Cypher Query Language

#### Basic Syntax
```cypher
// Pattern matching
(node:Label {property: value})
-[relationship:TYPE {property: value}]->
(otherNode:Label)

// MATCH: Find patterns
// CREATE: Create nodes and relationships
// MERGE: Create if not exists
// WHERE: Filter results
// RETURN: Specify output
```

## Hands-on Exercises

### Exercise 1: Graph Database with PostgreSQL (Apache AGE)
```sql
-- Install Apache AGE extension for graph capabilities in PostgreSQL
CREATE EXTENSION IF NOT EXISTS age;

-- Load AGE extension
LOAD 'age';
SET search_path = ag_catalog, "$user", public;

-- Create a graph
SELECT create_graph('social_network');

-- Create nodes (vertices)
SELECT * FROM cypher('social_network', $$
    CREATE (alice:Person {name: 'Alice', age: 30, city: 'New York'})
    RETURN alice
$$) AS (alice agtype);

SELECT * FROM cypher('social_network', $$
    CREATE (bob:Person {name: 'Bob', age: 28, city: 'San Francisco'})
    RETURN bob
$$) AS (bob agtype);

SELECT * FROM cypher('social_network', $$
    CREATE (carol:Person {name: 'Carol', age: 32, city: 'New York'})
    RETURN carol
$$) AS (carol agtype);

SELECT * FROM cypher('social_network', $$
    CREATE (david:Person {name: 'David', age: 35, city: 'Boston'})
    RETURN david
$$) AS (david agtype);

-- Create relationships (edges)
SELECT * FROM cypher('social_network', $$
    MATCH (alice:Person {name: 'Alice'}), (bob:Person {name: 'Bob'})
    CREATE (alice)-[f:FRIENDS_WITH {since: 2020}]->(bob)
    RETURN f
$$) AS (friendship agtype);

SELECT * FROM cypher('social_network', $$
    MATCH (alice:Person {name: 'Alice'}), (carol:Person {name: 'Carol'})
    CREATE (alice)-[f:FRIENDS_WITH {since: 2019}]->(carol)
    RETURN f
$$) AS (friendship agtype);

SELECT * FROM cypher('social_network', $$
    MATCH (bob:Person {name: 'Bob'}), (david:Person {name: 'David'})
    CREATE (bob)-[f:FRIENDS_WITH {since: 2021}]->(david)
    RETURN f
$$) AS (friendship agtype);

SELECT * FROM cypher('social_network', $$
    MATCH (carol:Person {name: 'Carol'}), (david:Person {name: 'David'})
    CREATE (carol)-[f:FRIENDS_WITH {since: 2022}]->(david)
    RETURN f
$$) AS (friendship agtype);

-- Query: Find all friends
SELECT * FROM cypher('social_network', $$
    MATCH (p:Person)-[f:FRIENDS_WITH]->(friend:Person)
    RETURN p.name AS person, friend.name AS friend, f.since AS friends_since
    ORDER BY friends_since
$$) AS (person agtype, friend agtype, friends_since agtype);

-- Query: Friends of friends
SELECT * FROM cypher('social_network', $$
    MATCH (p:Person {name: 'Alice'})-[:FRIENDS_WITH*2]->(fof:Person)
    RETURN DISTINCT fof.name AS friend_of_friend
$$) AS (friend_of_friend agtype);

-- Query: People in the same city
SELECT * FROM cypher('social_network', $$
    MATCH (p1:Person)-[:FRIENDS_WITH]-(p2:Person)
    WHERE p1.city = p2.city
    RETURN p1.name AS person1, p2.name AS person2, p1.city AS city
$$) AS (person1 agtype, person2 agtype, city agtype);
```

### Exercise 2: Advanced Graph Patterns
```sql
-- Create more complex graph structure
SELECT * FROM cypher('social_network', $$
    CREATE (tech:Company {name: 'TechCorp', industry: 'Technology'}),
           (finance:Company {name: 'FinanceInc', industry: 'Finance'}),
           (startup:Company {name: 'StartupXYZ', industry: 'Technology'})
$$) AS (result agtype);

-- Add work relationships
SELECT * FROM cypher('social_network', $$
    MATCH (alice:Person {name: 'Alice'}), (tech:Company {name: 'TechCorp'})
    CREATE (alice)-[:WORKS_AT {role: 'Engineer', since: 2019}]->(tech)
$$) AS (result agtype);

SELECT * FROM cypher('social_network', $$
    MATCH (bob:Person {name: 'Bob'}), (tech:Company {name: 'TechCorp'})
    CREATE (bob)-[:WORKS_AT {role: 'Designer', since: 2020}]->(tech)
$$) AS (result agtype);

SELECT * FROM cypher('social_network', $$
    MATCH (carol:Person {name: 'Carol'}), (finance:Company {name: 'FinanceInc'})
    CREATE (carol)-[:WORKS_AT {role: 'Analyst', since: 2018}]->(finance)
$$) AS (result agtype);

SELECT * FROM cypher('social_network', $$
    MATCH (david:Person {name: 'David'}), (startup:Company {name: 'StartupXYZ'})
    CREATE (david)-[:WORKS_AT {role: 'CTO', since: 2022}]->(startup)
$$) AS (result agtype);

-- Add skills
SELECT * FROM cypher('social_network', $$
    CREATE (python:Skill {name: 'Python'}),
           (javascript:Skill {name: 'JavaScript'}),
           (sql:Skill {name: 'SQL'}),
           (design:Skill {name: 'UI/UX Design'})
$$) AS (result agtype);

SELECT * FROM cypher('social_network', $$
    MATCH (alice:Person {name: 'Alice'}), (python:Skill {name: 'Python'})
    CREATE (alice)-[:HAS_SKILL {level: 'Expert'}]->(python)
$$) AS (result agtype);

SELECT * FROM cypher('social_network', $$
    MATCH (alice:Person {name: 'Alice'}), (sql:Skill {name: 'SQL'})
    CREATE (alice)-[:HAS_SKILL {level: 'Advanced'}]->(sql)
$$) AS (result agtype);

-- Query: Find colleagues with shared skills
SELECT * FROM cypher('social_network', $$
    MATCH (p:Person)-[:WORKS_AT]->(c:Company)<-[:WORKS_AT]-(colleague:Person),
          (p)-[:HAS_SKILL]->(skill:Skill)<-[:HAS_SKILL]-(colleague)
    WHERE p.name = 'Alice' AND p <> colleague
    RETURN colleague.name AS colleague, c.name AS company,
           COLLECT(skill.name) AS shared_skills
$$) AS (colleague agtype, company agtype, shared_skills agtype);

-- Query: Recommendation engine - Friends who work at tech companies
SELECT * FROM cypher('social_network', $$
    MATCH (p:Person {name: 'Alice'})-[:FRIENDS_WITH*1..2]-(friend:Person)
          -[:WORKS_AT]->(company:Company)
    WHERE company.industry = 'Technology' AND p <> friend
    RETURN DISTINCT friend.name AS recommendation, company.name AS company,
           company.industry AS industry
$$) AS (recommendation agtype, company agtype, industry agtype);
```

### Exercise 3: Shortest Path and Path Finding
```sql
-- Create location graph
SELECT * FROM cypher('social_network', $$
    CREATE (nyc:City {name: 'New York'}),
           (boston:City {name: 'Boston'}),
           (philly:City {name: 'Philadelphia'}),
           (dc:City {name: 'Washington DC'}),
           (sf:City {name: 'San Francisco'}),
           (la:City {name: 'Los Angeles'})
$$) AS (result agtype);

-- Add routes with distances
SELECT * FROM cypher('social_network', $$
    MATCH (nyc:City {name: 'New York'}), (boston:City {name: 'Boston'})
    CREATE (nyc)-[:ROUTE {distance: 215, time: 4}]->(boston)
$$) AS (result agtype);

SELECT * FROM cypher('social_network', $$
    MATCH (nyc:City {name: 'New York'}), (philly:City {name: 'Philadelphia'})
    CREATE (nyc)-[:ROUTE {distance: 95, time: 2}]->(philly)
$$) AS (result agtype);

SELECT * FROM cypher('social_network', $$
    MATCH (philly:City {name: 'Philadelphia'}), (dc:City {name: 'Washington DC'})
    CREATE (philly)-[:ROUTE {distance: 140, time: 3}]->(dc)
$$) AS (result agtype);

SELECT * FROM cypher('social_network', $$
    MATCH (boston:City {name: 'Boston'}), (nyc:City {name: 'New York'})
    CREATE (boston)-[:ROUTE {distance: 215, time: 4}]->(nyc)
$$) AS (result agtype);

-- Shortest path query
SELECT * FROM cypher('social_network', $$
    MATCH path = shortestPath(
        (start:City {name: 'Boston'})-[:ROUTE*]-(end:City {name: 'Washington DC'})
    )
    RETURN [node IN nodes(path) | node.name] AS cities,
           length(path) AS hops
$$) AS (cities agtype, hops agtype);

-- All paths with distance calculation
SELECT * FROM cypher('social_network', $$
    MATCH path = (start:City {name: 'New York'})-[:ROUTE*..3]-(end:City {name: 'Washington DC'})
    RETURN [node IN nodes(path) | node.name] AS route,
           REDUCE(totalDist = 0, rel IN relationships(path) | totalDist + rel.distance) AS total_distance,
           length(path) AS stops
    ORDER BY total_distance
$$) AS (route agtype, total_distance agtype, stops agtype);
```

### Exercise 4: Graph Analytics with SQL
```sql
-- Simulate graph analytics using recursive CTEs

-- Create traditional tables for comparison
CREATE TABLE graph_nodes (
    node_id SERIAL PRIMARY KEY,
    node_type VARCHAR(50),
    properties JSONB
);

CREATE TABLE graph_edges (
    edge_id SERIAL PRIMARY KEY,
    from_node INTEGER REFERENCES graph_nodes(node_id),
    to_node INTEGER REFERENCES graph_nodes(node_id),
    edge_type VARCHAR(50),
    properties JSONB
);

-- Insert sample data
INSERT INTO graph_nodes (node_type, properties) VALUES
    ('Person', '{"name": "Alice", "age": 30}'),
    ('Person', '{"name": "Bob", "age": 28}'),
    ('Person', '{"name": "Carol", "age": 32}'),
    ('Person', '{"name": "David", "age": 35}'),
    ('Person', '{"name": "Eve", "age": 27}');

INSERT INTO graph_edges (from_node, to_node, edge_type, properties) VALUES
    (1, 2, 'FRIENDS', '{"since": 2020}'),
    (1, 3, 'FRIENDS', '{"since": 2019}'),
    (2, 4, 'FRIENDS', '{"since": 2021}'),
    (3, 4, 'FRIENDS', '{"since": 2022}'),
    (4, 5, 'FRIENDS', '{"since": 2023}'),
    (2, 5, 'FRIENDS', '{"since": 2021}');

-- Degree centrality (count of connections)
SELECT
    n.node_id,
    n.properties->>'name' AS name,
    COUNT(DISTINCT e.edge_id) AS degree,
    COUNT(DISTINCT CASE WHEN e.from_node = n.node_id THEN e.to_node END) AS out_degree,
    COUNT(DISTINCT CASE WHEN e.to_node = n.node_id THEN e.from_node END) AS in_degree
FROM graph_nodes n
LEFT JOIN graph_edges e ON n.node_id = e.from_node OR n.node_id = e.to_node
WHERE n.node_type = 'Person'
GROUP BY n.node_id, n.properties
ORDER BY degree DESC;

-- Find all paths using recursive CTE
WITH RECURSIVE paths AS (
    -- Base case: direct connections
    SELECT
        e.from_node,
        e.to_node,
        ARRAY[e.from_node, e.to_node] AS path,
        1 AS depth
    FROM graph_edges e

    UNION ALL

    -- Recursive case: extend paths
    SELECT
        p.from_node,
        e.to_node,
        p.path || e.to_node,
        p.depth + 1
    FROM paths p
    JOIN graph_edges e ON p.to_node = e.from_node
    WHERE e.to_node != ALL(p.path)  -- Prevent cycles
      AND p.depth < 4  -- Limit depth
)
SELECT
    n1.properties->>'name' AS from_person,
    n2.properties->>'name' AS to_person,
    p.depth,
    ARRAY(
        SELECT n.properties->>'name'
        FROM unnest(p.path) WITH ORDINALITY AS path_node(id, ord)
        JOIN graph_nodes n ON n.node_id = path_node.id
        ORDER BY path_node.ord
    ) AS path_names
FROM paths p
JOIN graph_nodes n1 ON p.from_node = n1.node_id
JOIN graph_nodes n2 ON p.to_node = n2.node_id
WHERE p.from_node = 1  -- Starting from Alice
ORDER BY p.depth, p.to_node;

-- Triangle detection (find groups of 3 mutually connected people)
SELECT DISTINCT
    n1.properties->>'name' AS person1,
    n2.properties->>'name' AS person2,
    n3.properties->>'name' AS person3
FROM graph_edges e1
JOIN graph_edges e2 ON e1.to_node = e2.from_node
JOIN graph_edges e3 ON e2.to_node = e3.from_node AND e3.to_node = e1.from_node
JOIN graph_nodes n1 ON e1.from_node = n1.node_id
JOIN graph_nodes n2 ON e2.from_node = n2.node_id
JOIN graph_nodes n3 ON e3.from_node = n3.node_id
WHERE e1.from_node < e2.from_node AND e2.from_node < e3.from_node;
```

### Exercise 5: Graph-based Recommendation System
```sql
-- Create product and user interaction graph
CREATE TABLE IF NOT EXISTS users (
    user_id SERIAL PRIMARY KEY,
    username VARCHAR(100),
    preferences JSONB
);

CREATE TABLE IF NOT EXISTS items (
    item_id SERIAL PRIMARY KEY,
    item_name VARCHAR(200),
    category VARCHAR(100),
    tags TEXT[]
);

CREATE TABLE IF NOT EXISTS interactions (
    interaction_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id),
    item_id INTEGER REFERENCES items(item_id),
    interaction_type VARCHAR(50),
    rating NUMERIC(3,2),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Insert sample data
INSERT INTO users (username, preferences) VALUES
    ('alice', '{"interests": ["technology", "books"]}'),
    ('bob', '{"interests": ["sports", "music"]}'),
    ('carol', '{"interests": ["technology", "travel"]}'),
    ('david', '{"interests": ["books", "cooking"]}');

INSERT INTO items (item_name, category, tags) VALUES
    ('Laptop Pro', 'Electronics', ARRAY['technology', 'computing']),
    ('Python Book', 'Books', ARRAY['programming', 'technology']),
    ('Tennis Racket', 'Sports', ARRAY['sports', 'outdoor']),
    ('Guitar', 'Music', ARRAY['music', 'instruments']),
    ('Travel Guide', 'Books', ARRAY['travel', 'adventure']),
    ('Cooking Set', 'Kitchen', ARRAY['cooking', 'home']);

INSERT INTO interactions (user_id, item_id, interaction_type, rating) VALUES
    (1, 1, 'purchase', 5.0),
    (1, 2, 'view', 4.5),
    (2, 3, 'purchase', 4.8),
    (2, 4, 'purchase', 5.0),
    (3, 1, 'purchase', 4.9),
    (3, 5, 'view', 4.0),
    (4, 2, 'purchase', 5.0),
    (4, 6, 'purchase', 4.7);

-- Collaborative filtering: Users who liked similar items
WITH user_similarities AS (
    SELECT
        i1.user_id AS user1,
        i2.user_id AS user2,
        COUNT(*) AS common_items,
        AVG(ABS(i1.rating - i2.rating)) AS rating_diff
    FROM interactions i1
    JOIN interactions i2 ON i1.item_id = i2.item_id AND i1.user_id < i2.user_id
    GROUP BY i1.user_id, i2.user_id
)
SELECT
    u1.username AS user,
    u2.username AS similar_user,
    us.common_items,
    ROUND(us.rating_diff, 2) AS avg_rating_difference
FROM user_similarities us
JOIN users u1 ON us.user1 = u1.user_id
JOIN users u2 ON us.user2 = u2.user_id
ORDER BY us.common_items DESC, us.rating_diff ASC;

-- Content-based recommendation
SELECT
    u.username,
    i.item_name,
    i.category,
    i.tags,
    'Similar to purchased items' AS reason
FROM users u
CROSS JOIN items i
WHERE NOT EXISTS (
    SELECT 1 FROM interactions int
    WHERE int.user_id = u.user_id AND int.item_id = i.item_id
)
AND EXISTS (
    SELECT 1 FROM interactions int2
    JOIN items i2 ON int2.item_id = i2.item_id
    WHERE int2.user_id = u.user_id
    AND i2.tags && i.tags  -- Tag overlap
)
AND u.user_id = 1  -- For Alice
LIMIT 5;

-- Hybrid recommendation score
WITH user_item_scores AS (
    SELECT
        u.user_id,
        i.item_id,
        -- Content score based on tag overlap
        (SELECT COUNT(*) FROM unnest(i.tags) tag
         WHERE tag = ANY(
            SELECT jsonb_array_elements_text(u.preferences->'interests')
         )) * 0.3 AS content_score,
        -- Collaborative score based on similar users
        COALESCE((
            SELECT AVG(int.rating)
            FROM interactions int
            WHERE int.item_id = i.item_id
            AND int.user_id IN (
                SELECT i2.user_id
                FROM interactions i1
                JOIN interactions i2 ON i1.item_id = i2.item_id
                WHERE i1.user_id = u.user_id AND i2.user_id != u.user_id
            )
        ), 0) * 0.7 AS collaborative_score
    FROM users u
    CROSS JOIN items i
    WHERE NOT EXISTS (
        SELECT 1 FROM interactions int
        WHERE int.user_id = u.user_id AND int.item_id = i.item_id
    )
)
SELECT
    u.username,
    i.item_name,
    i.category,
    ROUND(uis.content_score + uis.collaborative_score, 2) AS recommendation_score
FROM user_item_scores uis
JOIN users u ON uis.user_id = u.user_id
JOIN items i ON uis.item_id = i.item_id
WHERE uis.content_score + uis.collaborative_score > 0
ORDER BY u.username, recommendation_score DESC;
```

## Weekly Project: Social Network Graph Database

Build a comprehensive social network with graph capabilities:

1. **User Network**: Multi-degree relationships
2. **Content Sharing**: Posts, likes, comments as graph
3. **Recommendation Engine**: Friend and content suggestions
4. **Analytics**: Influence, communities, trends

### Project Features
- Friend suggestions (friends of friends)
- Content recommendations based on network
- Influence scoring (centrality metrics)
- Community detection
- Shortest path between users

## Advanced Topics

### Graph Algorithms
- **PageRank**: Measure importance/influence
- **Community Detection**: Find clustered groups
- **Betweenness Centrality**: Find bridge nodes
- **Triangle Counting**: Detect tight-knit groups

### Performance Optimization
- Index frequently queried properties
- Use relationship type filtering
- Limit traversal depth
- Cache common query results
- Denormalize when appropriate

### Graph Schema Design
- Use meaningful relationship types
- Store properties on relationships when needed
- Balance between nodes and relationships
- Consider query patterns in design

## Best Practices

### 1. Model Relationships Explicitly
- Use relationship types to convey meaning
- Store relationship metadata as properties
- Make relationships first-class citizens
- Avoid using properties to represent relationships

### 2. Optimize for Traversal
- Index starting points of queries
- Use relationship type filtering
- Limit traversal depth when possible
- Consider bidirectional relationships carefully

### 3. Design for Your Queries
- Model based on how you'll query the data
- Denormalize when it improves query performance
- Use labels to categorize nodes effectively
- Balance between flexibility and performance

### 4. Monitor and Maintain
- Track query performance
- Monitor graph size and density
- Regular index maintenance
- Analyze slow queries and optimize

## Self-Assessment

### Quiz Questions
1. What are the main components of a property graph?
2. How does graph traversal performance compare to SQL joins?
3. When should you use a graph database vs a relational database?
4. What is the purpose of labels in a graph database?
5. How do you prevent infinite loops in graph traversal?

### Practical Exercises
1. Model a social network with users, posts, and interactions
2. Implement a friend recommendation system
3. Find the shortest path between two users
4. Calculate degree centrality for nodes
5. Detect communities using triangle counting

### Reflection Questions
- When is a graph database the best choice?
- How do you balance relationship depth vs query performance?
- What are the challenges of migrating from relational to graph?

## Next Week Preview
Week 17 will cover time-series databases, exploring specialized storage and query optimization for time-stamped data.

## Additional Resources
- [Neo4j Documentation](https://neo4j.com/docs/)
- [Cypher Query Language Reference](https://neo4j.com/docs/cypher-manual/current/)
- [Graph Algorithms Book](https://neo4j.com/graph-algorithms-book/)
- [Apache AGE Documentation](https://age.apache.org/age-manual/master/intro/overview.html)

## FAQ
**Q: When should I use a graph database instead of a relational database?**
A: When relationships are as important as the data itself, especially for social networks, recommendations, and network analysis.

**Q: How do I prevent performance issues with deep traversals?**
A: Set depth limits, use indexes on starting nodes, filter by relationship types, and consider materialized views for common patterns.

**Q: Can I use graph databases for transactional applications?**
A: Yes, modern graph databases like Neo4j support ACID transactions, making them suitable for transactional workloads.

**Q: How do I migrate from a relational database to a graph database?**
A: Start by identifying relationships in your foreign keys, convert them to explicit graph relationships, and denormalize data that travels together in queries.
