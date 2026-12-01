-- Ajusta las evidencias de las incidencias de demostración DESPUÉS de subir las fotos con la API.
-- La API registra la fecha del momento y a quien subió el archivo (el operador). Aquí se deja que
-- las fotos del reporte tengan la fecha de la incidencia y a quien reportó, y las de atención
-- la fecha de finalización y al operador responsable.
-- Solo afecta a las 50 incidencias de demostración (se identifican por su título).
-- Se puede ejecutar más de una vez.
--
-- CÓMO CARGARLO
--   Igual que datos_demo.sql: el archivo está en UTF-8 y los acentos tienen que llegar intactos,
--   porque las incidencias se identifican por su título y los títulos llevan acentos.
--
--   * MySQL Workbench: File > Open SQL Script y ejecutar.
--   * Windows (PowerShell):
--       cmd /c '"C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe" -u root -p --default-character-set=utf8mb4 mantenimiento_universitario < database\datos_demo_evidencias.sql'
--   * Linux, macOS o Git Bash:
--       mysql -u root -p --default-character-set=utf8mb4 mantenimiento_universitario < database/datos_demo_evidencias.sql
--
--   NO usar el comando source del cliente en la consola de Windows: reinterpreta el archivo con la
--   página de códigos de la consola, los títulos dejan de coincidir y los UPDATE no afectan nada.

SET NAMES utf8mb4;
USE mantenimiento_universitario;

-- MySQL Workbench trae activado el modo seguro de UPDATE y bloquearía estas sentencias
SET SQL_SAFE_UPDATES = 0;

