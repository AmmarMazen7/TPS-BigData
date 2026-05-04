# TP3 - Data Collection with Apache Kafka

This project implements a complete data pipeline using **Apache Kafka** as a message broker and **Apache Spark Streaming** for real-time processing.

## 📁 Project Structure

```
TP3/
├── docker-compose.yml              # Orchestration for all services
├── Dockerfile                      # TP3 Runner image (contains Spark & Java)
├── run_tp3.sh                      # Main automation script
├── kafka-java-app/                 # Native Kafka Java applications
│   ├── SimpleProducer.java         # Kafka Producer in Java
│   └── SimpleConsumer.java         # Kafka Consumer in Java
└── spark-kafka-app/                # Spark + Kafka Integration
    ├── pom.xml                     # Maven dependencies
    └── src/main/java/spark/kafka/
        └── SparkKafkaWordCount.java # Spark Streaming WordCount from Kafka
```

---

## 🏗 Docker Services

The environment uses a multi-broker setup for Kafka:

| Service | Role | Port |
|---------|------|------|
| `zookeeper` | Kafka coordination | 2181 |
| `kafka` | Primary Broker (ID 0) | 9092 |
| `kafka-broker-1` | Secondary Broker (ID 1) | 9093 |
| `kafka-broker-2` | Tertiary Broker (ID 2) | 9094 |
| `spark` | Spark Master | 8080 |
| `tp3-runner` | Automation script execution | - |

---

## 🚀 How to Run

1. **Build and start all services**:
   ```bash
   docker compose up --build
   ```

2. **Follow execution progress**:
   ```bash
   docker compose logs -f tp3-runner
   ```

3. **Check output**:
   All execution results are captured in `TP3/output.txt`.

---

## ⚙ Automated Steps

The `tp3-runner` service automatically performs the following:
1. **Health Checks**: Waits for Kafka and Zookeeper to be ready.
2. **Multi-broker Verification**: Ensures all 3 brokers are active.
3. **Topic Management**: Creates the `Hello-Kafka` topic.
4. **Console Demo**: Tests connectivity with `kafka-console-producer`.
5. **Java Native API**: Compiles and runs `SimpleProducer` and `SimpleConsumer`.
6. **Spark Integration**: Builds the Maven project and submits a `SparkKafkaWordCount` job.
7. **Streaming Test**: Sends sample data to Kafka and processes it via Spark.

---

## 🧹 Cleanup

To stop and remove all containers and volumes:
```bash
docker compose down -v
```
