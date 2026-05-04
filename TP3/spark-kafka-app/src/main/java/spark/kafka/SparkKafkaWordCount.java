package spark.kafka;

import java.util.Arrays;

import org.apache.spark.api.java.function.FlatMapFunction;
import org.apache.spark.api.java.function.MapFunction;
import org.apache.spark.sql.Dataset;
import org.apache.spark.sql.Encoders;
import org.apache.spark.sql.Row;
import org.apache.spark.sql.SparkSession;

import scala.Tuple2;

public class SparkKafkaWordCount {

    public static void main(String[] args) throws Exception {

        if (args.length < 3) {
            System.err.println("Usage: SparkKafkaWordCount <bootstrap-servers> <subscribe-topics> <group-id>");
            System.exit(1);
        }

        String bootstrapServers = args[0];
        String topics = args[1];
        String groupId = args[2];

        SparkSession spark = SparkSession
                .builder()
                .appName("SparkKafkaWordCount")
                .getOrCreate();

        // Create DataFrame representing the stream of input lines from Kafka
        Dataset<Row> df = spark
                .readStream()
                .format("kafka")
                .option("kafka.bootstrap.servers", bootstrapServers)
                .option("subscribe", topics)
                .option("kafka.group.id", groupId)
                .option("startingOffsets", "earliest")
                .load();

        Dataset<Row> wordCounts = df.selectExpr("CAST(key AS STRING)", "CAST(value AS STRING)")
                .as(Encoders.tuple(Encoders.STRING(), Encoders.STRING()))
                .flatMap(
                    (FlatMapFunction<Tuple2<String, String>, String>) value ->
                        Arrays.asList(value._2.split(" ")).iterator(),
                    Encoders.STRING()
                )
                .groupByKey((MapFunction<String, String>) value -> value, Encoders.STRING())
                .count()
                .toDF("word", "count");

        // Console output
        wordCounts.writeStream()
                .outputMode("complete")
                .format("console")
                .start();

        // HDFS output (JSON via foreachBatch)
        wordCounts.writeStream()
                .outputMode("complete")
                .foreachBatch((batchDF, batchId) -> {
                    batchDF.write()
                            .mode("overwrite")
                            .json("hdfs://namenode:8020/user/root/wordcount");
                })
                .start()
                .awaitTermination(30000); // Run for 30 seconds then stop
    }
}
