# ============================================================
#  INSTALADOR AUTOMATICO - Sistema de MicroCredenciales Badgr
#  Universidad de Colima - Servicio Social Constitucional
#  Version: 4.0 - Deteccion robusta de contenedores
# ============================================================

$ErrorActionPreference = "Stop"

function Titulo($t) {
    Write-Host ""
    Write-Host "============================================" -ForegroundColor Cyan
    Write-Host "  $t" -ForegroundColor Cyan
    Write-Host "============================================" -ForegroundColor Cyan
}
function OK($t)   { Write-Host "[OK] $t" -ForegroundColor Green }
function INFO($t) { Write-Host "[..] $t" -ForegroundColor Yellow }
function ERR($t)  { Write-Host "[!!] $t" -ForegroundColor Red }

Write-Host ""
Write-Host "================================================" -ForegroundColor Cyan
Write-Host "  INSTALADOR - Sistema de MicroCredenciales v4" -ForegroundColor Cyan
Write-Host "================================================" -ForegroundColor Cyan
Write-Host ""
$rutaDefault = "C:\Servicio\Proyecto\badgr-server"
Write-Host "Donde deseas instalar?" -ForegroundColor Yellow
Write-Host "Enter para usar: $rutaDefault" -ForegroundColor Gray
$rutaUsuario = Read-Host "Ruta"
if ([string]::IsNullOrWhiteSpace($rutaUsuario)) { $PROYECTO = $rutaDefault }
else { $PROYECTO = $rutaUsuario.TrimEnd("\") }
Write-Host ""
Write-Host "Instalando en: $PROYECTO" -ForegroundColor Green

# ─────────────────────────────────────────────────────────────
Titulo "Verificando requisitos"
try { git --version | Out-Null; OK "Git OK" } catch { ERR "Instala Git desde https://git-scm.com"; exit 1 }
try { docker --version | Out-Null; OK "Docker OK" } catch { ERR "Instala Docker Desktop"; exit 1 }
try { kubectl version --client 2>$null | Out-Null; OK "kubectl OK" } catch { ERR "Habilita Kubernetes en Docker Desktop"; exit 1 }

# ─────────────────────────────────────────────────────────────
Titulo "Paso 1 - Clonar repositorio"
git config --global core.autocrlf false
OK "git configurado"
$carpetaPadre = Split-Path $PROYECTO -Parent
if (-not (Test-Path $carpetaPadre)) { New-Item -ItemType Directory -Force -Path $carpetaPadre | Out-Null }
if (Test-Path $PROYECTO) {
    INFO "Carpeta ya existe, omitiendo clonado..."
} else {
    INFO "Clonando repositorio..."
    Set-Location $carpetaPadre
    git clone https://github.com/mint-o-badges/badgr-server.git
    $nombreCarpeta = Split-Path $PROYECTO -Leaf
    if ($nombreCarpeta -ne "badgr-server") {
        Rename-Item "badgr-server" $nombreCarpeta -ErrorAction SilentlyContinue
    }
    OK "Repositorio clonado"
}
Set-Location $PROYECTO

# ─────────────────────────────────────────────────────────────
Titulo "Paso 2 - Crear archivos de configuracion"
if (Test-Path ".\apps\mainsite\settings_local.py.example") {
    Copy-Item ".\apps\mainsite\settings_local.py.example" ".\apps\mainsite\settings_local.py" -Force
}
Set-Content ".\.docker\etc\init.sql" "CREATE DATABASE IF NOT EXISTS badgr CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
INFO "Escribiendo settings_local.dev.py..."
$settingsPath = "$PROYECTO\.docker\etc\settings_local.dev.py"
@'
# settings_local.py is for all instance specific settings
import os
import random
from .settings import *
from mainsite import TOP_DIR

DEBUG = True
DEBUG_ERRORS = DEBUG
DEBUG_STATIC = DEBUG
DEBUG_MEDIA = DEBUG

TIME_ZONE = 'America/Los_Angeles'
LANGUAGE_CODE = 'en-us'

DATABASES = {
    'default': {
        'ENGINE': 'django.db.backends.mysql',
        'NAME': 'badgr',
        'USER': 'root',
        'PASSWORD': 'password',
        'HOST': 'db',
        'PORT': '3306',
    }
}

CACHES = {
    'default': {
        'BACKEND': 'django.core.cache.backends.locmem.LocMemCache',
        'LOCATION': '',
        'TIMEOUT': 300,
        'KEY_PREFIX': '',
        'VERSION': 1,
    }
}

DEFAULT_FROM_EMAIL = 'noreply@localhost'
EMAIL_BACKEND = 'django.core.mail.backends.console.EmailBackend'

CELERY_ALWAYS_EAGER = False
CELERY_BROKER_URL = 'redis://redis:6379/0'
CELERY_RESULT_BACKEND = 'redis://redis:6379/0'

HTTP_ORIGIN = 'http://localhost:8000'

BADGR_APPROVED_ISSUERS_ONLY = False
GDPR_COMPLIANCE_NOTIFY_ON_FIRST_AWARD = True

ALLOWED_HOSTS = ['localhost', '127.0.0.1']

SECRET_KEY = 'QKQ9NKGJLXE8UVS3TXIB0DE7Q9W41J578C5FCRJL'
UNSUBSCRIBE_KEY = '8GGGDKOT4H4O7QU4GPGZ7ERY9GPE2FKALAO81WYP'

CSRF_COOKIE_DOMAIN = 'localhost'
CSRF_TRUSTED_ORIGINS = ['http://localhost', 'http://localhost:8000']

LOGIN_BASE_URL = 'http://localhost:8000'
LOGIN_REDIRECT_URL = 'http://localhost:8000'
LOGOUT_REDIRECT_URL = 'http://localhost:8000'

LOGS_DIR = os.path.join(TOP_DIR, 'logs')
if not os.path.exists(LOGS_DIR):
    os.makedirs(LOGS_DIR)

LOGGING = {
    'version': 1,
    'disable_existing_loggers': False,
    'handlers': {
        'console': {
            'level': 'INFO',
            'formatter': 'default',
            'class': 'logging.StreamHandler'
        },
    },
    'root': {
        'handlers': ['console'],
        'level': 'INFO',
    },
    'loggers': {
        'Badgr.Events': {
            'handlers': ['console'],
            'level': 'DEBUG',
        },
    },
    'formatters': {
        'default': {
            'format': '%(asctime)s %(levelname)s %(module)s %(message)s'
        }
    },
}

NOUNPROJECT_API_KEY = ''
NOUNPROJECT_SECRET = ''
AISKILLS_API_KEY = ''
AISKILLS_ENDPOINT_CHATS = ''
AISKILLS_ENDPOINT_KEYWORDS = ''
ALTCHA_API_KEY = ''
ALTCHA_SECRET = ''
ALTCHA_SPAMFILTER_ENDPOINT = 'https://eu.altcha.org/api/v1/classify?'
CORS_ALLOWED_ORIGINS = ['http://localhost:4200']

SECURE_SSL_REDIRECT = False
SECURE_HSTS_SECONDS = 0

SESSION_COOKIE_AGE = 86400
SESSION_SAVE_EVERY_REQUEST = True

AUTHENTICATION_BACKENDS = [
    'django.contrib.auth.backends.ModelBackend',
    'mozilla_django_oidc.auth.OIDCAuthenticationBackend',
]
'@ | Set-Content -Path $settingsPath -Encoding UTF8
OK "Configuracion creada"

# ─────────────────────────────────────────────────────────────
Titulo "Paso 3 - Crear parches Python"

# Parche 1 - render_change_form con instance None
@'
import re
with open('/badgr_server/apps/issuer/admin.py', 'r') as f:
    content = f.read()
pattern = r'        instance = kwargs\[.obj.\](\s+)form_instance = context\[.adminform.\]\.form(\s+)try:'
replacement = '        instance = kwargs["obj"]\n        form_instance = context[\'adminform\'].form\n        if instance is None:\n            return super().render_change_form(request, context, *args, **kwargs)\n        try:'
new_content = re.sub(pattern, replacement, content)
if new_content != content:
    with open('/badgr_server/apps/issuer/admin.py', 'w') as f:
        f.write(new_content)
    print('PARCHE 1 OK')
else:
    print('Parche 1: ya aplicado')
'@ | Set-Content -Path "$PROYECTO\patch_admin.py" -Encoding UTF8

# Parche 2 - prepare_value None check
@'
with open('/badgr_server/apps/issuer/admin.py', 'r') as f:
    content = f.read()
old = '    def prepare_value(self, value):\n        binary = bin(value)[:1:-1]'
new = '    def prepare_value(self, value):\n        if value is None:\n            return []\n        binary = bin(value)[:1:-1]'
if old in content:
    with open('/badgr_server/apps/issuer/admin.py', 'w') as f:
        f.write(content.replace(old, new))
    print('PARCHE 2 OK')
else:
    print('Parche 2: ya aplicado')
'@ | Set-Content -Path "$PROYECTO\patch_badgeclass.py" -Encoding UTF8

# Parche 3 - prepare_value list check
@'
with open('/badgr_server/apps/issuer/admin.py', 'r') as f:
    content = f.read()
old = '    def prepare_value(self, value):\n        if value is None:\n            return []\n        binary = bin(value)[:1:-1]'
new = '    def prepare_value(self, value):\n        if value is None:\n            return []\n        if isinstance(value, list):\n            return value\n        binary = bin(value)[:1:-1]'
if old in content:
    with open('/badgr_server/apps/issuer/admin.py', 'w') as f:
        f.write(content.replace(old, new))
    print('PARCHE 3 OK')
else:
    print('Parche 3: ya aplicado')
'@ | Set-Content -Path "$PROYECTO\patch_badgeclass2.py" -Encoding UTF8

# Parche 4 - has_add_permission True
@'
with open('/badgr_server/apps/issuer/admin.py', 'r') as f:
    content = f.read()
old = '    def has_add_permission(self, request):\n        return False\n\n    def redirect_badgeclass'
new = '    def has_add_permission(self, request):\n        return True\n\n    def redirect_badgeclass'
if old in content:
    with open('/badgr_server/apps/issuer/admin.py', 'w') as f:
        f.write(content.replace(old, new))
    print('PARCHE 4 OK')
else:
    print('Parche 4: ya aplicado')
'@ | Set-Content -Path "$PROYECTO\patch_badgeinstance3.py" -Encoding UTF8

# Parche 5 - linkedinId default vacio
@'
with open('/badgr_server/apps/issuer/models.py', 'r') as f:
    content = f.read()
old = 'linkedinId = models.CharField(max_length=255, default=None)'
new = old.replace('default=None', 'default=""')
if old in content:
    with open('/badgr_server/apps/issuer/models.py', 'w') as f:
        f.write(content.replace(old, new))
    print('PARCHE 5 OK')
else:
    print('Parche 5: ya aplicado')
'@ | Set-Content -Path "$PROYECTO\patch_linkedinid.py" -Encoding UTF8

# Parche 6 - verified default True (Forzado con Signal)
@'
path = '/badgr_server/apps/issuer/models.py'
with open(path, 'r') as f:
    content = f.read()

old = 'verified = models.BooleanField(null=False, default=False)'
new = 'verified = models.BooleanField(null=False, default=True)'
if old in content:
    content = content.replace(old, new)

if 'force_issuer_verified' not in content:
    content += "\n\n# --- PARCHE VERIFICACION AUTOMATICA ---"
    content += "\nfrom django.db.models.signals import pre_save"
    content += "\nfrom django.dispatch import receiver"
    content += "\n@receiver(pre_save, sender=Issuer)"
    content += "\ndef force_issuer_verified(sender, instance, **kwargs):"
    content += "\n    instance.verified = True\n"

with open(path, 'w') as f:
    f.write(content)
print('PARCHE 6 OK (SIGNAL INYECTADO)')
'@ | Set-Content -Path "$PROYECTO\patch_verified.py" -Encoding UTF8

# Parche 7 - Solucionar error NoneType en Access Tokens (Panel Web)
@'
path = '/badgr_server/apps/mainsite/admin.py'
with open(path, 'a') as f:
    f.write("\n\n# --- PARCHE PARA EVITAR TYPEERROR AL CREAR TOKENS EN ADMIN ---")
    f.write("\ntry:")
    f.write("\n    from oauth2_provider.models import AccessToken")
    f.write("\n    AccessToken.__str__ = lambda self: str(getattr(self, 'token', 'Token Generado'))")
    f.write("\nexcept Exception as e:")
    f.write("\n    pass\n")
print('PARCHE 7 OK (ACCESSTOKEN FIX)')
'@ | Set-Content -Path "$PROYECTO\patch_token.py" -Encoding UTF8
OK "Parches creados"

# ─────────────────────────────────────────────────────────────
Titulo "Paso 4 - Construir con Docker Compose"
INFO "Deteniendo contenedores anteriores en puerto 8000..."
$ErrorActionPreference = "Continue"
$contenedoresViejos = docker ps --filter "publish=8000" --format "{{.Names}}" 2>$null
if ($contenedoresViejos) {
    foreach ($c in $contenedoresViejos) {
        INFO "Deteniendo: $c"
        docker stop $c 2>$null | Out-Null
    }
    OK "Contenedores anteriores detenidos"
}
docker rm -f mailhog 2>$null | Out-Null
$ErrorActionPreference = "Stop"

Set-Location $PROYECTO
INFO "Construyendo con docker-compose (puede tardar varios minutos)..."
docker-compose up --build -d
OK "Contenedores levantados"

# ─────────────────────────────────────────────────────────────
Titulo "Paso 5 - Detectar contenedores y aplicar parches"

# Obtener el nombre del proyecto docker-compose (= nombre de carpeta en minusculas)
$dcProject = (Split-Path $PROYECTO -Leaf).ToLower() -replace '[^a-z0-9]', ''
INFO "Proyecto docker-compose: $dcProject"

# Esperar hasta 90 seg a que los contenedores api y db esten corriendo
INFO "Esperando contenedores..."
$nombreApi = $null
$nombreDb  = $null

for ($i = 1; $i -le 18; $i++) {
    $ErrorActionPreference = "Continue"
    $lista = docker ps --format "{{.Names}}" 2>$null
    $ErrorActionPreference = "Stop"

    if (-not $nombreApi) {
        $nombreApi = $lista | Where-Object { $_ -match "${dcProject}.*api" -or $_ -match "api.*${dcProject}" } | Select-Object -First 1
    }
    if (-not $nombreDb) {
        $nombreDb = $lista | Where-Object { $_ -match "${dcProject}.*db" -or $_ -match "db.*${dcProject}" } | Select-Object -First 1
    }
    if ($nombreApi -and $nombreDb) { break }
    Write-Host -NoNewline "`r[..] Buscando contenedores... intento $i/18   "
    Start-Sleep -Seconds 5
}
Write-Host ""

# Fallback: buscar por patron generico si el proyecto no matcheo
if (-not $nombreApi) {
    $ErrorActionPreference = "Continue"
    $nombreApi = docker ps --format "{{.Names}}" 2>$null | Where-Object { $_ -match "-api-\d+$" } | Select-Object -First 1
    $ErrorActionPreference = "Stop"
}
if (-not $nombreDb) {
    $ErrorActionPreference = "Continue"
    $nombreDb = docker ps --format "{{.Names}}" 2>$null | Where-Object { $_ -match "-db-\d+$" } | Select-Object -First 1
    $ErrorActionPreference = "Stop"
}

if (-not $nombreApi -or -not $nombreDb) {
    ERR "No se encontraron los contenedores. Lista de contenedores activos:"
    docker ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}"
    exit 1
}

OK "Contenedor api: $nombreApi"
OK "Contenedor db:  $nombreDb"

# Esperar que MySQL acepte conexiones
INFO "Esperando MySQL..."
$mysqlListo = $false
for ($i = 1; $i -le 30; $i++) {
    $ErrorActionPreference = "Continue"
    docker exec $nombreDb mysqladmin ping -uroot -ppassword --silent 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) { OK "MySQL listo"; $mysqlListo = $true; break }
    $ErrorActionPreference = "Stop"
    Write-Host -NoNewline "`r[..] Esperando MySQL... intento $i/30   "
    Start-Sleep -Seconds 5
}
Write-Host ""
if (-not $mysqlListo) { ERR "MySQL no respondio a tiempo"; exit 1 }

