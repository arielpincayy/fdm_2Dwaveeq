# 🌊 Simulación Explícita 2D de la Ecuación de Onda (CUDA - Diferencias Finitas)

Este proyecto implementa una simulación numérica de la **Ecuación de Onda 2D** en un dominio rectangular utilizando el **Método Explícito de Diferencias Finitas** (FDM). La implementación aprovecha la paralelización ofrecida por **CUDA (Compute Unified Device Architecture)** para realizar cálculos eficientes en la GPU.

Además, se incluye un *script* en Python para leer los resultados de la simulación y generar una visualización animada 3D del perfil de la onda.

## ⚙️ Requisitos del Sistema

Para compilar y ejecutar el código CUDA, y para ejecutar el script de visualización, necesitarás lo siguiente:

* **NVIDIA GPU** con soporte CUDA.
* **CUDA Toolkit** instalado.
* **Compilador `nvcc`** (incluido en el Toolkit).
* **Python 3.x**
* **Librerías de Python:** `numpy`, `matplotlib`, `Pillow`.

```bash
# Instalación de las librerías de Python
pip install numpy matplotlib pillow
```

# 🛠️ Compilación y Ejecución

# 1. Compilación del Código CUDA

Utiliza el compilador nvcc para compilar el archivo .cu.
Bash

```bash
nvcc fdm_explicit_2Dwave.cu -o ./output/wave_sim
```

# 2. Ejecución de la Simulación

El ejecutable wave_sim requiere dos argumentos de línea de comandos:

```bash
./output/wave_sim <t_end> <graph_step>
```
* **t_end:** El tiempo total de simulación (en segundos, float).

* **graph_step:** La frecuencia de pasos de tiempo en la que se guardará el estado de la onda para la visualización (un entero, por ejemplo, 100 significa guardar cada 100 pasos).

La simulación creará un directorio llamado steps/ y guardará los perfiles de onda (n x m matrices) como archivos .txt dentro de él.

Ejemplo de ejecución:
Bash

# Simular hasta t=1.0, guardando un paso cada 100 iteraciones

```bash
./output/wave_sim 1.0 100
```

⚠️ Advertencia de Estabilidad (CFL):
El código CUDA calcula el valor de CFL (CFL_x + CFL_y). Si este valor es mayor que 1.0, la simulación será inestable y los resultados no serán físicos. Asegúrate de ajustar delta_t, n, y m en el archivo .cu si necesitas cambiar la estabilidad o la resolución.

# 3. Visualización de Resultados

Una vez que la simulación ha terminado y los archivos .txt se han generado en la carpeta steps/, ejecuta el script de Python animation.py:
Bash

```bash
python animation.py
```

Este script:

* Lee y ordena todas las matrices de la carpeta steps/.

* Genera una animación 3D de la evolución de la onda.

* Guarda la animación como un archivo GIF llamado wave_evolution.gif.


## 📂 Estructura del Proyecto

```bash
fdm_2Dwaveeq/
├── steps/               # Carpeta donde se guardan los perfiles de onda
│   ├── step_000.txt
│   ├── step_001.txt
│   └── ...
├── fdm_explicit_2Dwave.cu  # Código fuente de la simulación en CUDA
├── animation.py          # Script de Python para la visualización
└── README.md             # Este archivo
```

## 📜 Licencia
Este proyecto está bajo la Licencia MIT. Consulta el archivo LICENSE para más detalles.

## 👤 Autor
Desarrollado por [**arielpincayy**](https://github.com/arielpincayy). Si tienes preguntas o sugerencias, no dudes en contactarme.
**Correo**: arielpincay812@gmail.com
¡Gracias por usar este proyecto! 🌊