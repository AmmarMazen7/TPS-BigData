#!/bin/bash

OUTPUT=/app/output.txt
KAFKA_BIN=/usr/local/kafka/bin
BOOTSTRAP="kafka:9092"

# Helper: log with timestamp
log() {
    echo "" | tee -a "$OUTPUT"
    echo "========================================" | tee -a "$OUTPUT"
    echo ">>> $1" | tee -a "$OUTPUT"
    echo "========================================" | tee -a "$OUTPUT"
}

# Helper: wait for Kafka to be ready
wait_for_kafka() {
    echo "Waiting for Kafka to be ready..." | tee -a "$OUTPUT"
    for i in $(seq 1 30); do
        if $KAFKA_BIN/kafka-topics.sh --list --bootstrap-server $BOOTSTRAP > /dev/null 2>&1; then
            echo "Kafka is ready!" | tee -a "$OUTPUT"
            return 0
        fi
        echo "  Attempt $i/30 - Kafka not ready yet, waiting 5s..." | tee -a "$OUTPUT"
        sleep 5
    done
    echo "ERROR: Kafka did not become ready in time." | tee -a "$OUTPUT"
    exit 1
}

# Helper: wait for HDFS to be ready
wait_for_hdfs() {
    echo "Waiting for HDFS (hdfs://namenode:8020) to be ready..." | tee -a "$OUTPUT"
    for i in $(seq 1 60); do
        if hdfs dfs -D fs.defaultFS=hdfs://namenode:8020 -ls / > /dev/null 2>&1; then
            echo "HDFS is ready!" | tee -a "$OUTPUT"
            return 0
        fi
        echo "  Attempt $i/60 - HDFS not ready yet (or 'namenode' not resolvable), waiting 5s..." | tee -a "$OUTPUT"
        sleep 5
    done
    echo "ERROR: HDFS did not become ready in time." | tee -a "$OUTPUT"
    exit 1
}

# ─────────────────────────────────────────────────────
# START
# ─────────────────────────────────────────────────────
echo "TP3 - La Collecte de Données avec le Bus Kafka" > "$OUTPUT"
echo "Started at: $(date)" | tee -a "$OUTPUT"

# STEP 1: Wait for Kafka & HDFS
# ─────────────────────────────────────────────────────
log "STEP 1: Waiting for Kafka, Zookeeper & HDFS to be ready"
wait_for_kafka
wait_for_hdfs

# ─────────────────────────────────────────────────────
# STEP 2: List brokers / verify multi-broker setup
# ─────────────────────────────────────────────────────
log "STEP 2: Verifying multi-broker setup (broker 0, 1, 2)"
echo "--- Kafka topics list (initial) ---" | tee -a "$OUTPUT"
$KAFKA_BIN/kafka-topics.sh --list --bootstrap-server $BOOTSTRAP 2>&1 | tee -a "$OUTPUT"

# ─────────────────────────────────────────────────────
# STEP 3: Create the Hello-Kafka topic
# ─────────────────────────────────────────────────────
log "STEP 3: Creating topic 'Hello-Kafka'"
$KAFKA_BIN/kafka-topics.sh \
    --create \
    --topic Hello-Kafka \
    --replication-factor 1 \
    --partitions 1 \
    --bootstrap-server $BOOTSTRAP 2>&1 | tee -a "$OUTPUT"

echo "" | tee -a "$OUTPUT"
echo "--- Topics list after creation ---" | tee -a "$OUTPUT"
$KAFKA_BIN/kafka-topics.sh --list --bootstrap-server $BOOTSTRAP 2>&1 | tee -a "$OUTPUT"

echo "" | tee -a "$OUTPUT"
echo "--- Topic details ---" | tee -a "$OUTPUT"
$KAFKA_BIN/kafka-topics.sh \
    --describe \
    --topic Hello-Kafka \
    --bootstrap-server $BOOTSTRAP 2>&1 | tee -a "$OUTPUT"

# ─────────────────────────────────────────────────────
# STEP 4: Producer / Consumer demo with console tools
# ─────────────────────────────────────────────────────
log "STEP 4: Producteur / Consommateur avec les outils console Kafka"

echo "--- Sending test messages via console producer ---" | tee -a "$OUTPUT"
echo -e "Hello Kafka\nBonjour le monde\nTP3 Big Data\nApache Kafka\nStreaming Data" | \
    $KAFKA_BIN/kafka-console-producer.sh \
        --broker-list $BOOTSTRAP \
        --topic Hello-Kafka 2>&1 | tee -a "$OUTPUT"

echo "" | tee -a "$OUTPUT"
echo "--- Reading messages via console consumer ---" | tee -a "$OUTPUT"
timeout 10 $KAFKA_BIN/kafka-console-consumer.sh \
    --bootstrap-server $BOOTSTRAP \
    --topic Hello-Kafka \
    --from-beginning \
    --timeout-ms 5000 2>&1 | tee -a "$OUTPUT"

# ─────────────────────────────────────────────────────
# STEP 5: Compile and run SimpleProducer (Java)
# ─────────────────────────────────────────────────────
log "STEP 5: Compilation et exécution de SimpleProducer.java"
cd /app/kafka-java-app