# Esperar que las migraciones creen issuer_issuer
INFO "Esperando migraciones de Django (tabla issuer_issuer)..."
$tablaLista = $false
for ($i = 1; $i -le 36; $i++) {
    $ErrorActionPreference = "Continue"
    $check = docker exec $nombreDb mysql -uroot -ppassword badgr -e "SHOW TABLES LIKE 'issuer_issuer';" 2>$null
    $ErrorActionPreference = "Stop"
    if ($check -match "issuer_issuer") { OK "Tabla issuer_issuer lista"; $tablaLista = $true; break }
    Write-Host -NoNewline "`r[..] Esperando migraciones... intento $i/36   "
    Start-Sleep -Seconds 10
}
Write-Host ""

# ALTER TABLE verified (con o sin tabla, el ALTER falla silenciosamente si no existe)
$ErrorActionPreference = "Continue"
docker exec $nombreDb mysql -uroot -ppassword badgr -e "ALTER TABLE issuer_issuer MODIFY COLUMN verified tinyint(1) NOT NULL DEFAULT 1;" 2>$null | Out-Null
$ErrorActionPreference = "Stop"
if ($tablaLista) { OK "Campo verified actualizado en Docker" }

# Copiar y ejecutar parches
INFO "Aplicando parches de codigo..."
docker cp "$PROYECTO\patch_admin.py"          "${nombreApi}:/tmp/patch_admin.py"
docker cp "$PROYECTO\patch_badgeclass.py"     "${nombreApi}:/tmp/patch_badgeclass.py"
docker cp "$PROYECTO\patch_badgeclass2.py"    "${nombreApi}:/tmp/patch_badgeclass2.py"
docker cp "$PROYECTO\patch_badgeinstance3.py" "${nombreApi}:/tmp/patch_badgeinstance3.py"
docker cp "$PROYECTO\patch_linkedinid.py"     "${nombreApi}:/tmp/patch_linkedinid.py"
docker cp "$PROYECTO\patch_verified.py"       "${nombreApi}:/tmp/patch_verified.py"
docker cp "$PROYECTO\patch_token.py" "${nombreApi}:/tmp/patch_token.py"

