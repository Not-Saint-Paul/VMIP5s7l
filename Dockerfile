FROM eclipse-temurin:21-jre-jammy@sha256:c49679030e6d840bd2ec87f6f0fe4bef44f788db4b80128c2b09f71563aa1a7f

WORKDIR /opt/access
RUN mkdir -p data && chown 10001:10001 data
COPY out/app-all.jar out/app-all.jar
COPY scripts/init-db.sh scripts/init.sql scripts/

USER 10001:10001
RUN LAB_DB_INIT_CLASSPATH=out/app-all.jar bash ./scripts/init-db.sh

ENTRYPOINT ["java", "-jar", "out/app-all.jar"]
