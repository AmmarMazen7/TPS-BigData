# TP2 - Traitement par Lot et Streaming avec Spark

Automated Docker setup for [TP Big Data TP2](https://insatunisia.github.io/TP-BigData/tp2/).

All command outputs are automatically saved to **`output.txt`**.

---

## Project Structure

```
tp2-spark/
├── Dockerfile                          # Single-node Hadoop + Spark container
├── docker-compose.yml                  # Easy build & run
├── run_tp2.sh                          # Main script (runs all TP2 steps)
├── config/
│   ├── hadoop/
│   │   ├── core-site.xml
│   │   ├── hdfs-site.xml
│   │   ├── mapred-site.xml
│   │   └── yarn-site.xml
│   └── spark/
│       └── spark-defaults.conf
├── data/
│   └── purchases.txt                   # Sample input data for batch job
├── wordcount-spark/                    # Spark Batch (Java/Maven project)
│   ├── pom.xml
│   └── src/main/java/spark/batch/tp21/
│       └── WordCountTask.java
└── stream/                             # Spark Streaming (Java/Maven project)
    ├── pom.xml
    └── src/main/java/spark/streaming/tp22/
        └── Stream.java
```

---

## What Gets Executed (Steps)

| Step | Description |
|------|-------------|
| 1 | Start SSH service |
| 2 | Start Hadoop HDFS + YARN daemons |
| 3 | Create HDFS directory structure |
| 4 | Create `file1.txt` and upload to HDFS |
| 5 | Run **Spark Shell** (Scala) WordCount on `file1.txt` |
| 6 | Build **Spark Batch** Java project with Maven |
| 7 | Upload `purchases.txt` to HDFS |
| 8 | Run **Spark Batch** WordCount (`spark-submit`, local mode) |
| 9 | Build **Spark Streaming** Java project with Maven |
| 10 | Run **Spark Streaming** (socket, 30s demo with netcat) |
| 11 | Print full HDFS directory listing |

---

## How to Run

### Option 1 — Docker Compose (recommended)

```bash
# Build and run everything — output.txt will appear in ./output/ on your machine
docker compose up --build
```

After it finishes, find your results at:
- **`./output/output.txt`** — all command outputs captured here

### Option 2 — Docker directly

```bash
# Build
docker build -t spark-tp2 .

# Run (mounts a local folder to retrieve output.txt)
docker run --rm \
  -v $(pwd)/output:/root/output_host \
  spark-tp2

# Get output.txt
ls output/output.txt
```

### Option 3 — Interactive shell

```bash
# Build image
docker build -t spark-tp2 .

# Start interactive shell instead of running the script
docker run -it --entrypoint /bin/bash spark-tp2

# Inside the container, run manually:
/root/run_tp2.sh
cat /root/output.txt
```

---

## Output

All steps write to `/root/output.txt` inside the container.

When using `docker compose up`, it is automatically copied to **`./output/output.txt`** on your host machine.

---

## Web UIs (while container is running)

| Service | URL |
|---------|-----|
| HDFS NameNode | http://localhost:9870 |
| YARN ResourceManager | http://localhost:8088 |
| Spark App UI | http://localhost:4040 |

---

## Tools & Versions

| Tool | Version |
|------|---------|
| Apache Hadoop | 3.3.6 |
| Apache Spark | 3.5.0 |
| Java | 1.8 (OpenJDK) |
| Maven | 3.9.6 |
| Docker | latest |