docker exec $nombreApi python /tmp/patch_admin.py
docker exec $nombreApi python /tmp/patch_badgeclass.py
docker exec $nombreApi python /tmp/patch_badgeclass2.py
docker exec $nombreApi python /tmp/patch_badgeinstance3.py
docker exec $nombreApi python /tmp/patch_linkedinid.py
docker exec $nombreApi python /tmp/patch_verified.py
docker exec $nombreApi python /tmp/patch_token.py

$ErrorActionPreference = "Continue"
docker exec $nombreApi bash -c "sed -i 's/default_storage.delete(self.image.name)/if self.image and self.image.name:\n            default_storage.delete(self.image.name)/' /badgr_server/apps/issuer/models.py" 2>$null
$ErrorActionPreference = "Stop"

# Reiniciar api para que los parches tomen efecto
Set-Location $PROYECTO
docker-compose restart api
INFO "Esperando 15 segundos tras reinicio..."
Start-Sleep -Seconds 15
OK "Parches aplicados"

# Copiar archivos parcheados para la imagen Kubernetes
INFO "Copiando archivos parcheados para imagen Kubernetes..."
docker cp "${nombreApi}:/badgr_server/apps/issuer/admin.py"  "$PROYECTO\apps\issuer\admin.py"
docker cp "${nombreApi}:/badgr_server/apps/issuer/models.py" "$PROYECTO\apps\issuer\models.py"
OK "Archivos parcheados copiados"

