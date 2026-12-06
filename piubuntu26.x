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
# HERRAMIENTAS ESENCIALES Y DE RED (Instalación por defecto - Orden Alfabético)
# ------------------------------------------------------------------------------
# - bash-completion: Autocompletado avanzado para comandos en la terminal.
# - curl: Descarga de archivos y peticiones HTTP desde la línea de comandos.
# - dnsutils: Utilidades de consulta DNS esenciales (dig, nslookup).
# - git: Sistema de control de versiones.
# - htop: Monitor interactivo de procesos del sistema.
# - mc (Midnight Commander): Gestor de archivos visual en modo texto.
# - mtr: Diagnóstico de red que combina ping y traceroute.
# - nano: Editor de texto simple en terminal.
# - net-tools: Utilidades de red clásicas (netstat, ifconfig).
# - nmap: Escáner de puertos y auditoría de red.
# - rsync: Sincronización y copia rápida de archivos locales o remotos.
# - tar: Compresión y descompresión de archivos.
# - timeshift: Crea snapshots y puntos de restauración del sistema (archivos de sistema y configuraciones) para revertir cambios fallidos.
# - tree: Visualizador de directorios en formato de árbol.
# - unzip: Descompresión de archivos ZIP.
# - vim: Editor de texto avanzado en terminal.
# - wget: Descarga de archivos desde la web.
# - zip: Compresión de archivos en formato ZIP.
# - zstd: Algoritmo de compresión moderno y de ultra alto rendimiento.
echo "🧰 Instalando herramientas esenciales y de red..."
apt install -y bash-completion curl dnsutils git htop mc mtr nano net-tools nmap rsync tar timeshift tree unzip vim wget zip zstd


# ------------------------------------------------------------------------------
# GRUPO 1: HERRAMIENTAS MODERNAS Y ADICIONALES (Opcional - Orden Alfabético)
# ------------------------------------------------------------------------------
echo ""
read -p "❓ ¿Deseas instalar el grupo de herramientas modernas y adicionales (bat, btop, eza, fd, etc.)? (s/n): " install_modern
if [[ "$install_modern" =~ ^[Ss]$ ]]; then
    # - bat: Reemplazo de 'cat' con resaltado de sintaxis e integración con Git.
    # - btop: Monitor de recursos moderno, detallado y visual con soporte de ratón.
    # - eza: Reemplazo moderno y colorido para el comando 'ls' (con soporte de Git).
    # - fd-find: Alternativa rápida, amigable e intuitiva al comando 'find'.
    # - fzf: Buscador difuso (fuzzy finder) interactivo para archivos e historial.
    # - inotify-tools: Utilidades para monitorear cambios en archivos en tiempo real.
    # - jq: Procesador liviano y flexible de archivos JSON.
    # - ncdu: Analizador visual de uso de disco en modo texto.
    # - ripgrep (rg): Herramienta de búsqueda de texto ultrarrápida.
    echo "🧰 Instalando herramientas modernas y adicionales..."
    apt install -y bat btop eza fd-find fzf inotify-tools jq ncdu ripgrep

    echo "🔗 Configurando enlaces simbólicos para comandos modernos..."
    if command -v fdfind &> /dev/null && [ ! -e /usr/local/bin/fd ]; then
        ln -s "$(which fdfind)" /usr/local/bin/fd
    fi
    if command -v batcat &> /dev/null && [ ! -e /usr/local/bin/bat ]; then
        ln -s "$(which batcat)" /usr/local/bin/bat
    fi
else
    echo "⏭️ Omitiendo herramientas modernas y adicionales."
fi


# ------------------------------------------------------------------------------
# GRUPO 2: ENTORNO DE CONTENEDORES - DOCKER (Opcional)
# ------------------------------------------------------------------------------
echo ""
read -p "❓ ¿Deseas instalar Docker y Docker Compose? (s/n): " install_docker
if [[ "$install_docker" =~ ^[Ss]$ ]]; then
    # - docker-ce: Motor de contenedores Docker Community Edition.
    # - docker-ce-cli: Cliente CLI para comunicarse con el daemon de Docker.
    # - containerd.io: Runtime de contenedores administrado por Docker.
    # - docker-buildx-plugin: Extensión para compilaciones avanzadas de imágenes (BuildKit).
    # - docker-compose-plugin: Orquestación de servicios multi-contenedor con 'docker compose'.
    echo "🐳 Instalando Docker y Docker Compose..."
    apt install -y ca-certificates curl gnupg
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
    echo "⏭️ Omitiendo la instalación de Docker."
fi


