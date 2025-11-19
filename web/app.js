document.addEventListener('DOMContentLoaded', function() {
    // Formateador de moneda
    const formatter = new Intl.NumberFormat('en-US', {
        style: 'currency',
        currency: 'USD',
    });

    // Variables globales para las gráficas (para poder destruirlas si recargamos)
    let chartTendenciaInstance = null;
    let chartPieInstance = null;

    // Fecha actual
    document.getElementById('last-update').innerText = new Date().toLocaleString();

    // Cargar Datos
    fetch('web/db.json')
        .then(response => response.json())
        .then(data => {
            actualizarKPIs(data.kpis);
            renderizarGraficas(data.graficas);
            renderizarTablas(data.tablas);
        })
        .catch(error => console.error('Error cargando db.json:', error));

    function actualizarKPIs(kpis) {
        document.getElementById('kpi-total').innerText = formatter.format(kpis.total_transaccionado);
        document.getElementById('kpi-riesgo').innerText = formatter.format(kpis.monto_riesgo);
        document.getElementById('kpi-tx').innerText = kpis.transacciones_analizadas;
        document.getElementById('kpi-dups').innerText = kpis.alertas_duplicados;

        if(kpis.alertas_duplicados > 0) {
            document.getElementById('kpi-dups').classList.add('text-warning');
        }
    }

    function renderizarGraficas(graficas) {
        // 1. Gráfica Mixta: Tendencia y Límites
        const ctxTendencia = document.getElementById('chartTendencia').getContext('2d');
        
        // SI YA EXISTE, LA DESTRUIMOS ANTES DE CREAR OTRA (Limpieza de memoria)
        if (chartTendenciaInstance) {
            chartTendenciaInstance.destroy();
        }

        chartTendenciaInstance = new Chart(ctxTendencia, {
            type: 'bar',
            data: {
                labels: graficas.top_limites.labels,
                datasets: [
                    {
                        label: 'Monto Máximo Gastado',
                        data: graficas.top_limites.data_uso,
                        backgroundColor: 'rgba(59, 130, 246, 0.7)',
                        borderColor: '#3b82f6',
                        borderWidth: 1
                    },
                    {
                        label: 'Límite de Crédito',
                        data: graficas.top_limites.data_limite,
                        type: 'line',
                        borderColor: '#ef4444',
                        borderWidth: 2,
                        pointBackgroundColor: '#ef4444'
                    }
                ]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false, // Esto ahora es seguro gracias al DIV del HTML
                plugins: {
                    legend: { labels: { color: '#cbd5e1' } }
                },
                scales: {
                    y: { 
                        beginAtZero: true,
                        grid: { color: '#334155' }, 
                        ticks: { color: '#cbd5e1' } 
                    },
                    x: { 
                        grid: { display: false }, 
                        ticks: { color: '#cbd5e1' } 
                    }
                }
            }
        });

        // 2. Gráfica Pie
        const ctxPie = document.getElementById('chartPie').getContext('2d');
        
        if (chartPieInstance) {
            chartPieInstance.destroy();
        }

        chartPieInstance = new Chart(ctxPie, {
            type: 'doughnut',
            data: {
                labels: graficas.distribucion_tipo.labels,
                datasets: [{
                    data: graficas.distribucion_tipo.data,
                    backgroundColor: ['#8b5cf6', '#10b981', '#f59e0b'],
                    borderWidth: 0
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                plugins: {
                    legend: { position: 'bottom', labels: { color: '#cbd5e1' } }
                }
            }
        });
    }

    function renderizarTablas(tablas) {
        // Tabla Sospechosos
        const tbodySospechosos = document.getElementById('tabla-sospechosos');
        tbodySospechosos.innerHTML = ''; // Limpiar antes de llenar
        
        tablas.sospechosos.forEach(item => {
            const row = `
                <tr>
                    <td><span class="fw-bold text-white">${item.NOMBRE}</span></td>
                    <td class="text-center"><span class="badge badge-risk">${item.NUM_DE_REGS}</span></td>
                    <td class="text-end text-danger">${formatter.format(item.MONTO_PROMEDIO)}</td>
                </tr>
            `;
            tbodySospechosos.innerHTML += row;
        });

        // Tabla Ratios
        const tbodyRatios = document.getElementById('tabla-ratios');
        tbodyRatios.innerHTML = ''; // Limpiar antes de llenar

        tablas.top_ratios.forEach(item => {
            const usoPorcentaje = (item.RATIO_USO_CREDITO * 100).toFixed(1);
            let colorClass = usoPorcentaje > 90 ? 'text-danger' : 'text-success';
            
            const row = `
                <tr>
                    <td class="text-muted small">${item.ID_TRANSACCION}</td>
                    <td>${item.NOMBRE}</td>
                    <td class="small">${item.CONCEPTO}</td>
                    <td>${formatter.format(item.MONTO)}</td>
                    <td class="${colorClass} fw-bold">${usoPorcentaje}%</td>
                </tr>
            `;
            tbodyRatios.innerHTML += row;
        });
    }
});