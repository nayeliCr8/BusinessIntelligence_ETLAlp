from flask import Flask, request, jsonify
from flask_cors import CORS
import pandas as pd
import mysql.connector
from datetime import datetime
import os

app = Flask(__name__)
CORS(app)

# Configuración de la base de datos
db_config = {
    'host': 'localhost',
    'user': 'root',
    'password': 'root',  
    'database': 'tienda_alpaca_dw',
    'port': 3307
}

@app.route('/api/upload', methods=['POST'])
def upload_file():
    try:
        if 'file' not in request.files:
            return jsonify({'error': 'No se proporcionó archivo'}), 400
        
        file = request.files['file']
        tabla_destino = request.form.get('tabla')
        
        if file.filename == '':
            return jsonify({'error': 'No se seleccionó archivo'}), 400
        
        if not tabla_destino:
            return jsonify({'error': 'Debe especificar la tabla destino'}), 400
        
        # Leer el archivo
        if file.filename.endswith('.csv'):
            df = pd.read_csv(file)
        elif file.filename.endswith('.xlsx') or file.filename.endswith('.xls'):
            df = pd.read_excel(file)
        else:
            return jsonify({'error': 'Formato no soportado'}), 400
        
        # Validar mínimo 10,000 registros
        if len(df) < 10000:
            return jsonify({'error': f'Se requieren 10,000 registros. Tienes: {len(df)}'}), 400
        
        # Procesar según tabla destino
        if tabla_destino == 'clientes':
            tabla = 'dim_clientes'
            columnas = ['nombre_completo', 'email', 'telefono', 'departamento', 
                       'provincia', 'distrito', 'tipo_cliente', 'fecha_registro', 'estado_cliente']
        elif tabla_destino == 'productos':
            tabla = 'dim_productos'
            columnas = ['nombre_producto', 'categoria', 'tipo_alpaca', 'color', 'talla',
                       'precio_unitario', 'costo_produccion', 'proveedor', 'fecha_creacion', 'estado_producto']
        elif tabla_destino == 'ventas':
            tabla = 'fact_ventas'
            columnas = ['id_cliente', 'id_producto', 'id_fecha', 'id_empleado', 'numero_factura',
                       'cantidad_vendida', 'precio_venta_unitario', 'descuento_aplicado', 'impuesto_igv',
                       'total_venta', 'costo_total', 'utilidad_bruta', 'metodo_pago', 'canal_venta']
        else:
            return jsonify({'error': 'Tabla no válida'}), 400
        
        # Insertar datos
        connection = mysql.connector.connect(**db_config)
        cursor = connection.cursor()
        
        placeholders = ', '.join(['%s'] * len(columnas))
        columns_str = ', '.join(columnas)
        query = f"INSERT INTO {tabla} ({columns_str}) VALUES ({placeholders})"
        
        # Insertar en lotes
        batch_size = 500
        registros_procesados = 0
        
        for i in range(0, len(df), batch_size):
            batch = df[i:i+batch_size]
            datos = [tuple(row) for row in batch[columnas].values]
            cursor.executemany(query, datos)
            registros_procesados += len(batch)
        
        connection.commit()
        cursor.close()
        connection.close()
        
        return jsonify({
            'message': f'{registros_procesados} registros insertados en {tabla}',
            'total_registros': registros_procesados
        }), 200
        
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/data', methods=['GET'])
def get_data():
    try:
        tabla = request.args.get('tabla', 'dim_clientes')
        limite = request.args.get('limite', 100)
        
        connection = mysql.connector.connect(**db_config)
        cursor = connection.cursor(dictionary=True)
        
        tablas_permitidas = ['dim_clientes', 'dim_productos', 'fact_ventas', 'dim_empleados', 'dim_tiempo']
        if tabla not in tablas_permitidas:
            return jsonify({'error': 'Tabla no válida'}), 400
        
        cursor.execute(f"SELECT * FROM {tabla} LIMIT {limite}")
        data = cursor.fetchall()
        
        cursor.close()
        connection.close()
        
        return jsonify({
            'tabla': tabla,
            'total_registros': len(data),
            'data': data
        }), 200
        
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/stats', methods=['GET'])
def get_stats():
    try:
        connection = mysql.connector.connect(**db_config)
        cursor = connection.cursor(dictionary=True)
        
        tablas = ['dim_clientes', 'dim_productos', 'fact_ventas', 'dim_empleados', 'dim_tiempo']
        stats = {}
        
        for tabla in tablas:
            cursor.execute(f"SELECT COUNT(*) as count FROM {tabla}")
            result = cursor.fetchone()
            stats[tabla] = result['count']
        
        cursor.close()
        connection.close()
        
        return jsonify(stats), 200
        
    except Exception as e:
        return jsonify({'error': str(e)}), 500

if __name__ == '__main__':
    app.run(debug=True, port=5000, host='0.0.0.0')