# ------------------------------------------------------------------------------
# GRUPO 3: AUDITORÍA DE SEGURIDAD, HARDENING Y VULNERABILIDADES (Opcional)
# ------------------------------------------------------------------------------
echo ""
read -p "❓ ¿Deseas instalar herramientas de auditoría, OpenSCAP, Trivy y Fail2ban? (s/n): " install_audit
if [[ "$install_audit" =~ ^[Ss]$ ]]; then
    # - auditd: Sistema de auditoría y registro de llamadas al sistema a nivel de kernel.
    # - audispd-plugins: Complementos de reenvío y plugins para el servicio auditd.
    # - fail2ban: Prevención de ataques de fuerza bruta (bloqueo automático de IPs).
    # - libopenscap33: Motor SCAP actualizado en Ubuntu 26.04 (reemplaza a libopenscap8).
    # - openscap-common: Archivos y esquemas base de OpenSCAP.
    # - lynis: Auditoría de seguridad y análisis heurístico de configuraciones.
    # - scap-security-guide: Guías de seguridad y perfiles de cumplimiento normativo (si está disponible).
    # - trivy: Escáner integral para detección de vulnerabilidades (CVEs), secretos y configuraciones.
    echo "🛡️ Instalando herramientas de auditoría y hardening..."
    apt install -y auditd audispd-plugins fail2ban libopenscap33 openscap-common lynis

    # Instala scap-security-guide solo si está disponible en los repositorios configurados
    if apt-cache show scap-security-guide > /dev/null 2>&1; then
        apt install -y scap-security-guide
    else
        echo "⚠️ 'scap-security-guide' no está disponible en los repositorios de Ubuntu 26.04; se omite sin detener el script."
    fi

    echo "📦 Configurando repositorio oficial de Trivy..."
    apt install -y wget gnupg
    install -m 0755 -d /usr/share/keyrings
    wget -qO - https://aquasecurity.github.io/trivy-repo/deb/public.key | gpg --dearmor --yes -o /usr/share/keyrings/trivy.gpg
    chmod a+r /usr/share/keyrings/trivy.gpg
    echo "deb [signed-by=/usr/share/keyrings/trivy.gpg] https://aquasecurity.github.io/trivy-repo/deb generic main" \
        > /etc/apt/sources.list.d/trivy.list

    apt update -y
    apt install -y trivy

    systemctl enable --now fail2ban
    systemctl enable --now auditd || true
    echo "✅ Herramientas de auditoría, OpenSCAP y Trivy instaladas correctamente."
else
    echo "⏭️ Omitiendo herramientas de auditoría."
fi


# ------------------------------------------------------------------------------
# HERRAMIENTAS DE HARDWARE Y DIAGNÓSTICO (Instalación por defecto - Orden Alfabético)
# ------------------------------------------------------------------------------
# - dmidecode: Extrae información del hardware del sistema desde la tabla DMI/SMBIOS.
# - iotop: Monitor de uso de E/S (I/O) de disco en tiempo real por proceso.
# - iproute2: Herramientas modernas de gestión de red.
# - lm-sensors: Monitorea temperaturas de la CPU, voltajes y ventiladores.
# - lshw: Muestra información detallada sobre la configuración de hardware.
# - pciutils: Listan dispositivos PCI conectados al sistema.
# - procps: Utilidades básicas del núcleo y gestión de procesos del sistema.
# - smartmontools: Monitorea el estado de salud de discos duros/SSD (S.M.A.R.T.).
# - usbutils: Listan dispositivos USB conectados al sistema.
# - util-linux: Utilidades básicas del sistema y particionado.
echo "🧪 Instalando herramientas de hardware y diagnóstico..."
apt install -y dmidecode iotop iproute2 lm-sensors lshw pciutils procps smartmontools usbutils util-linux


# ------------------------------------------------------------------------------
# SEGURIDAD Y CORTAFUEGOS (UFW)
# ------------------------------------------------------------------------------
# - ufw: Interfaz simplificada para gestionar el cortafuegos del sistema.
echo "🔥 Configurando UFW (SSH solamente)..."
apt install -y ufw
ufw allow OpenSSH
ufw --force enable


# ------------------------------------------------------------------------------
# MONITOREO Y RENDIMIENTO HISTÓRICO
# ------------------------------------------------------------------------------
# - sysstat: Recopila métricas históricas de rendimiento (CPU, I/O de disco, memoria).
echo "📊 Instalando herramientas de monitoreo..."
apt install -y sysstat
systemctl enable --now sysstat


echo "🧹 Limpiando el sistema..."
apt autoremove -y
apt clean

echo "✅ Configuración post-instalación completada. ¡Ubuntu 26.04 está listo!"