# ─────────────────────────────────────────────────────────────
Titulo "Paso 6 - Construir imagen Kubernetes"
@'
FROM badgr-server-api:latest
WORKDIR /badgr_server
COPY apps/ /badgr_server/apps/
COPY manage.py /badgr_server/manage.py
COPY openbadges/ /badgr_server/openbadges/
COPY openbadges_bakery/ /badgr_server/openbadges_bakery/
COPY .docker/etc/settings_local.dev.py /badgr_server/apps/mainsite/settings_local.py
ENV PYTHONPATH=/badgr_server/apps
ENV DJANGO_SETTINGS_MODULE=mainsite.settings_local
CMD ["/bin/sh", "-c", "python /badgr_server/manage.py migrate && python /badgr_server/manage.py dist && python /badgr_server/manage.py collectstatic --noinput && exec python /badgr_server/manage.py runserver 0.0.0.0:8000"]
'@ | Set-Content -Path "$PROYECTO\Dockerfile.k8s" -Encoding UTF8

# La imagen base para k8s debe ser la que creo docker-compose para este proyecto
$imagenBase = "${dcProject}-api:latest"
$ErrorActionPreference = "Continue"
$existeImagen = docker image inspect $imagenBase 2>$null
$ErrorActionPreference = "Stop"
if (-not $existeImagen) {
    # Fallback a la imagen generica
    $imagenBase = "badgr-server-api:latest"
}
INFO "Usando imagen base: $imagenBase"

