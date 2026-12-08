# Imagen headless de Godot para exportar el juego y correr tests.
# No incluye editor gráfico: el desarrollo se hace con tools/godot (Windows).

FROM ubuntu:24.04

ARG GODOT_VERSION=4.7.2
ARG GODOT_RELEASE=stable

ENV GODOT_BASE_URL=https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-${GODOT_RELEASE}

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates wget unzip fontconfig \
 && rm -rf /var/lib/apt/lists/*

# --- Binario de Godot (Linux) -------------------------------------------------
RUN wget -q ${GODOT_BASE_URL}/Godot_v${GODOT_VERSION}-${GODOT_RELEASE}_linux.x86_64.zip -O /tmp/godot.zip \
 && unzip -q /tmp/godot.zip -d /tmp \
 && mv /tmp/Godot_v${GODOT_VERSION}-${GODOT_RELEASE}_linux.x86_64 /usr/local/bin/godot \
 && chmod +x /usr/local/bin/godot \
 && rm /tmp/godot.zip

# --- Plantillas de exportación ------------------------------------------------
RUN wget -q ${GODOT_BASE_URL}/Godot_v${GODOT_VERSION}-${GODOT_RELEASE}_export_templates.tpz -O /tmp/templates.tpz \
 && mkdir -p /root/.local/share/godot/export_templates/${GODOT_VERSION}.${GODOT_RELEASE} \
 && unzip -q /tmp/templates.tpz -d /tmp \
 && mv /tmp/templates/* /root/.local/share/godot/export_templates/${GODOT_VERSION}.${GODOT_RELEASE}/ \
 && rm -rf /tmp/templates /tmp/templates.tpz

WORKDIR /project
