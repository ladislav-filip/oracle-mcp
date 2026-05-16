# Oracle XE 21c s předpřipraveným eshop schématem a účty.
# Vyžaduje adresář docker/.build/oradata/ (viz build-image.ps1 / build-image.sh -ExportOradata).
ARG BASE_IMAGE=container-registry.oracle.com/database/express:21.3.0-xe
FROM ${BASE_IMAGE}

LABEL org.opencontainers.image.title="Oracle XE Eshop MCP" \
      org.opencontainers.image.description="Oracle 21c XE s testovacím eshopem (ESHOP) a účty eshop_reader, eshop_admin"

# Hesla musí odpovídat hodnotám použitým při generování .build/oradata (výchozí z .env.example).
ENV ORACLE_PWD=OracleDev1 \
    ESHOP_READER_PWD=EshopReader1 \
    ESHOP_ADMIN_PWD=EshopAdmin1 \
    ESHOP_SCHEMA_PWD=EshopSchema1

COPY .build/oradata/ /opt/oracle/oradata/