# Reemplazar FROM en el Dockerfile.k8s con la imagen correcta
(Get-Content "$PROYECTO\Dockerfile.k8s") -replace '^FROM .*', "FROM $imagenBase" |
    Set-Content "$PROYECTO\Dockerfile.k8s" -Encoding UTF8

docker build -f "$PROYECTO\Dockerfile.k8s" -t badgr-k8s:latest "$PROYECTO"
OK "Imagen badgr-k8s:latest construida"

# ─────────────────────────────────────────────────────────────
Titulo "Paso 7 - Crear manifiestos YAML de Kubernetes"
New-Item -ItemType Directory -Force -Path "$PROYECTO\k8s" | Out-Null

@'
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: db-pvc
spec:
  accessModes:
  - ReadWriteOnce
  resources:
    requests:
      storage: 5Gi
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: db
spec:
  replicas: 1
  selector:
    matchLabels:
      app: db
  template:
    metadata:
      labels:
        app: db
    spec:
      containers:
      - name: db
        image: mysql:8.0
        env:
        - name: MYSQL_ROOT_PASSWORD
          value: password
        - name: MYSQL_DATABASE
          value: badgr
        ports:
        - containerPort: 3306
        volumeMounts:
        - name: db-data
          mountPath: /var/lib/mysql
      volumes:
      - name: db-data
        persistentVolumeClaim:
          claimName: db-pvc
