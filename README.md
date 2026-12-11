# Orquestador Políglota con Agentes IA

Aplicación de escritorio (Tkinter) que recibe un **script SQL** (PostgreSQL o MySQL), lo valida y corrige con IA, lo ejecuta en un motor real y lo **migra automáticamente a MongoDB, Apache Cassandra y Neo4j**, ejecutando en cada uno las **consultas equivalentes** y mostrando los resultados reales.

![Python](https://img.shields.io/badge/Python-3.10%2B-blue)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED)
![Gemini](https://img.shields.io/badge/IA-Google%20Gemini-8E75B2)
![Bases de datos](https://img.shields.io/badge/BD-PostgreSQL%20%7C%20MySQL%20%7C%20MongoDB%20%7C%20Cassandra%20%7C%20Neo4j-success)

---

## Qué hace

- **Detecta el dialecto** (MySQL o PostgreSQL) mediante patrones ponderados y análisis de sintaxis con `sqlglot`.
- **Valida el script en un motor real** (contenedor Docker) y, si hay errores, un **agente corrector con Gemini** lo repara y lo vuelve a verificar.
- **Soporta procedimientos y funciones almacenadas**: bloques `$$ ... $$` en PostgreSQL y `DELIMITER` en MySQL.
- **Inspecciona el esquema** (tablas, columnas, llaves primarias, llaves foráneas, rutinas).
- **Genera datos de prueba** realistas con un agente poblador, respetando la integridad referencial.
- **Migra a tres modelos NoSQL** (documentos, columnas anchas y grafos), con una justificación del modelado en cada uno.
- **Traduce y ejecuta las consultas del script** en cada motor (agregaciones de MongoDB, CQL y Cypher) y muestra los resultados lado a lado con los del motor SQL.
- **Reintenta automáticamente** cuando la API de Gemini está saturada (errores 503/429).

## Arquitectura

```mermaid
flowchart TD
    A[Script SQL<br/>teclado o archivo .sql] --> B[Fase 1: detección de dialecto<br/>+ validación en Docker]
    B -->|con error| C[Agente corrector Gemini]
    C --> B
    B -->|válido| D[Fase 2: materializar DDL y rutinas<br/>+ inspección del esquema]
    D --> E[Fase 3: agente poblador<br/>+ ejecución de consultas SQL]
    E --> F[Fase 4: MongoDB]
    E --> G[Fase 5: Cassandra]
    E --> H[Fase 6: Neo4j]
    F --> I[Resultados en la interfaz]
    G --> I
    H --> I
```

| Fase | Descripción |
|------|-------------|
| 1 | Detección del dialecto, validación estática (`sqlglot`) y validación en Docker; autocorrección con IA |
| 2 | Creación de tablas y rutinas en un sandbox limpio e inspección del esquema |
| 3 | Población con datos de prueba y ejecución de las consultas/`CALL` del script |
| 4 | Diseño de colecciones MongoDB y traducción a *pipelines* de agregación |
| 5 | Diseño de tablas desnormalizadas en Cassandra y traducción a CQL |
| 6 | Modelado como grafo en Neo4j y traducción a Cypher |

## Tecnologías

- **Lenguaje:** Python
- **Interfaz:** Tkinter (incluido en Python)
- **IA:** Google Gemini (`google-genai`)
- **Análisis SQL:** `sqlglot`
- **Bases de datos:** PostgreSQL 16, MySQL 8, MongoDB 7, Cassandra 4.1, Neo4j 5 (todas en Docker)
- **Drivers:** `psycopg2`, `mysql-connector-python`, `pymongo`, `neo4j`

## Estructura del proyecto

```
proyecto_poliglota/
├── docker-compose.yml      # Los 5 motores contenedorizados
├── .env.example            # Plantilla para la API key
├── requirements.txt        # Dependencias de Python
├── config.py               # Conexiones y patrones de detección de dialecto
├── motor_agentes.py        # Lógica multi-agente, validación, migración y consultas
└── app_gui.py              # Interfaz gráfica con pestañas e hilos en segundo plano
```

## Requisitos previos

- [Python 3.10 o superior](https://www.python.org/downloads/)
- [Docker Desktop](https://www.docker.com/products/docker-desktop/) en ejecución
- Una API key de Gemini, gratuita en [Google AI Studio](https://aistudio.google.com/apikey)

## Instalación

1. **Clona el repositorio**
   ```bash
   git clone https://github.com/<tu-usuario>/<tu-repositorio>.git
   cd <tu-repositorio>
   ```

2. **Crea un entorno virtual e instala las dependencias** (recomendado)
   ```powershell
   python -m venv venv
   .\venv\Scripts\activate        # En Linux/macOS: source venv/bin/activate
   python -m pip install -r requirements.txt
   ```

3. **Configura la API key.** Copia la plantilla y pon tu clave real:
   ```bash
   cp .env.example .env           # En Windows: copy .env.example .env
   ```
   ```env
   GEMINI_API_KEY=tu_clave_real_aqui
   ```
   > El archivo `.env` está en `.gitignore`: nunca subas tu clave al repositorio.

4. **Levanta las bases de datos**
   ```bash
   docker compose up -d
   ```
   Espera cerca de **45 segundos** la primera vez: Cassandra tarda en arrancar. Puedes comprobar que los 5 contenedores estén activos con `docker ps`.

## Uso

```bash
python app_gui.py
```

1. Escribe o pega un script SQL en el editor, o pulsa **Cargar archivo .sql**.
2. Si solo quieres ver cómo funciona, pulsa **Cargar Demo (con Procedimiento)**.
3. Elige cuántos **registros por tabla** quieres generar (un número bajo, como 3 a 5, es más rápido y consume menos cuota de la API).
4. Pulsa **Ejecutar Pipeline Políglota**.

Los resultados aparecen en pestañas:

| Pestaña | Contenido |
|---------|-----------|
| 1. Consola y Auditoría | Registro de cada fase y resumen de la detección del dialecto y del esquema |
| 2. SQL Corregido y Resultados | Script final y resultado de cada consulta en el motor SQL |
| 3. MongoDB | Estrategia de modelado, colecciones, *pipelines* equivalentes y resultados |
| 4. Apache Cassandra | Estrategia, tablas CQL, consultas equivalentes y resultados |
| 5. Neo4j | Estrategia, grafo cargado y consultas Cypher con resultados |

El grafo de Neo4j también puede explorarse visualmente en <http://localhost:7474>.

### Ejemplo de script

```sql
CREATE TABLE clientes (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    ciudad VARCHAR(80)
);

CREATE TABLE pedidos (
    id SERIAL PRIMARY KEY,
    cliente_id INT REFERENCES clientes(id),
    total NUMERIC(10,2) NOT NULL,
    estado VARCHAR(30) DEFAULT 'PENDIENTE'
);

CREATE OR REPLACE PROCEDURE aprobar_pedido(p_id INT)
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE pedidos SET estado = 'APROBADO' WHERE id = p_id;
END;
$$;

SELECT c.nombre, c.ciudad, p.total, p.estado
FROM clientes c
JOIN pedidos p ON c.id = p.cliente_id;
```

No hace falta incluir `INSERT`: el agente poblador genera los datos.

## Solución de problemas

| Problema | Solución |
|----------|----------|
| `ModuleNotFoundError: No module named 'dotenv'` | Instala las dependencias en el mismo Python que ejecuta la app: `python -m pip install -r requirements.txt` |
| `Falta GEMINI_API_KEY` | Verifica que el archivo se llame `.env` (no `.env.txt`) y esté en la raíz del proyecto |
| `503 UNAVAILABLE` de Gemini | El modelo está saturado; la app reintenta sola con espera creciente. Si persiste, cambia `MODELO_GEMINI` en `config.py` |
| Error de conexión o la ejecución se queda pegada | Comprueba con `docker ps` que los 5 contenedores estén arriba y espera a que Cassandra termine de iniciar |
| `pip` falla instalando `psycopg2-binary` | Usa una versión de Python estable (3.12 o 3.13) dentro de un entorno virtual |

## Limitaciones

- Los contenedores y las credenciales de `docker-compose.yml` son de **desarrollo local**; no los uses en producción.
- Algunas consultas, como `CALL` a procedimientos o funciones propias, no tienen equivalente directo en NoSQL y se marcan como no traducibles.
- La calidad del modelado NoSQL y de las consultas traducidas depende del modelo de IA, por lo que conviene revisar los resultados.
- Cada ejecución limpia y recrea las bases del sandbox; no hay persistencia entre corridas.

## Autor

**Fabian Alexander Bernal Acuña**
Ingeniería Informática, Politécnico Colombiano Jaime Isaza Cadavid

## Licencia

Proyecto académico. Añade aquí la licencia que prefieras (por ejemplo, MIT).