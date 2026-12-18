#!/bin/bash

# ==============================================================================
# Ubuntu 26.04 LTS (Resolute Raccoon) Post-Install Script
# Must be run as root or using sudo
# ==============================================================================

set -eo pipefail
export DEBIAN_FRONTEND=noninteractive

# Verificación de root
if [[ "$EUID" -ne 0 ]]; then
  echo "❌ Este script debe ejecutarse como root o usando sudo."
  exit 1
fi

echo "🔧 Actualizando el sistema en Ubuntu 26.04..."
apt update -y && apt upgrade -y


# ------------------------------------------------------------------------------
# GRUPO 1: HERRAMIENTAS ESENCIALES (Instalación por defecto - Orden Alfabético)
# ------------------------------------------------------------------------------
# - bash-completion: Autocompletado avanzado para comandos en la terminal.
# - ca-certificates: Certificados de autoridad para conexiones HTTPS seguras.
# - chrony: Sincronización precisa de hora (clave en VMs tras pausas o snapshots).
# - curl: Descarga de archivos y peticiones HTTP desde la línea de comandos.
# - dnsutils: Utilidades de consulta DNS esenciales (dig, nslookup).
# - git: Sistema de control de versiones.
# - gnupg: Gestión de claves criptográficas para verificar repositorios.
# - htop: Monitor interactivo de procesos del sistema.
# - lsof: Muestra qué procesos tienen abiertos archivos, volúmenes o puertos.
# - mc (Midnight Commander): Gestor de archivos visual en modo texto.
# - mtr: Diagnóstico de red que combina ping y traceroute.
# - nano: Editor de texto simple en terminal.
# - net-tools: Utilidades de red clásicas (netstat, ifconfig).
# - nmap: Escáner de puertos y auditoría de red.
# - qemu-guest-agent: Integración con hipervisores KVM/Proxmox (IP, apagado limpio, fsfreeze).
# - rclone: Sincronización y gestión de almacenamiento en la nube.
# - restic: Herramienta moderna de copias de seguridad cifradas y deduplicadas.
# - rsync: Sincronización y copia rápida de archivos locales o remotos.
# - tar: Compresión y descompresión de archivos.
# - tcpdump: Captura y análisis de paquetes de red en línea de comandos.
# - timeshift: Crea snapshots y puntos de restauración del sistema.
# - tmux: Multiplexor de terminal para sesiones persistentes vía SSH.
# - tree: Visualizador de directorios en formato de árbol.
# - ufw: Interfaz simplificada para gestionar el cortafuegos.
# - unzip: Descompresión de archivos ZIP.
# - vim: Editor de texto avanzado en terminal.
# - wget: Descarga de archivos desde la web.
# - zip: Compresión de archivos en formato ZIP.
# - zstd: Algoritmo de compresión moderno y de ultra alto rendimiento.
echo "🧰 Instalando Grupo 1 (herramientas esenciales)..."
apt install -y \
  bash-completion ca-certificates chrony curl dnsutils git gnupg htop lsof mc \
  mtr nano net-tools nmap qemu-guest-agent rclone restic rsync tar tcpdump \
  timeshift tmux tree ufw unzip vim wget zip zstd

systemctl enable --now chrony
# Solo arranca si existe el canal virtio del hipervisor (evita errores en equipos físicos/VirtualBox)
systemctl enable --now qemu-guest-agent || true

# Base segura para depurar conexiones sin bloquear SSH (ajusta el puerto si usas uno distinto)
ufw default deny incoming
ufw default allow outgoing
ufw allow OpenSSH
ufw --force enable


