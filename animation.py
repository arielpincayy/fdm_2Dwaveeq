import numpy as np
import matplotlib.pyplot as plt
import os
from matplotlib.animation import FuncAnimation
import re

# Directorio donde están los .txt
carpeta = "steps"

# Listar los archivos y ordenarlos
archivos = sorted(
    [f for f in os.listdir(carpeta) if f.endswith(".txt")],
    key=lambda x: int(re.search(r'\d+', x).group())
)

# Leer las matrices desde los .txt
matrices = []
for archivo in archivos:
    ruta = os.path.join(carpeta, archivo)
    data = np.loadtxt(ruta)
    matrices.append(data)

# Crear malla de coordenadas (suponemos que todas las matrices tienen el mismo tamaño)
n, m = matrices[0].shape
x = np.linspace(0, 1, m)
y = np.linspace(0, 1, n)
X, Y = np.meshgrid(x, y)

# Crear la figura 3D
fig = plt.figure()
ax = fig.add_subplot(111, projection='3d')

# Función de actualización para la animación
def update(frame):
    ax.clear()
    Z = matrices[frame]
    ax.plot_surface(X, Y, Z, cmap='viridis')
    ax.set_title(f"Frame {frame + 1}/{len(matrices)}")
    ax.set_xlabel("X")
    ax.set_ylabel("Y")
    ax.set_zlabel("Valor")
    ax.set_zlim(np.min(matrices), np.max(matrices))  # escala fija

# Crear animación
ani = FuncAnimation(fig, update, frames=len(matrices), interval=300)

# === Guardar como GIF ===
ani.save("wave_evolution.gif", writer='pillow', fps=5)
