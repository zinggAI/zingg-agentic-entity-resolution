# Zingg input pipes by source

Taken from docs.zingg.ai "Connect your data" (Community edition, JSON config). Each page can be read as Markdown by adding `.md`, for example `https://docs.zingg.ai/zingg/connect-your-data/connect-relational-databases.md`. The index is `https://docs.zingg.ai/zingg/llms.txt`. Read the page for your source before writing the pipe, because JAR versions, props and editions change.

Only local CSV has been run end to end with this skill. Every other pipe below follows the docs and is untested. If one fails, report the exact error to the user.

## Which key holds the location

| Format | Key in `props` |
|---|---|
| `csv` (also TSV, with `"delimiter": "\t"`) | `location` |
| `parquet`, `avro`, `json` | `path` |
| `delta` | `location` |
| `jdbc` | `url` + `dbtable` |

For CSV, set `header` and an explicit `schema` string (Spark SQL types, columns in file order). Zingg maps CSV columns by position. For Parquet, Avro, JSON, JDBC and the warehouse connectors the source supplies the column names, so use the source's real column names in `fieldName` and `fields`. JSON files: add `"multiLine": "true"` for multiline JSON; JSON Lines needs nothing extra.

## Sources

| Source | `format` | Needs | Doc page |
|---|---|---|---|
| Local or mounted CSV, TSV | `csv` | nothing | connect-file-formats |
| Local Parquet, Avro, JSON | `parquet`, `avro`, `json` | nothing | connect-file-formats |
| AWS S3 | `csv`, `parquet`, `avro`, `json` with an `s3a://` path | Hadoop AWS JARs, AWS credentials in the environment | connect-cloud-storage |
| Google Cloud Storage | same, `gs://` path | GCS access; the docs point to the Dataproc guide | connect-cloud-storage |
| Azure Blob | the docs tab is empty | confirm with the user | connect-cloud-storage |
| Azure Data Lake, Databricks files | same, `abfss://` path | see the page | connect-cloud-warehouses/connect-azure-databricks |
| Microsoft Fabric OneLake | same, `abfss://<workspace>@onelake.dfs.fabric.microsoft.com/<lakehouse>/Files/...` | see the page | connect-cloud-warehouses/connect-microsoft-fabric |
| PostgreSQL, MySQL, SQL Server, DB2, MariaDB, Oracle | `jdbc` | the database's JDBC driver JAR | connect-relational-databases |
| Snowflake (as a Spark source) | `net.snowflake.spark.snowflake` | two JARs | connect-cloud-warehouses/connect-snowflake |
| BigQuery | `bigquery` | two JARs, a Hadoop property, Google credentials | connect-cloud-warehouses/connect-bigquery |
| Exasol | `com.exasol.spark` | the connector's assembly JAR | connect-cloud-warehouses/connect-exasol |
| MongoDB | `mongo` | see the page | connect-nosql-databases |
| Cassandra | `CASSANDRA` | see the page (the docs show it as an output; use the same props under `data` to read) | connect-nosql-databases |
| Redshift | `jdbc` with the Redshift driver | the docs page says it is still being confirmed | connect-cloud-warehouses/connect-redshift |
| Neo4j | `org.neo4j.spark.DataSource` | output only per the docs | connect-graph-databases-neo4j |

Edition notes: the docs disagree on Delta. The Databricks page says Delta and Unity Catalog are Enterprise only, while the Fabric page and the pipes overview list Delta as available in all editions. Check before using Delta, and use Unity Catalog only if the user has Enterprise. XLSX is listed on zingg.ai but its connector is not confirmed in the docs, so treat it as unsupported and ask for a CSV export.

## Snippets

Secrets: write `${NAME}` placeholders in `config.template.json` and fill them from environment variables when you create `config.json`. Never print a filled config.