# ------------------------------------------------------------------------------
# GRUPO 2: HERRAMIENTAS ADICIONALES (Opcional - Orden Alfabético)
# ------------------------------------------------------------------------------
echo ""
read -p "❓ ¿Deseas instalar el Grupo 2: herramientas adicionales (bat, btop, duf, eza, yq, etc.)? (s/n): " install_additional
if [[ "$install_additional" =~ ^[Ss]$ ]]; then
    # - bat: Reemplazo de 'cat' con resaltado de sintaxis e integración con Git.
    # - btop: Monitor de recursos moderno, detallado y visual con soporte de ratón.
    # - duf: Alternativa visual y moderna a 'df -h' para ver uso de discos.
    # - eza: Reemplazo moderno y colorido para el comando 'ls' (con soporte de Git).
    # - fd-find: Alternativa rápida, amigable e intuitiva al comando 'find'.
    # - fzf: Buscador difuso (fuzzy finder) interactivo para archivos e historial.
    # - inotify-tools: Utilidades para monitorear cambios en archivos en tiempo real.
    # - jq: Procesador liviano y flexible de archivos JSON.
    # - ncdu: Analizador visual de uso de disco en modo texto.
    # - ripgrep (rg): Herramienta de búsqueda de texto ultrarrápida.
    # - yq: Procesador de archivos YAML (equivalente a jq, ideal para Docker Compose).
    echo "🧰 Instalando Grupo 2 (herramientas adicionales)..."
    apt install -y bat btop duf eza fd-find fzf inotify-tools jq ncdu ripgrep yq

    echo "🔗 Configurando enlaces simbólicos para comandos modernos..."
    if command -v fdfind &> /dev/null && [ ! -e /usr/local/bin/fd ]; then
        ln -s "$(which fdfind)" /usr/local/bin/fd
    fi
    if command -v batcat &> /dev/null && [ ! -e /usr/local/bin/bat ]; then
        ln -s "$(which batcat)" /usr/local/bin/bat
    fi
else
    echo "⏭️ Omitiendo Grupo 2 (herramientas adicionales)."
fi


# ------------------------------------------------------------------------------
# GRUPO 3: ENTORNO DE CONTENEDORES - DOCKER (Opcional)
# ------------------------------------------------------------------------------
echo ""
read -p "❓ ¿Deseas instalar el Grupo 3: Docker y Docker Compose? (s/n): " install_docker
if [[ "$install_docker" =~ ^[Ss]$ ]]; then
    # - docker-ce: Motor de contenedores Docker Community Edition.
    # - docker-ce-cli: Cliente CLI para comunicarse con el daemon de Docker.
    # - containerd.io: Runtime de contenedores administrado por Docker.
    # - docker-buildx-plugin: Extensión para compilaciones avanzadas (BuildKit).
    # - docker-compose-plugin: Orquestación multi-contenedor con 'docker compose'.
    echo "🐳 Instalando Grupo 3 (Docker y Docker Compose)..."
    install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor --yes -o /etc/apt/keyrings/docker.gpg
    chmod a+r /etc/apt/keyrings/docker.gpg

    ARCH="$(dpkg --print-architecture)"
    CODENAME="$(. /etc/os-release && echo "$VERSION_CODENAME")"

    # Usa el codename actual si existe en el repo de Docker; de lo contrario cae a noble
    if curl -fsSI "https://download.docker.com/linux/ubuntu/dists/${CODENAME}/InRelease" > /dev/null 2>&1; then
        DOCKER_SUITE="$CODENAME"
    else
        echo "ℹ️ Repositorio de Docker para '${CODENAME}' no publicado aún; usando 'noble' como respaldo."
        DOCKER_SUITE="noble"
    fi

    echo "deb [arch=${ARCH} signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu ${DOCKER_SUITE} stable" \
        > /etc/apt/sources.list.d/docker.list

    apt update -y
    apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
    systemctl enable --now docker
    echo "✅ Docker instalado y activo correctamente (suite: ${DOCKER_SUITE})."
else
    echo "⏭️ Omitiendo Grupo 3 (Docker)."
fi

# ------------------------------------------------------------------------------
# CONTROL / AUTOMATIZACIÓN - ANSIBLE (Opcional - Solo nodo de control)
# ------------------------------------------------------------------------------
echo ""
read -r -p "❓PILAS, solo en el nodo principal ¿Instalar Ansible en esta máquina (nodo de control)? (s/n): " install_ansible
if [[ "$install_ansible" =~ ^[Ss]$ ]]; then
  echo "⚙️ Instalando pipx y ansible-core..."
  apt install -y pipx python3-venv sshpass
  pipx ensurepath
  PIPX_HOME=/opt/pipx PIPX_BIN_DIR=/usr/local/bin pipx install --include-deps ansible-core
  echo "✅ Ansible instalado en /usr/local/bin/ansible (verifica con: ansible --version)."
else
  echo "⏭️ Omitiendo Ansible."
fi


echo "🧹 Limpiando el sistema..."
apt autoremove -y
apt clean

echo "✅ Configuración post-instalación completada. ¡Ubuntu 26.04 está listo!"
