// Cargar estadísticas al iniciar
document.addEventListener('DOMContentLoaded', function() {
    loadStats();
});

async function loadStats() {
    try {
        const response = await fetch('http://localhost:5000/api/stats');
        const stats = await response.json();
        
        const statsContainer = document.getElementById('stats');
        statsContainer.innerHTML = '';
        
        for (const [table, count] of Object.entries(stats)) {
            const statItem = document.createElement('div');
            statItem.className = 'stat-item';
            statItem.innerHTML = `
                <div class="stat-label">${table}</div>
                <div class="stat-value">${count}</div>
                <div class="stat-desc">registros</div>
            `;
            statsContainer.appendChild(statItem);
        }
    } catch (error) {
        console.error('Error loading stats:', error);
        document.getElementById('stats').innerHTML = '<p>Error al cargar estadísticas</p>';
    }
}

async function uploadFile() {
    const fileInput = document.getElementById('fileInput');
    const tablaSelect = document.getElementById('tablaSelect');
    const file = fileInput.files[0];
    const tabla = tablaSelect.value;
    
    if (!file) {
        alert('Por favor selecciona un archivo');
        return;
    }
    
    const progressContainer = document.getElementById('uploadProgress');
    const progressBar = document.querySelector('.progress');
    const progressText = document.getElementById('progressText');
    
    progressContainer.style.display = 'block';
    progressBar.style.width = '0%';
    progressText.textContent = 'Iniciando carga...';
    
    const formData = new FormData();
    formData.append('file', file);
    formData.append('tabla', tabla);
    
    try {
        const response = await fetch('http://localhost:5000/api/upload', {
            method: 'POST',
            body: formData
        });
        
        const result = await response.json();
        
        if (response.ok) {
            progressBar.style.width = '100%';
            progressText.textContent = '¡Carga completada!';
            showResult(result);
            loadStats(); // Actualizar estadísticas
        } else {
            progressBar.style.width = '100%';
            progressBar.style.background = '#e53e3e';
            progressText.textContent = 'Error: ' + result.error;
        }
    } catch (error) {
        console.error('Error:', error);
        progressBar.style.width = '100%';
        progressBar.style.background = '#e53e3e';
        progressText.textContent = 'Error de conexión: ' + error.message;
    }
}

async function getData() {
    const consultaSelect = document.getElementById('consultaSelect');
    const limiteInput = document.getElementById('limiteInput');
    const tabla = consultaSelect.value;
    const limite = limiteInput.value;
    
    try {
        const response = await fetch(`http://localhost:5000/api/data?tabla=${tabla}&limite=${limite}`);
        const result = await response.json();
        
        if (response.ok) {
            showResult(result);
        } else {
            alert('Error: ' + result.error);
        }
    } catch (error) {
        console.error('Error:', error);
        alert('Error de conexión: ' + error.message);
    }
}

function showResult(data) {
    const resultContainer = document.getElementById('result');
    const resultCount = document.getElementById('resultCount');
    
    resultCount.textContent = `${data.total_registros || 1} registros`;
    
    if (data.data) {
        resultContainer.innerHTML = `<pre>${JSON.stringify(data.data, null, 2)}</pre>`;
    } else {
        resultContainer.innerHTML = `<pre>${JSON.stringify(data, null, 2)}</pre>`;
    }
}

function exportData() {
    const resultContainer = document.getElementById('result');
    const data = resultContainer.textContent;
    
    if (!data || data === '') {
        alert('No hay datos para exportar');
        return;
    }
    
    const blob = new Blob([data], { type: 'application/json' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = 'datos_exportados.json';
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
    URL.revokeObjectURL(url);
}