FROM maven:3.9.5-eclipse-temurin-8

# Install required tools
RUN apt-get update && apt-get install -y \
    wget \
    curl \
    netcat-openbsd \
    && rm -rf /var/lib/apt/lists/*

# Download and install Kafka
ENV KAFKA_VERSION=3.6.1
ENV SCALA_VERSION=2.13
ENV KAFKA_HOME=/usr/local/kafka

RUN wget https://archive.apache.org/dist/kafka/${KAFKA_VERSION}/kafka_${SCALA_VERSION}-${KAFKA_VERSION}.tgz -O /tmp/kafka.tgz \
    && tar -xzf /tmp/kafka.tgz -C /usr/local/ \
    && mv /usr/local/kafka_${SCALA_VERSION}-${KAFKA_VERSION} ${KAFKA_HOME} \
    && rm /tmp/kafka.tgz

ENV PATH="${KAFKA_HOME}/bin:${PATH}"

# Download Spark
ENV SPARK_VERSION=3.5.0
ENV SPARK_HOME=/usr/local/spark

RUN wget https://archive.apache.org/dist/spark/spark-${SPARK_VERSION}/spark-${SPARK_VERSION}-bin-hadoop3.tgz -O /tmp/spark.tgz \
    && tar -xzf /tmp/spark.tgz -C /usr/local/ \
    && mv /usr/local/spark-${SPARK_VERSION}-bin-hadoop3 ${SPARK_HOME} \
    && rm /tmp/spark.tgz

ENV PATH="${SPARK_HOME}/bin:${PATH}"

# Download Hadoop
ENV HADOOP_VERSION=3.3.6
ENV HADOOP_HOME=/usr/local/hadoop

RUN wget https://archive.apache.org/dist/hadoop/common/hadoop-${HADOOP_VERSION}/hadoop-${HADOOP_VERSION}.tar.gz -O /tmp/hadoop.tgz \
    && tar -xzf /tmp/hadoop.tgz -C /usr/local/ \
    && mv /usr/local/hadoop-${HADOOP_VERSION} ${HADOOP_HOME} \
    && rm /tmp/hadoop.tgz

ENV PATH="${HADOOP_HOME}/bin:${HADOOP_HOME}/sbin:${PATH}"


WORKDIR /app

# Copy all source files
COPY kafka-java-app/ ./kafka-java-app/
COPY spark-kafka-app/ ./spark-kafka-app/
COPY run_tp3.sh ./run_tp3.sh

RUN chmod +x /app/run_tp3.sh

# Create output file
RUN touch /app/output.txt

CMD ["/app/run_tp3.sh"]