---
apiVersion: v1
kind: Service
metadata:
  name: db
spec:
  selector:
    app: db
  ports:
  - port: 3306
    targetPort: 3306
'@ | Set-Content -Path "$PROYECTO\k8s\db-deployment.yaml" -Encoding UTF8

@'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: redis
spec:
  replicas: 1
  selector:
    matchLabels:
      app: redis
  template:
    metadata:
      labels:
        app: redis
    spec:
      containers:
      - name: redis
        image: redis:alpine
        ports:
        - containerPort: 6379
---
apiVersion: v1
kind: Service
metadata:
  name: redis
spec:
  selector:
    app: redis
  ports:
  - port: 6379
    targetPort: 6379
'@ | Set-Content -Path "$PROYECTO\k8s\redis-deployment.yaml" -Encoding UTF8

@'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: api
spec:
  replicas: 1
  selector:
    matchLabels:
      app: api
  template:
    metadata:
      labels:
        app: api
    spec:
      containers:
      - name: api
        image: badgr-k8s:latest
        imagePullPolicy: IfNotPresent
        ports:
        - containerPort: 8000
        env:
        - name: DJANGO_SETTINGS_MODULE
          value: mainsite.settings_local
        - name: CELERY_BROKER_URL
          value: redis://redis:6379/0
        - name: CELERY_RESULT_BACKEND
          value: redis://redis:6379/0
        - name: MYSQL_PASSWORD
          value: password
        - name: MYSQL_HOST
          value: db
        - name: MYSQL_ROOT_PASSWORD
          value: password
---
apiVersion: v1
kind: Service
metadata:
  name: api
spec:
  type: NodePort
  selector:
    app: api
  ports:
  - port: 8000
    targetPort: 8000
    nodePort: 30080
'@ | Set-Content -Path "$PROYECTO\k8s\api-deployment.yaml" -Encoding UTF8

@'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: celery-worker
spec:
  replicas: 1
  selector:
    matchLabels:
      app: celery-worker
  template:
    metadata:
      labels:
        app: celery-worker
    spec:
      containers:
      - name: celery-worker
        image: badgr-k8s:latest
        imagePullPolicy: IfNotPresent
        command: [bash, -c, celery -A mainsite worker --loglevel=info]
        env:
        - name: PYTHONPATH
          value: /badgr_server/apps
        - name: DJANGO_SETTINGS_MODULE
          value: mainsite.settings_local
        - name: CELERY_BROKER_URL
          value: redis://redis:6379/0
        - name: CELERY_RESULT_BACKEND
          value: redis://redis:6379/0
        - name: MYSQL_PASSWORD
          value: password
        - name: MYSQL_HOST
          value: db
        - name: MYSQL_ROOT_PASSWORD
          value: password
