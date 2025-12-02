# Este script automatiza la creación de un nuevo proyecto Laravel con Filament,
# incluyendo la instalación de gestores de paquetes y todas las dependencias de desarrollo.

# --- 1. Verificación y Elevación de Privilegios ---
if (-Not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Warning "Se requieren privilegios de Administrador para instalar software."
    Write-Host "Intentando re-lanzar el script como Administrador..." -ForegroundColor Yellow
    Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    exit
}

# --- 2. Instalación de Dependencias de Desarrollo ---
Write-Host "FASE 1: INSTALACIÓN DE DEPENDENCIAS DE DESARROLLO" -ForegroundColor Cyan

# Función para verificar si un comando existe
function Command-Exists {
    param ([string]$command)
    return (Get-Command $command -ErrorAction SilentlyContinue)
}

# --- Asegurar un Gestor de Paquetes ---
$packageManager = ""
if (Command-Exists "winget") {
    $packageManager = "winget"
    Write-Host "Gestor de paquetes 'winget' encontrado." -ForegroundColor Green
} elseif (Command-Exists "choco") {
    $packageManager = "choco"
    Write-Host "Gestor de paquetes 'Chocolatey' encontrado." -ForegroundColor Green
} else {
    Write-Host "No se encontró winget ni Chocolatey. Se procederá a instalar Chocolatey." -ForegroundColor Yellow
    try {
        Set-ExecutionPolicy Bypass -Scope Process -Force;
        [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072;
        iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
        $packageManager = "choco"
        Write-Host "Chocolatey instalado correctamente." -ForegroundColor Green
        # Refrescar el path para que 'choco' esté disponible.
        $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
    } catch {
        Write-Error "Falló la instalación de Chocolatey. Por favor, instálalo manualmente y vuelve a ejecutar el script."
        exit 1
    }
}

# --- Instalar Paquetes de Desarrollo ---
function Install-Package {
    param ([string]$Name, [string]$WingetId, [string]$ChocoId)

    if (Command-Exists $Name) {
        Write-Host "$Name ya está instalado." -ForegroundColor Green
        return
    }

    Write-Host "Instalando $Name usando $packageManager..." -ForegroundColor Yellow
    try {
        if ($packageManager -eq "winget") {
            winget install -e --id $WingetId --accept-source-agreements --accept-package-agreements
        } elseif ($packageManager -eq "choco") {
            choco install $ChocoId -y
        }
    } catch {
        Write-Error "Falló la instalación de $Name. Por favor, instálalo manualmente y vuelve a ejecutar el script."
        exit 1
    }
    Write-Host "$Name instalado correctamente." -ForegroundColor Green
}

# Instalar PHP
Install-Package "php" "PHP.PHP" "php"

# Instalar Node.js (LTS)
Install-Package "node" "OpenJS.NodeJS.LTS" "nodejs-lts"

# Refrescar las variables de entorno una vez más para asegurar que php y node están disponibles.
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")

# Instalar Composer
if (Command-Exists "composer") {
    Write-Host "Composer ya está instalado." -ForegroundColor Green
} else {
    Write-Host "Instalando Composer..." -ForegroundColor Yellow
    $installerPath = "$env:TEMP\composer-setup.php"
    Invoke-WebRequest -Uri 'https://getcomposer.org/installer' -OutFile $installerPath
    php $installerPath --install-dir="C:\ProgramData\ComposerSetup\bin" --filename=composer
    Remove-Item $installerPath

    $composerPath = "C:\ProgramData\ComposerSetup\bin"
    $currentPath = [Environment]::GetEnvironmentVariable("Path", "Machine")
    if ($currentPath -notlike "*$composerPath*") {
        [Environment]::SetEnvironmentVariable("Path", "$currentPath;$composerPath", "Machine")
    }
    $env:Path += ";$composerPath" # Añadir al path de la sesión actual
    Write-Host "Composer instalado." -ForegroundColor Green
}

# --- 3. Creación del Proyecto ---
Write-Host "`nFASE 2: CREACIÓN DEL PROYECTO LARAVEL Y FILAMENT" -ForegroundColor Cyan

$projectName = Read-Host -Prompt "Por favor, introduce el nombre para tu nuevo proyecto (ej. mi-proyecto-filament)"
if ([string]::IsNullOrWhiteSpace($projectName)) { Write-Host "El nombre del proyecto no puede estar vacío." -ForegroundColor Red; exit 1 }
if (Test-Path $projectName) { Write-Host "El directorio '$projectName' ya existe." -ForegroundColor Red; exit 1 }

Write-Host "Creando nuevo proyecto de Laravel '$projectName'. Esto puede tardar varios minutos..." -ForegroundColor Yellow
try {
    composer create-project laravel/laravel $projectName
    Set-Location $projectName

    Write-Host "Instalando Filament..." -ForegroundColor Yellow
    composer require filament/filament:^3.2 --with-all-dependencies
    php artisan filament:install --panels

    Write-Host "Configurando la base de datos SQLite..." -ForegroundColor Yellow
    Copy-Item .env.example .env
    (Get-Content .env) | ForEach-Object { $_ -replace 'DB_CONNECTION=mysql', 'DB_CONNECTION=sqlite' -replace 'DB_HOST=127.0.0.1', '# DB_HOST=127.0.0.1' -replace 'DB_PORT=3306', '# DB_PORT=3306' -replace 'DB_DATABASE=laravel', '# DB_DATABASE=laravel' -replace 'DB_USERNAME=root', '# DB_USERNAME=root' -replace 'DB_PASSWORD=', '# DB_PASSWORD=' } | Set-Content .env
    New-Item -ItemType File -Path "database/database.sqlite" -Force | Out-Null
    php artisan key:generate

    Write-Host "Ejecutando las migraciones..." -ForegroundColor Yellow
    php artisan migrate

    Write-Host "Creando usuario administrador..." -ForegroundColor Yellow
    $adminEmail = "admin@example.com"; $adminPassword = "password"
    $command = "App\Models\User::create(['name' => 'Admin', 'email' => '$adminEmail', 'password' => bcrypt('$adminPassword')])"
    php artisan tinker --execute=$command

    Write-Host "Instalando dependencias de NPM y construyendo assets..." -ForegroundColor Yellow
    npm install
    npm run build

    Write-Host "----------------------------------------------------" -ForegroundColor Green
    Write-Host "¡PROYECTO CREADO Y CONFIGURADO CON ÉXITO!" -ForegroundColor Green
    Write-Host "----------------------------------------------------"
    Write-Host "Directorio del proyecto: $(Get-Location)"
    Write-Host "Credenciales del administrador: Email: $adminEmail | Password: $adminPassword"
    Write-Host "Para iniciar, ejecuta: cd $projectName; php artisan serve" -ForegroundColor Cyan

} catch {
    Write-Host "Ha ocurrido un error durante la creación del proyecto: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
