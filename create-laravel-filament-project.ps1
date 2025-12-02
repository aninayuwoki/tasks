# Este script automatiza la creación de un nuevo proyecto Laravel con Filament.

# --- Verificación de Dependencias ---
Write-Host "Verificando dependencias requeridas..." -ForegroundColor Yellow

# Función para verificar si un comando existe
function Command-Exists {
    param ([string]$command)
    return (Get-Command $command -ErrorAction SilentlyContinue)
}

# Verificar dependencias clave
$dependencies = "php", "composer", "node", "npm"
foreach ($dep in $dependencies) {
    if (-not (Command-Exists $dep)) {
        Write-Host "Error: El comando '$dep' no está instalado o no está en el PATH. Por favor, instala '$dep' y vuelve a intentarlo." -ForegroundColor Red
        exit 1
    }
}
Write-Host "Todas las dependencias están satisfechas." -ForegroundColor Green

# --- Creación del Proyecto ---

# 1. Pedir el nombre del proyecto
$projectName = Read-Host -Prompt "Por favor, introduce el nombre para tu nuevo proyecto (ej. mi-proyecto-filament)"
if ([string]::IsNullOrWhiteSpace($projectName)) {
    Write-Host "El nombre del proyecto no puede estar vacío." -ForegroundColor Red
    exit 1
}
if (Test-Path $projectName) {
    Write-Host "El directorio '$projectName' ya existe. Por favor, elige otro nombre." -ForegroundColor Red
    exit 1
}

Write-Host "Creando nuevo proyecto de Laravel '$projectName'. Esto puede tardar varios minutos..." -ForegroundColor Yellow
try {
    # 2. Crear proyecto de Laravel
    composer create-project laravel/laravel $projectName

    # 3. Moverse al directorio del proyecto
    Set-Location $projectName

    # 4. Instalar Filament
    Write-Host "Instalando Filament..." -ForegroundColor Yellow
    composer require filament/filament:^3.2 --with-all-dependencies

    # 5. Instalar el panel de Filament
    Write-Host "Configurando el panel de Filament..." -ForegroundColor Yellow
    php artisan filament:install --panels

    # 6. Configurar archivo .env para SQLite
    Write-Host "Configurando la base de datos SQLite..." -ForegroundColor Yellow
    Copy-Item .env.example .env
    (Get-Content .env) | ForEach-Object {
        $_ -replace 'DB_CONNECTION=mysql', 'DB_CONNECTION=sqlite' `
           -replace 'DB_HOST=127.0.0.1', '# DB_HOST=127.0.0.1' `
           -replace 'DB_PORT=3306', '# DB_PORT=3306' `
           -replace 'DB_DATABASE=laravel', '# DB_DATABASE=laravel' `
           -replace 'DB_USERNAME=root', '# DB_USERNAME=root' `
           -replace 'DB_PASSWORD=', '# DB_PASSWORD='
    } | Set-Content .env

    # Crear el archivo de la base de datos
    New-Item -ItemType File -Path "database/database.sqlite" | Out-Null

    # Generar la clave de la aplicación
    php artisan key:generate

    # 7. Ejecutar migraciones
    Write-Host "Ejecutando las migraciones de la base de datos..." -ForegroundColor Yellow
    php artisan migrate

    # 8. Crear usuario administrador
    Write-Host "Creando usuario administrador de Filament..." -ForegroundColor Yellow
    $adminEmail = "admin@example.com"
    $adminPassword = "password"
    $command = "App\Models\User::create(['name' => 'Admin', 'email' => '$adminEmail', 'password' => bcrypt('$adminPassword')])"
    php artisan tinker --execute=$command

    # 9. Instalar dependencias de NPM y construir
    Write-Host "Instalando dependencias de NPM y construyendo assets..." -ForegroundColor Yellow
    npm install
    npm run build

    # 10. Mensaje de éxito
    Write-Host "----------------------------------------------------" -ForegroundColor Green
    Write-Host "¡PROYECTO CREADO Y CONFIGURADO CON ÉXITO!" -ForegroundColor Green
    Write-Host "----------------------------------------------------" -ForegroundColor Green
    Write-Host "Directorio del proyecto: $(Get-Location)"
    Write-Host "Ya puedes empezar a trabajar en tu proyecto."
    Write-Host ""
    Write-Host "Credenciales del administrador de Filament:" -ForegroundColor Yellow
    Write-Host "Email:    $adminEmail"
    Write-Host "Password: $adminPassword"
    Write-Host ""
    Write-Host "Para iniciar el servidor, ejecuta los siguientes comandos:" -ForegroundColor Cyan
    Write-Host "cd $projectName"
    Write-Host "php artisan serve"

} catch {
    Write-Host "Ha ocurrido un error durante la instalación: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