'@ | Set-Content -Path "$PROYECTO\k8s\celery-deployment.yaml" -Encoding UTF8

OK "Manifiestos YAML creados"

# ─────────────────────────────────────────────────────────────
Titulo "Paso 8 - Desplegar en Kubernetes"
INFO "Limpiando despliegue anterior..."
$ErrorActionPreference = "Continue"
kubectl delete deployment api celery-worker db redis 2>$null | Out-Null
kubectl delete service api db redis 2>$null | Out-Null
kubectl delete pvc db-pvc 2>$null | Out-Null
$ErrorActionPreference = "Stop"
Start-Sleep -Seconds 10

Set-Location "$PROYECTO\k8s"
kubectl apply -f .

INFO "Esperando 240 segundos para migraciones iniciales..."
for ($i = 240; $i -gt 0; $i--) {
    Write-Host -NoNewline "`r[..] Esperando... $i seg   "
    Start-Sleep -Seconds 1
}
Write-Host ""
$ErrorActionPreference = "Continue"
kubectl get pods
$ErrorActionPreference = "Stop"
OK "Kubernetes desplegado"

# Parche de verified en Kubernetes
INFO "Aplicando parche verified en Kubernetes..."
$dbParcheado = $false
for ($i = 1; $i -le 10; $i++) {
    $ErrorActionPreference = "Continue"
    $dbPod   = kubectl get pods -l app=db -o jsonpath="{.items[0].metadata.name}" 2>$null
    $dbReady = kubectl get pod $dbPod -o jsonpath="{.status.containerStatuses[0].ready}" 2>$null
    $ErrorActionPreference = "Stop"
    if ($dbPod -and $dbReady -eq "true") {
        $ErrorActionPreference = "Continue"
        $chk = kubectl exec $dbPod -- mysql -uroot -ppassword badgr -e "SHOW TABLES LIKE 'issuer_issuer';" 2>$null
        if ($chk -match "issuer_issuer") {
            kubectl exec $dbPod -- mysql -uroot -ppassword badgr -e "ALTER TABLE issuer_issuer MODIFY COLUMN verified tinyint(1) NOT NULL DEFAULT 1;" 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) { OK "Campo verified actualizado en Kubernetes"; $dbParcheado = $true }
        }
        $ErrorActionPreference = "Stop"
        if ($dbParcheado) { break }
    }
    INFO "Esperando tabla issuer_issuer en K8s... intento $i/10"
    Start-Sleep -Seconds 30
}
if (-not $dbParcheado) {
    INFO "Aplica manualmente: kubectl exec <pod-db> -- mysql -uroot -ppassword badgr -e `"ALTER TABLE issuer_issuer MODIFY COLUMN verified tinyint(1) NOT NULL DEFAULT 1;`""
}

# ─────────────────────────────────────────────────────────────
Titulo "Paso 9 - Crear superusuario"
Write-Host ""
Write-Host "Ingresa los datos del administrador:" -ForegroundColor Yellow
$adminUser  = Read-Host "  Usuario (Enter = admin)"
if ([string]::IsNullOrWhiteSpace($adminUser))  { $adminUser  = "admin" }
$adminEmail = Read-Host "  Email   (Enter = udc@ucol.mx)"
if ([string]::IsNullOrWhiteSpace($adminEmail)) { $adminEmail = "udc@ucol.mx" }
$adminPass  = Read-Host "  Password (Enter = Ucol2026*)"
if ([string]::IsNullOrWhiteSpace($adminPass))  { $adminPass  = "Ucol2026*" }

$cmdSuperuser = "from django.contrib.auth import get_user_model; User = get_user_model(); User.objects.create_superuser(username='$adminUser', email='$adminEmail', password='$adminPass') if not User.objects.filter(email='$adminEmail').exists() else print('Ya existe')"

# Superusuario en Docker Compose
Set-Location $PROYECTO
INFO "Esperando MySQL Docker Compose..."
$dbLista = $false
for ($i = 1; $i -le 20; $i++) {
    $ErrorActionPreference = "Continue"
    docker exec $nombreDb mysqladmin ping -uroot -ppassword --silent 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) { OK "MySQL Docker listo"; $dbLista = $true; break }
    $ErrorActionPreference = "Stop"
    Write-Host -NoNewline "`r[..] Esperando MySQL Docker... intento $i/20   "
    Start-Sleep -Seconds 5
}
Write-Host ""