echo "--- Compiling SimpleProducer.java ---" | tee -a "$OUTPUT"
javac -cp "$KAFKA_HOME/libs/*":. SimpleProducer.java 2>&1 | tee -a "$OUTPUT"

echo "" | tee -a "$OUTPUT"
echo "--- Running SimpleProducer (sends 10 messages to Hello-Kafka) ---" | tee -a "$OUTPUT"
java -cp "$KAFKA_HOME/libs/*":. SimpleProducer Hello-Kafka 2>&1 | tee -a "$OUTPUT"

# ─────────────────────────────────────────────────────
# STEP 6: Compile and run SimpleConsumer (Java)
# ─────────────────────────────────────────────────────
log "STEP 6: Compilation et exécution de SimpleConsumer.java"

echo "--- Compiling SimpleConsumer.java ---" | tee -a "$OUTPUT"
javac -cp "$KAFKA_HOME/libs/*":. SimpleConsumer.java 2>&1 | tee -a "$OUTPUT"

echo "" | tee -a "$OUTPUT"
echo "--- Running SimpleConsumer (reads from Hello-Kafka) ---" | tee -a "$OUTPUT"
java -cp "$KAFKA_HOME/libs/*":. SimpleConsumer Hello-Kafka 2>&1 | tee -a "$OUTPUT"

# ─────────────────────────────────────────────────────
# STEP 7: Build Spark-Kafka Maven project
# ─────────────────────────────────────────────────────
log "STEP 7: Build du projet Maven spark-kafka (SparkKafkaWordCount)"
cd /app/spark-kafka-app

echo "--- Running: mvn clean compile assembly:single ---" | tee -a "$OUTPUT"
mvn clean compile assembly:single -q 2>&1 | tee -a "$OUTPUT"

echo "" | tee -a "$OUTPUT"
echo "--- JAR created ---" | tee -a "$OUTPUT"
ls -lh target/stream-kafka-spark-1-jar-with-dependencies.jar 2>&1 | tee -a "$OUTPUT"

# ─────────────────────────────────────────────────────
# STEP 8: Send messages for Spark WordCount
# ─────────────────────────────────────────────────────
log "STEP 8: Envoi de messages texte pour le WordCount Spark"

# Create a word-count topic
$KAFKA_BIN/kafka-topics.sh \
    --create \
    --topic word-count-input \
    --replication-factor 1 \
    --partitions 1 \
    --bootstrap-server $BOOTSTRAP \
    --if-not-exists 2>&1 | tee -a "$OUTPUT"

echo "--- Sending text messages for word count ---" | tee -a "$OUTPUT"
echo -e "hello world\nhello kafka\nkafka spark streaming\nbig data with kafka and spark\nhello big data" | \
    $KAFKA_BIN/kafka-console-producer.sh \
        --broker-list $BOOTSTRAP \
        --topic word-count-input 2>&1 | tee -a "$OUTPUT"

echo "Messages sent to topic 'word-count-input'" | tee -a "$OUTPUT"

# ─────────────────────────────────────────────────────
# STEP 9: Run Spark Streaming WordCount
# ─────────────────────────────────────────────────────
log "STEP 9: Exécution de SparkKafkaWordCount via spark-submit"

echo "--- Running spark-submit (will process messages for 30s then stop) ---" | tee -a "$OUTPUT"
spark-submit \
    --class spark.kafka.SparkKafkaWordCount \
    --master local[2] \
    /app/spark-kafka-app/target/stream-kafka-spark-1-jar-with-dependencies.jar \
    $BOOTSTRAP \
    word-count-input \
    mySparkConsumerGroup 2>&1 | tee -a "$OUTPUT"

# ─────────────────────────────────────────────────────
# STEP 10: Verify HDFS output
# ─────────────────────────────────────────────────────
log "STEP 10: Vérification des résultats dans HDFS"

echo "--- Listing HDFS output directory ---" | tee -a "$OUTPUT"
hdfs dfs -D fs.defaultFS=hdfs://namenode:8020 -ls -R /user/root/wordcount 2>&1 | tee -a "$OUTPUT"

echo "" | tee -a "$OUTPUT"
echo "--- Reading a sample of the JSON output from HDFS ---" | tee -a "$OUTPUT"
# Find the first JSON file and show its content
JSON_FILE=$(hdfs dfs -D fs.defaultFS=hdfs://namenode:8020 -ls /user/root/wordcount | grep .json | head -n 1 | awk '{print $8}')
if [ ! -z "$JSON_FILE" ]; then
    hdfs dfs -D fs.defaultFS=hdfs://namenode:8020 -cat "$JSON_FILE" | head -n 20 2>&1 | tee -a "$OUTPUT"
else
    echo "No output files found in HDFS yet." | tee -a "$OUTPUT"
fi

# ─────────────────────────────────────────────────────
# DONE
# ─────────────────────────────────────────────────────
log "TP3 COMPLETED"
echo "Finished at: $(date)" | tee -a "$OUTPUT"
echo "" | tee -a "$OUTPUT"
echo "All output has been saved to: $OUTPUT" | tee -a "$OUTPUT"
