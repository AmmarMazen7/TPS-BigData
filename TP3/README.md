# TP3 - La Collecte de Données avec le Bus Kafka

## Structure du projet

```
tp3/
├── docker-compose.yml              # Orchestration de tous les services
├── Dockerfile                      # Image du runner TP3
├── run_tp3.sh                      # Script principal (toutes les étapes du TP)
├── output.txt                      # Fichier de sortie (généré automatiquement)
├── kafka-java-app/
│   ├── SimpleProducer.java         # Producteur Kafka en Java
│   └── SimpleConsumer.java         # Consommateur Kafka en Java
└── spark-kafka-app/
    ├── pom.xml                     # Dépendances Maven
    └── src/main/java/spark/kafka/
        └── SparkKafkaWordCount.java # Application Spark Streaming + Kafka
```

## Services Docker

| Service         | Rôle                                     | Port     |
|----------------|------------------------------------------|----------|
| `zookeeper`    | Coordination Kafka                        | 2181     |
| `kafka`        | Broker principal (broker.id=0)            | 9092     |
| `kafka-broker-1` | Broker secondaire (broker.id=1)         | 9093     |
| `kafka-broker-2` | Broker tertiaire (broker.id=2)          | 9094     |
| `spark`        | Spark Master                              | 8080     |
| `tp3-runner`   | Exécution automatisée de toutes les étapes | -       |

## Lancer le TP

```bash
# 1. Construire et démarrer tous les services
docker compose up --build

# 2. Suivre les logs en temps réel
docker compose logs -f tp3-runner

# 3. Consulter le fichier de sortie
cat output.txt
```

## Étapes exécutées automatiquement

1. **Attente de Kafka** — Vérification que Kafka et Zookeeper sont prêts
2. **Setup multi-broker** — Vérification des 3 brokers
3. **Création du topic** `Hello-Kafka` avec `kafka-topics.sh`
4. **Producteur/Consommateur console** — Envoi et lecture de messages texte
5. **SimpleProducer.java** — Compilation et envoi de 10 messages numériques
6. **SimpleConsumer.java** — Compilation et lecture des messages avec offset/key/value
7. **Build Maven** — `mvn clean compile assembly:single` pour le projet Spark
8. **Envoi de texte** — Messages pour le WordCount dans un topic dédié
9. **SparkKafkaWordCount** — `spark-submit` pour le WordCount en streaming

Toutes les sorties sont enregistrées dans **`output.txt`**.

## Nettoyer l'environnement

```bash
docker compose down -v
```
