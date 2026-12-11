FROM ghcr.io/olivetin/olivetin:latest

USER root

RUN microdnf install -y wol openssh-clients \
    && microdnf clean all