```json
{ "name": "src", "format": "csv",
  "props": { "location": "/work/data/input.csv", "delimiter": ",", "header": "true" },
  "schema": "col1 string, col2 string" }
```

```json
{ "name": "src", "format": "parquet", "props": { "path": "/work/data/input.parquet" } }
```

S3 (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, and `AWS_SESSION_TOKEN` with MFA, passed to Docker with `-e`):

```json
{ "name": "src", "format": "csv",
  "props": { "location": "s3a://<bucket>/<path>/input.csv", "delimiter": ",", "header": "true" },
  "schema": "col1 string, col2 string" }
```

GCS:

```json
{ "name": "src", "format": "csv",
  "props": { "location": "gs://<bucket>/input.csv", "delimiter": ",", "header": "true" },
  "schema": "col1 string, col2 string" }
```

PostgreSQL (swap `url` and `driver` for other databases: SQL Server `jdbc:sqlserver://host:1433;databaseName=db` and `com.microsoft.sqlserver.jdbc.SQLServerDriver`; MySQL `jdbc:mysql://host:3306/db` and `com.mysql.cj.jdbc.Driver`; DB2 `jdbc:db2://host:50000/db` and `com.ibm.db2.jcc.DB2Driver`; MariaDB `jdbc:mariadb://host:3306/db` and `org.mariadb.jdbc.Driver`; Oracle `jdbc:oracle:thin:@host:1521:db` and `oracle.jdbc.OracleDriver`). From Docker Desktop, a database on the host machine is `host.docker.internal`, not `localhost`.

```json
{ "name": "src", "format": "jdbc",
  "props": { "url": "jdbc:postgresql://<host>:5432/<db>", "dbtable": "<table>",
             "driver": "org.postgresql.Driver", "user": "${DB_USER}", "password": "${DB_PASSWORD}" } }
```

Snowflake:

```json
{ "name": "src", "format": "net.snowflake.spark.snowflake",
  "props": { "sfUrl": "<account>.snowflakecomputing.com", "sfUser": "${SF_USER}", "sfPassword": "${SF_PASSWORD}",
             "sfDatabase": "<db>", "sfSchema": "<schema>", "sfWarehouse": "<warehouse>", "dbtable": "<table>" } }
```

BigQuery (mount the key file read-only and point `credentialsFile` at the path inside the container):

```json
{ "name": "src", "format": "bigquery",
  "props": { "credentialsFile": "/secrets/key.json", "table": "<project>.<dataset>.<table>", "viewsEnabled": true } }
```

MongoDB (URI form `mongodb://user:password@host:port/database.collection`):

```json
{ "name": "src", "format": "mongo", "props": { "uri": "${MONGO_URI}" } }
```

Exasol:

```json
{ "name": "src", "format": "com.exasol.spark",
  "props": { "host": "<first internal node IPv4>", "port": "8563", "username": "${EXA_USER}", "password": "${EXA_PASSWORD}",
             "query": "SELECT * FROM <SCHEMA>.<TABLE>" } }
```

## JARs and `zingg.conf`

Connectors that need JARs read them from `spark.jars` in a properties file. Put the JAR files in `jars/` in the run folder and write `zingg.conf`:

```
spark.jars=/work/jars/<first>.jar,/work/jars/<second>.jar
```

Then add `--properties-file /work/zingg.conf` to every `zingg.sh` command. The JAR versions in the docs are examples. Check that they match the Spark and Hadoop versions inside the image you run. Download JARs only from the vendor's or Maven's official location, and tell the user the file names first.

## Output pipes

Default to a local CSV output: `{"name": "out", "format": "csv", "props": {"location": "/work/output", "delimiter": ",", "header": "true"}}`. The same connectors work as outputs (docs show S3, GCS, Fabric, BigQuery, Cassandra, Exasol and Neo4j). Some examples carry `"mode": "Append"`, which adds rows to an existing target. Write to a remote destination only after the user has confirmed the exact target, always to a new table or path, never to the source.
