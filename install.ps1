# Este script configura el entorno de desarrollo del proyecto.

# --- Verificación de Dependencias ---
Write-Host "Verificando dependencias requeridas..."

# Función para verificar si un comando existe
function Command-Exists {
    param ([string]$command)
    return (Get-Command $command -ErrorAction SilentlyContinue)
}

# Verificar PHP
if (-not (Command-Exists php)) {
    Write-Host "Error: PHP no está instalado. Por favor, instala PHP y vuelve a intentarlo."
    exit 1
}

# Verificar Composer
if (-not (Command-Exists composer)) {
    Write-Host "Error: Composer no está instalado. Por favor, instala Composer y vuelve a intentarlo."
    exit 1
}

# Verificar Node.js
if (-not (Command-Exists node)) {
    Write-Host "Error: Node.js no está instalado. Por favor, instala Node.js y vuelve a intentarlo."
    exit 1
}

# Verificar npm
if (-not (Command-Exists npm)) {
    Write-Host "Error: npm no está instalado. Por favor, instala npm y vuelve a intentarlo."
    exit 1
}

Write-Host "Todas las dependencias están satisfechas."

# --- Pasos de Instalación ---

# 1. Instalar dependencias de Composer
Write-Host "Instalando dependencias de Composer..."
composer install --no-interaction --prefer-dist --optimize-autoloader

# 2. Crear archivo .env
if (-not (Test-Path .env)) {
    Write-Host "Creando archivo .env..."
    Copy-Item .env.example .env
} else {
    Write-Host "El archivo .env ya existe."
}

# 3. Generar clave de la aplicación
Write-Host "Generando clave de la aplicación..."
php artisan key:generate

# 4. Crear archivo de la base de datos
if (-not (Test-Path database/database.sqlite)) {
    Write-Host "Creando archivo de la base de datos..."
    New-Item -ItemType File -Path database/database.sqlite | Out-Null
} else {
    Write-Host "El archivo de la base de datos ya existe."
}

# 5. Ejecutar migraciones de la base de datos
Write-Host "Ejecutando migraciones de la base de datos..."
php artisan migrate --force

# 6. Instalar dependencias de npm
Write-Host "Instalando dependencias de npm..."
npm install

# 7. Construir activos del frontend
Write-Host "Construyendo activos del frontend..."
npm run build

Write-Host "----------------------------------------"
Write-Host "¡La configuración del proyecto ha finalizado!"
Write-Host "Ahora puedes iniciar el servidor de desarrollo."
Write-Host "----------------------------------------"
