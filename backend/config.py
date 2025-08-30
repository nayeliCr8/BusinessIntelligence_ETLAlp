# Configuración de la base de datos MySQL
db_config = {
    'host': 'localhost',
    'user': 'root',
    'password': 'root',
    'database': 'tienda_alpaca_dw',
    'port': 3307,
    'autocommit': True,
    'charset': 'utf8mb4'
}

# Configuración de la aplicación
app_config = {
    'DEBUG': True,
    'PORT': 5000,
    'HOST': '0.0.0.0'
}

# Extensiones permitidas
ALLOWED_EXTENSIONS = {'csv', 'xlsx', 'xls'}

# Límites de carga
UPLOAD_LIMITS = {
    'min_records': 10000,
    'batch_size': 500
}