-- Los 50 títulos de las incidencias de demostración, en una tabla temporal para no repetir la
-- lista en cada UPDATE y poder verificarla antes de tocar nada.
DROP TEMPORARY TABLE IF EXISTS tmp_titulos_demo;
CREATE TEMPORARY TABLE tmp_titulos_demo (
    titulo VARCHAR(150) NOT NULL,
    CONSTRAINT pk_tmp_titulos_demo PRIMARY KEY (titulo)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO tmp_titulos_demo (titulo) VALUES
    ('Lámpara apagada en Aula 101, edificio 1'),
    ('Lámpara apagada en Edificio 3, planta baja'),
    ('Lámpara apagada en Biblioteca, segundo piso'),
    ('Contacto eléctrico dañado en Laboratorio de cómputo 2, edificio 4'),
    ('Contacto eléctrico dañado en Sala de maestros, edificio 2'),
    ('Contacto eléctrico dañado en Centro de idiomas'),
    ('Cable suelto en Pasillo del edificio 5'),
    ('Cable suelto en Auditorio universitario'),
    ('Falla intermitente de luz en Aula 205, edificio 2'),
    ('Llave goteando en Baños del edificio 2, planta alta'),
    ('Llave goteando en Cafetería central'),
    ('Llave goteando en Vestidores del gimnasio'),
    ('Sanitario averiado en Baños del edificio 4, planta baja'),
    ('Sanitario averiado en Baños de la cafetería'),
    ('Sanitario averiado en Baños del edificio 2, planta alta'),
    ('Fuga de agua en Jardín central'),
    ('Fuga de agua en Estacionamiento norte'),
    ('Poca presión de agua en Edificio 7, planta baja'),
    ('Silla rota en Aula 205, edificio 2'),
    ('Silla rota en Biblioteca, segundo piso'),
    ('Silla rota en Aula magna'),
    ('Mesa dañada en Laboratorio de física, edificio 6'),
    ('Mesa dañada en Centro de idiomas'),
    ('Puerta dañada en Oficina de servicios escolares'),
    ('Puerta dañada en Edificio 3, planta baja'),
    ('Puerta que rechina en Aula 101, edificio 1'),
    ('Aire acondicionado sin funcionar en Aula magna'),
    ('Aire acondicionado sin funcionar en Laboratorio de cómputo 2, edificio 4'),
    ('Aire acondicionado sin funcionar en Biblioteca, segundo piso'),
    ('Ventilador descompuesto en Aula 205, edificio 2'),
    ('Ventilador descompuesto en Sala de maestros, edificio 2'),
    ('Rejilla de ventilación sucia en Edificio 4, planta alta'),
    ('Rejilla de ventilación sucia en Auditorio universitario'),
    ('Ruido fuerte del aire acondicionado en Laboratorio de física, edificio 6'),
    ('Bote de basura desbordado en Cafetería central'),
    ('Bote de basura desbordado en Cancha de usos múltiples'),
    ('Bote de basura desbordado en Pasillo del edificio 5'),
    ('Piso sucio en Entrada principal'),
    ('Piso sucio en Edificio 3, planta baja'),
    ('Baño sin papel ni jabón en Baños del edificio 4, planta baja'),
    ('Baño sin papel ni jabón en Baños de la cafetería'),
    ('Mal olor en Baños del edificio 2, planta alta'),
    ('Vidrio roto en Aula 101, edificio 1'),
    ('Vidrio roto en Laboratorio de física, edificio 6'),
    ('Vidrio roto en Oficina de servicios escolares'),
    ('Humedad en la pared de Escaleras del edificio 6'),
    ('Humedad en la pared de Gimnasio universitario'),
    ('Humedad en la pared de Aula magna'),
    ('Piso dañado en Entrada principal'),
    ('Piso dañado en Estacionamiento norte');

-- Verificación previa: codificación correcta y las 50 incidencias ya cargadas.
DROP PROCEDURE IF EXISTS verificar_evidencias_demo;
DELIMITER $$
CREATE PROCEDURE verificar_evidencias_demo()
BEGIN
    DECLARE v_encontradas INT;

    IF HEX('á') <> 'C3A1' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT =
            'El archivo se esta cargando con la codificacion equivocada y los acentos llegan danados. Cargalo como indica el encabezado del archivo.';
    END IF;

    SELECT COUNT(*) INTO v_encontradas
    FROM tmp_titulos_demo t
    JOIN incidencias i ON i.titulo = t.titulo;

    IF v_encontradas <> 50 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT =
            'No se encontraron las 50 incidencias de demostracion por su titulo. Ejecuta database/datos_demo.sql antes de este archivo.';
    END IF;
END$$
DELIMITER ;
CALL verificar_evidencias_demo();
DROP PROCEDURE verificar_evidencias_demo;

-- Fotos del reporte: las sube quien reportó, poco después de crear la incidencia
UPDATE evidencias e
JOIN incidencias i ON i.id_incidencia = e.id_incidencia
JOIN tmp_titulos_demo t ON t.titulo = i.titulo
SET e.id_usuario = i.id_usuario,
    e.fecha_subida = DATE_ADD(i.fecha_creacion, INTERVAL 3 MINUTE)
WHERE e.tipo = 'reporte';

-- Fotos de atención: las sube el operador responsable, poco antes de finalizar
UPDATE evidencias e
JOIN incidencias i ON i.id_incidencia = e.id_incidencia
JOIN tmp_titulos_demo t ON t.titulo = i.titulo
SET e.id_usuario = i.id_operador,
    e.fecha_subida = DATE_SUB(i.fecha_finalizacion, INTERVAL 30 MINUTE)
WHERE e.tipo = 'atencion'
  AND i.id_operador IS NOT NULL
  AND i.fecha_finalizacion IS NOT NULL;

-- Resumen de lo que quedó, para notar a simple vista si faltan fotos por subir
SELECT e.tipo,
       COUNT(*)                     AS evidencias,
       COUNT(DISTINCT e.id_usuario) AS usuarios_distintos,
       MIN(e.fecha_subida)          AS primera,
       MAX(e.fecha_subida)          AS ultima
FROM evidencias e
JOIN incidencias i ON i.id_incidencia = e.id_incidencia
JOIN tmp_titulos_demo t ON t.titulo = i.titulo
GROUP BY e.tipo;

SELECT COUNT(*) AS incidencias_demo_sin_evidencia
FROM tmp_titulos_demo t
JOIN incidencias i ON i.titulo = t.titulo
LEFT JOIN evidencias e ON e.id_incidencia = i.id_incidencia
WHERE e.id_evidencia IS NULL;

DROP TEMPORARY TABLE tmp_titulos_demo;