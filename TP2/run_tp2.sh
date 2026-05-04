#!/bin/bash
# =============================================================================
# TP2 - Traitement par Lot et Streaming avec Spark
# All output is appended to /root/output.txt
# =============================================================================

OUTPUT=/root/output.txt
> "$OUTPUT"  # Clear/create output file

log() {
    echo ""                                        | tee -a "$OUTPUT"
    echo "=============================================" | tee -a "$OUTPUT"
    echo ">>> $1"                                  | tee -a "$OUTPUT"
    echo "=============================================" | tee -a "$OUTPUT"
}

run() {
    echo ""           | tee -a "$OUTPUT"
    echo "$ $*"       | tee -a "$OUTPUT"
    eval "$@" 2>&1    | tee -a "$OUTPUT"
    echo ""           | tee -a "$OUTPUT"
}

# =============================================================================
log "STEP 1 — Starting SSH service"
# =============================================================================
service ssh start 2>&1 | tee -a "$OUTPUT"

# =============================================================================
log "STEP 2 — Starting Hadoop daemons (HDFS + YARN)"
# =============================================================================
run "$HADOOP_HOME/sbin/start-dfs.sh"
run "$HADOOP_HOME/sbin/start-yarn.sh"

echo "Waiting for HDFS to be ready..." | tee -a "$OUTPUT"
sleep 15

run "jps"

# =============================================================================
log "STEP 3 — Creating HDFS directory structure"
# =============================================================================
run "hdfs dfs -mkdir -p /user/root"
run "hdfs dfs -mkdir -p input"

# =============================================================================
log "STEP 4 — Creating file1.txt and uploading to HDFS (Spark Shell test)"
# =============================================================================
cat > /root/file1.txt << 'EOF'
Hello Spark Wordcount!
Hello Hadoop Also :)
EOF

echo "Contents of file1.txt:" | tee -a "$OUTPUT"
run "cat /root/file1.txt"
run "hdfs dfs -put -f /root/file1.txt ."
run "hdfs dfs -ls ."

# =============================================================================
log "STEP 5 — Running Spark Shell WordCount (Scala) on file1.txt"
# =============================================================================
run "spark-shell --master local 2>/dev/null << 'SCALA_EOF'
val lines = sc.textFile(\"file1.txt\")
val words = lines.flatMap(_.split(\"\\\\s+\"))
val wc = words.map(w => (w, 1)).reduceByKey(_ + _)
wc.saveAsTextFile(\"file1.count\")
wc.collect().foreach(println)
SCALA_EOF"

echo "" | tee -a "$OUTPUT"
echo "Downloading file1.count results from HDFS..." | tee -a "$OUTPUT"
run "hdfs dfs -get -f file1.count /root/file1.count"
echo "WordCount results (part-00000):" | tee -a "$OUTPUT"
run "cat /root/file1.count/part-00000 2>/dev/null || echo '(empty)'"
echo "WordCount results (part-00001):" | tee -a "$OUTPUT"
run "cat /root/file1.count/part-00001 2>/dev/null || echo '(empty)'"

# =============================================================================
log "STEP 6 — Building Spark Batch WordCount Java project (Maven)"
# =============================================================================
cd /root/wordcount-spark
run "mvn package -q 2>&1 | tail -20"

echo "JAR built:" | tee -a "$OUTPUT"
run "ls -lh target/*.jar"

# =============================================================================
log "STEP 7 — Uploading purchases.txt to HDFS"
# =============================================================================
run "hdfs dfs -put -f /root/data/purchases.txt input/"
run "hdfs dfs -ls input/"

# =============================================================================
log "STEP 8 — Running Spark Batch WordCount (local mode) on purchases.txt"
# =============================================================================
run "hdfs dfs -rm -r -f out-spark"
run "spark-submit \
  --class spark.batch.tp21.WordCountTask \
  --master local[*] \
  target/wordcount-spark-1.0-SNAPSHOT.jar \
  hdfs://localhost:9000/user/root/input/purchases.txt \
  hdfs://localhost:9000/user/root/out-spark"

echo "Results from out-spark:" | tee -a "$OUTPUT"
run "hdfs dfs -ls out-spark/"
run "hdfs dfs -cat out-spark/part-00000 2>/dev/null | head -30"
run "hdfs dfs -cat out-spark/part-00001 2>/dev/null | head -30"

# =============================================================================
log "STEP 9 — Building Spark Streaming project (Maven)"
# =============================================================================
cd /root/stream
run "mvn package -q 2>&1 | tail -20"

echo "Streaming JAR built:" | tee -a "$OUTPUT"
run "ls -lh target/*.jar"

# =============================================================================
log "STEP 10 — Running Spark Streaming WordCount (socket, 30s demo)"
# =============================================================================

# Start a netcat server that sends pre-defined text, then closes
(
    sleep 5
    echo "Hello Spark Streaming"
    sleep 2
    echo "Hello Hadoop Hello Spark"
    sleep 2
    echo "Big Data Streaming is fun"
    sleep 2
    echo "Spark processes data in real time"
    sleep 2
    echo "Hello Hello Hello Spark Spark"
    sleep 2
    echo "Apache Spark Apache Hadoop"
    sleep 2
) | nc -lk 9999 &
NC_PID=$!

echo "Netcat server started (PID $NC_PID), sending test messages for 30s..." | tee -a "$OUTPUT"

run "spark-submit \
  --class spark.streaming.tp22.Stream \
  --master local[*] \
  target/stream-1.0-SNAPSHOT.jar"

kill $NC_PID 2>/dev/null || true

# =============================================================================
log "STEP 11 — Summary of HDFS contents"
# =============================================================================
run "hdfs dfs -ls -R /"

# =============================================================================
log "TP2 COMPLETE — All output saved to /root/output.txt"
# =============================================================================
echo ""                                          | tee -a "$OUTPUT"
echo "output.txt size: $(wc -l < $OUTPUT) lines" | tee -a "$OUTPUT"