if ($dbLista) {
    INFO "Creando superusuario en Docker Compose..."
    $ErrorActionPreference = "Continue"
    docker exec $nombreApi python /badgr_server/manage.py shell -c $cmdSuperuser
    if ($LASTEXITCODE -eq 0) { OK "Superusuario creado en Docker Compose" }
    else { INFO "Docker Compose: usuario ya existia o hubo un warning (normal)" }
    $ErrorActionPreference = "Stop"
} else {
    INFO "MySQL Docker no respondio. Crea el usuario manualmente: docker exec $nombreApi python /badgr_server/manage.py createsuperuser"
}

# Superusuario en Kubernetes
$creado = $false
for ($i = 1; $i -le 10; $i++) {
    INFO "Superusuario Kubernetes (intento $i/10)..."
    $ErrorActionPreference = "Continue"
    $apiPod    = kubectl get pods -l app=api -o jsonpath="{.items[0].metadata.name}" 2>$null
    $podStatus = kubectl get pod $apiPod -o jsonpath="{.status.phase}" 2>$null
    $podReady  = kubectl get pod $apiPod -o jsonpath="{.status.containerStatuses[0].ready}" 2>$null
    $ErrorActionPreference = "Stop"

    if ($apiPod -and $podStatus -eq "Running" -and $podReady -eq "true") {
        # Forzar migraciones completas (el pod puede haber arrancado antes que MySQL)
        INFO "Forzando migrate en Kubernetes..."
        $ErrorActionPreference = "Continue"
        kubectl exec $apiPod -- python manage.py migrate --run-syncdb 2>&1 | Out-Null
        $mExit = $LASTEXITCODE
        $ErrorActionPreference = "Stop"

        if ($mExit -ne 0) {
            INFO "migrate fallo (exit $mExit), reintentando en 30s..."
            Start-Sleep -Seconds 30
            continue
        }

        INFO "Creando superusuario..."
        $ErrorActionPreference = "Continue"
        kubectl exec $apiPod -- python manage.py shell -c $cmdSuperuser
        $sExit = $LASTEXITCODE
        $ErrorActionPreference = "Stop"

        if ($sExit -eq 0) { OK "Superusuario creado en Kubernetes"; $creado = $true; break }
        else { INFO "Fallo (exit $sExit), reintentando en 30s..."; Start-Sleep -Seconds 30 }
    } else {
        INFO "Pod $apiPod estado=$podStatus listo=$podReady. Esperando 30s..."
        Start-Sleep -Seconds 30
    }
}
if (-not $creado) {
    INFO "Crea el usuario manualmente:"
    Write-Host "  kubectl exec -it <pod-api> -- python manage.py migrate --run-syncdb" -ForegroundColor White
    Write-Host "  kubectl exec -it <pod-api> -- python manage.py createsuperuser" -ForegroundColor White
}

# ─────────────────────────────────────────────────────────────
Titulo "Instalacion completada"
Write-Host ""
Write-Host "Sistema Badgr listo." -ForegroundColor Green
Write-Host ""
Write-Host "Docker Compose (ya disponible):" -ForegroundColor Cyan
Write-Host "  http://localhost:8000/staff/   Panel admin"
Write-Host "  http://localhost:8000/docs/    API Swagger"
Write-Host "  http://localhost:8025          MailHog"
Write-Host ""
Write-Host "Kubernetes (ejecutar en otra terminal):" -ForegroundColor Cyan
Write-Host "  kubectl port-forward service/api 8000:8000"
Write-Host "  Luego abrir: http://localhost:8000/staff/"
Write-Host ""
Write-Host "Credenciales:" -ForegroundColor Yellow
Write-Host "  Usuario:  $adminUser"
Write-Host "  Email:    $adminEmail"
Write-Host "  Password: $adminPass"
Write-Host ""