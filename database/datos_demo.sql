-- Datos de demostración: 50 incidencias inventadas con su historial.
-- Ejecutar DESPUÉS de schema.sql, datos_prueba.sql y datos_categorias.sql.
--
-- CÓMO CARGARLO
--   El archivo está en UTF-8. Hay que cargarlo de forma que los acentos lleguen intactos:
--
--   * MySQL Workbench: File > Open SQL Script y ejecutar. Es la forma recomendada.
--   * Windows (PowerShell), redirigiendo el archivo a la entrada del cliente:
--       cmd /c '"C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe" -u root -p --default-character-set=utf8mb4 mantenimiento_universitario < database\datos_demo.sql'
--   * Linux, macOS o Git Bash:
--       mysql -u root -p --default-character-set=utf8mb4 mantenimiento_universitario < database/datos_demo.sql
--
--   NO usar el comando source del cliente (mysql -e "source archivo.sql") en la consola de
--   Windows: el cliente reinterpreta el archivo con la página de códigos de la consola y los
--   acentos llegan dañados a la base. Tampoco pegar el contenido en la consola de Railway.
--
-- IMPORTANTE
--   * Ejecutar UNA SOLA VEZ. Si se repite, falla en el primer INSERT (los correos de los
--     usuarios de demostración son únicos) y no se carga nada.
--   * No inserta en la tabla evidencias: las fotos se suben con la API
--     (backend/scripts/subir_fotos_demo.js) y después se ejecuta datos_demo_evidencias.sql.
--   * Todo es inventado. Las fechas están en UTC, igual que el resto de la base.
--   * Los usuarios de demostración son personas ficticias con activo = 0: aparecen como quien
--     reportó o atendió, pero nadie puede iniciar sesión con ellos.

SET NAMES utf8mb4;
USE mantenimiento_universitario;

-- Verificación previa. Si faltan las categorías o las cuentas de prueba, se detiene aquí con un
-- mensaje claro en lugar de fallar más adelante con un error difícil de interpretar.
DROP PROCEDURE IF EXISTS verificar_requisitos_demo;
DELIMITER $$
CREATE PROCEDURE verificar_requisitos_demo()
BEGIN
    -- Los acentos de este archivo deben llegar intactos a la base. Si el cliente los reinterpretó
    -- con otra codificación (pasa al usar source en la consola de Windows), 'á' deja de ser C3A1.
    IF HEX('á') <> 'C3A1' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT =
            'El archivo se esta cargando con la codificacion equivocada y los acentos llegan danados. Cargalo como indica el encabezado del archivo (Workbench, o redirigiendo el archivo con < y --default-character-set=utf8mb4).';
    END IF;

    IF (SELECT COUNT(*) FROM categorias
        WHERE nombre LIKE 'Electricidad%' OR nombre LIKE 'Plomer%'
           OR nombre LIKE 'Mobiliario%'   OR nombre LIKE 'Climatizaci%'
           OR nombre LIKE 'Limpieza%'     OR nombre LIKE 'Otros%') <> 6 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT =
            'No se encontraron las 6 categorias esperadas: faltan o hay duplicadas. Ejecuta database/datos_categorias.sql y revisa la tabla categorias.';
    END IF;

    IF (SELECT COUNT(*) FROM usuarios
        WHERE correo IN ('usuario@uaa.mx', 'operador@uaa.mx')) <> 2 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT =
            'Faltan las cuentas de prueba usuario@uaa.mx y operador@uaa.mx. Ejecuta database/datos_prueba.sql.';
    END IF;
END$$
DELIMITER ;
CALL verificar_requisitos_demo();
DROP PROCEDURE verificar_requisitos_demo;

START TRANSACTION;

-- Usuarios de demostración (el hash es de una contraseña aleatoria que no se guardó)
INSERT INTO usuarios (nombre, correo, password_hash, rol, activo, fecha_creacion) VALUES
    ('Daniela Ramírez', 'daniela.ramirez@demo.invalid', '$2b$10$hvc9Qf16hXL.qeFVGJgBXuqg0MZYpPIk3NHeBIoPzTjhQ1lX77zQ6', 'usuario', 0, '2026-08-17 12:00:00'),
    ('Carlos Medina', 'carlos.medina@demo.invalid', '$2b$10$hvc9Qf16hXL.qeFVGJgBXuqg0MZYpPIk3NHeBIoPzTjhQ1lX77zQ6', 'usuario', 0, '2026-08-17 12:00:00'),
    ('Fernanda Ortiz', 'fernanda.ortiz@demo.invalid', '$2b$10$hvc9Qf16hXL.qeFVGJgBXuqg0MZYpPIk3NHeBIoPzTjhQ1lX77zQ6', 'usuario', 0, '2026-08-17 12:00:00'),
    ('Jorge Salinas', 'jorge.salinas@demo.invalid', '$2b$10$hvc9Qf16hXL.qeFVGJgBXuqg0MZYpPIk3NHeBIoPzTjhQ1lX77zQ6', 'usuario', 0, '2026-08-17 12:00:00'),
    ('Paola Domínguez', 'paola.dominguez@demo.invalid', '$2b$10$hvc9Qf16hXL.qeFVGJgBXuqg0MZYpPIk3NHeBIoPzTjhQ1lX77zQ6', 'usuario', 0, '2026-08-17 12:00:00'),
    ('Ricardo Núñez', 'ricardo.nunez@demo.invalid', '$2b$10$hvc9Qf16hXL.qeFVGJgBXuqg0MZYpPIk3NHeBIoPzTjhQ1lX77zQ6', 'usuario', 0, '2026-08-17 12:00:00'),
    ('Sofía Valdés', 'sofia.valdes@demo.invalid', '$2b$10$hvc9Qf16hXL.qeFVGJgBXuqg0MZYpPIk3NHeBIoPzTjhQ1lX77zQ6', 'usuario', 0, '2026-08-17 12:00:00'),
    ('Luis Pérez', 'luis.perez@demo.invalid', '$2b$10$hvc9Qf16hXL.qeFVGJgBXuqg0MZYpPIk3NHeBIoPzTjhQ1lX77zQ6', 'operador', 0, '2026-08-17 12:00:00'),
    ('Marta Quezada', 'marta.quezada@demo.invalid', '$2b$10$hvc9Qf16hXL.qeFVGJgBXuqg0MZYpPIk3NHeBIoPzTjhQ1lX77zQ6', 'operador', 0, '2026-08-17 12:00:00');

-- Cuentas de prueba existentes y categorías (se buscan por correo y por nombre)
SET @u  = (SELECT id_usuario FROM usuarios WHERE correo = 'usuario@uaa.mx');
SET @op = (SELECT id_usuario FROM usuarios WHERE correo = 'operador@uaa.mx');
SET @r1 = (SELECT id_usuario FROM usuarios WHERE correo = 'daniela.ramirez@demo.invalid');
SET @r2 = (SELECT id_usuario FROM usuarios WHERE correo = 'carlos.medina@demo.invalid');
SET @r3 = (SELECT id_usuario FROM usuarios WHERE correo = 'fernanda.ortiz@demo.invalid');
SET @r4 = (SELECT id_usuario FROM usuarios WHERE correo = 'jorge.salinas@demo.invalid');
SET @r5 = (SELECT id_usuario FROM usuarios WHERE correo = 'paola.dominguez@demo.invalid');
SET @r6 = (SELECT id_usuario FROM usuarios WHERE correo = 'ricardo.nunez@demo.invalid');
SET @r7 = (SELECT id_usuario FROM usuarios WHERE correo = 'sofia.valdes@demo.invalid');
SET @o1 = (SELECT id_usuario FROM usuarios WHERE correo = 'luis.perez@demo.invalid');
SET @o2 = (SELECT id_usuario FROM usuarios WHERE correo = 'marta.quezada@demo.invalid');
-- Las categorías se buscan por un prefijo sin acentos a propósito: así la consulta no depende
-- de cómo el cliente de MySQL codifique los acentos del archivo al cargarlo.
SET @c_elec = (SELECT id_categoria FROM categorias WHERE nombre LIKE 'Electricidad%');
SET @c_plom = (SELECT id_categoria FROM categorias WHERE nombre LIKE 'Plomer%');
SET @c_mob = (SELECT id_categoria FROM categorias WHERE nombre LIKE 'Mobiliario%');
SET @c_clim = (SELECT id_categoria FROM categorias WHERE nombre LIKE 'Climatizaci%');
SET @c_limp = (SELECT id_categoria FROM categorias WHERE nombre LIKE 'Limpieza%');
SET @c_otros = (SELECT id_categoria FROM categorias WHERE nombre LIKE 'Otros%');

-- 01 · Electricidad · finalizada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Lámpara apagada en Aula 101, edificio 1',
        'La lámpara de esta zona no enciende desde hace varios días y el lugar queda muy oscuro por las tardes.',
        @u, @c_elec, @op, 'finalizada',
        'Aula 101, edificio 1', 21.914820, -102.318420, 'Se reemplazó la lámpara y se revisó el balastro; ya funciona correctamente.',
        '2026-08-30 13:50:00', '2026-09-05 18:50:00', '2026-09-05 18:50:00');
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @u, 'creacion', NULL, 'pendiente', NULL, '2026-08-30 13:50:00'),
    (@i, @op, 'cambio_estado', 'pendiente', 'asignada', NULL, '2026-09-01 01:50:00'),
    (@i, @op, 'cambio_estado', 'asignada', 'en_proceso', 'Se inicia la revisión en el lugar.', '2026-09-03 18:50:00'),
    (@i, @op, 'cambio_estado', 'en_proceso', 'finalizada', 'Reparación terminada y área revisada.', '2026-09-05 18:50:00');

-- 02 · Electricidad · pendiente
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Lámpara apagada en Edificio 3, planta baja',
        'Se fundió la lámpara y ya no hay luz suficiente para trabajar; el apagador sí funciona.',
        @r2, @c_elec, NULL, 'pendiente',
        'Edificio 3, planta baja', 21.914210, -102.317560, NULL,
        '2026-11-22 17:50:00', '2026-11-22 17:50:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r2, 'creacion', NULL, 'pendiente', NULL, '2026-11-22 17:50:00');

-- 03 · Electricidad · en_proceso
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Lámpara apagada en Biblioteca, segundo piso',
        'La lámpara parpadeaba desde la semana pasada y hoy se apagó por completo; hace falta reemplazarla.',
        @r3, @c_elec, @op, 'en_proceso',
        'Biblioteca, segundo piso', 21.915330, -102.316880, NULL,
        '2026-11-16 15:45:00', '2026-11-17 10:45:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r3, 'creacion', NULL, 'pendiente', NULL, '2026-11-16 15:45:00'),
    (@i, @r3, 'edicion', NULL, NULL, 'Se corrigió la ubicación del reporte.', '2026-11-16 16:30:00'),
    (@i, @op, 'cambio_estado', 'pendiente', 'asignada', NULL, '2026-11-16 19:45:00'),
    (@i, @op, 'cambio_estado', 'asignada', 'en_proceso', 'Se inicia la revisión en el lugar.', '2026-11-17 10:45:00');

-- 04 · Electricidad · asignada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Contacto eléctrico dañado en Laboratorio de cómputo 2, edificio 4',
        'El contacto de la pared está roto y deja ver los cables; no se puede conectar ningún equipo.',
        @u, @c_elec, @o2, 'asignada',
        'Laboratorio de cómputo 2, edificio 4', 21.915870, -102.318110, NULL,
        '2026-11-08 09:45:00', '2026-11-08 13:45:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @u, 'creacion', NULL, 'pendiente', NULL, '2026-11-08 09:45:00'),
    (@i, @o2, 'cambio_estado', 'pendiente', 'asignada', NULL, '2026-11-08 13:45:00');

-- 05 · Electricidad · finalizada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Contacto eléctrico dañado en Sala de maestros, edificio 2',
        'El contacto está flojo y se calienta al conectar un cargador; podría causar un corto circuito.',
        @r5, @c_elec, @o1, 'finalizada',
        'Sala de maestros, edificio 2', 21.914390, -102.319310, 'Se sustituyó el contacto dañado y se verificó la instalación eléctrica de la zona.',
        '2026-10-05 18:30:00', '2026-10-10 06:30:00', '2026-10-10 06:30:00');
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r5, 'creacion', NULL, 'pendiente', NULL, '2026-10-05 18:30:00'),
    (@i, @o1, 'cambio_estado', 'pendiente', 'asignada', 'Asignada para revisión esta semana.', '2026-10-06 11:30:00'),
    (@i, @o1, 'cambio_estado', 'asignada', 'en_proceso', 'En espera de una refacción para terminar.', '2026-10-07 13:30:00'),
    (@i, @o1, 'cambio_estado', 'en_proceso', 'finalizada', 'Se verificó con quien reportó.', '2026-10-10 06:30:00');

-- 06 · Electricidad · pendiente
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Contacto eléctrico dañado en Centro de idiomas',
        'La tapa del contacto se cayó y quedó el cableado expuesto.',
        @r6, @c_elec, NULL, 'pendiente',
        'Centro de idiomas', 21.913780, -102.318960, NULL,
        '2026-11-26 18:05:00', '2026-11-26 18:05:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r6, 'creacion', NULL, 'pendiente', NULL, '2026-11-26 18:05:00');

-- 07 · Electricidad · en_proceso
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Cable suelto en Pasillo del edificio 5',
        'Hay un cable colgando del techo y puede ser peligroso para quien pase por esta zona.',
        @u, @c_elec, @op, 'en_proceso',
        'Pasillo del edificio 5', 21.916020, -102.317240, NULL,
        '2026-11-16 13:05:00', '2026-11-19 08:05:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @u, 'creacion', NULL, 'pendiente', NULL, '2026-11-16 13:05:00'),
    (@i, @op, 'cambio_estado', 'pendiente', 'asignada', NULL, '2026-11-18 04:05:00'),
    (@i, @op, 'cambio_estado', 'asignada', 'en_proceso', 'En espera de una refacción para terminar.', '2026-11-19 08:05:00');

-- 08 · Electricidad · cancelada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Cable suelto en Auditorio universitario',
        'Un cable suelto cruza la zona a poca altura; alguien podría tropezar o jalarlo.',
        @r1, @c_elec, NULL, 'cancelada',
        'Auditorio universitario', 21.915540, -102.319520, NULL,
        '2026-10-16 10:20:00', '2026-10-18 21:20:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r1, 'creacion', NULL, 'pendiente', NULL, '2026-10-16 10:20:00'),
    (@i, @r1, 'edicion', NULL, NULL, 'Se corrigió la ubicación del reporte.', '2026-10-16 10:38:00'),
    (@i, @op, 'cambio_estado', 'pendiente', 'cancelada', 'Cancelada: reporte duplicado.', '2026-10-18 21:20:00');

-- 09 · Electricidad · asignada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Falla intermitente de luz en Aula 205, edificio 2',
        'La luz se apaga y se prende sola varias veces durante el día. La falla no ocurre siempre, por eso no se alcanza a ver nada fuera de lo normal.',
        @r2, @c_elec, @o1, 'asignada',
        'Aula 205, edificio 2', 21.914520, -102.319020, NULL,
        '2026-11-17 14:05:00', '2026-11-18 19:05:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r2, 'creacion', NULL, 'pendiente', NULL, '2026-11-17 14:05:00'),
    (@i, @o1, 'cambio_estado', 'pendiente', 'asignada', NULL, '2026-11-18 19:05:00');

-- 10 · Plomería · finalizada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Llave goteando en Baños del edificio 2, planta alta',
        'La llave gotea sin parar aunque se cierre bien y se desperdicia mucha agua.',
        @u, @c_plom, @o2, 'finalizada',
        'Baños del edificio 2, planta alta', 21.914640, -102.319130, 'Se cambió el empaque de la llave y se comprobó que ya no gotea.',
        '2026-10-11 15:05:00', '2026-10-18 09:05:00', '2026-10-18 09:05:00');
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @u, 'creacion', NULL, 'pendiente', NULL, '2026-10-11 15:05:00'),
    (@i, @o2, 'cambio_estado', 'pendiente', 'asignada', NULL, '2026-10-12 22:05:00'),
    (@i, @o2, 'cambio_estado', 'asignada', 'en_proceso', NULL, '2026-10-15 11:05:00'),
    (@i, @o2, 'cambio_estado', 'en_proceso', 'finalizada', 'Reparación terminada y área revisada.', '2026-10-18 09:05:00');

-- 11 · Plomería · pendiente
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Llave goteando en Cafetería central',
        'La llave del lavabo no cierra por completo y gotea todo el día.',
        @r4, @c_plom, NULL, 'pendiente',
        'Cafetería central', 21.914050, -102.316420, NULL,
        '2026-11-14 14:45:00', '2026-11-14 14:45:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r4, 'creacion', NULL, 'pendiente', NULL, '2026-11-14 14:45:00');

-- 12 · Plomería · asignada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Llave goteando en Vestidores del gimnasio',
        'La llave está floja y gotea; el lavabo ya tiene una mancha de sarro.',
        @r5, @c_plom, @op, 'asignada',
        'Vestidores del gimnasio', 21.913080, -102.318240, NULL,
        '2026-11-19 16:00:00', '2026-11-21 08:00:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r5, 'creacion', NULL, 'pendiente', NULL, '2026-11-19 16:00:00'),
    (@i, @op, 'cambio_estado', 'pendiente', 'asignada', 'Se asigna al personal de mantenimiento.', '2026-11-21 08:00:00');

-- 13 · Plomería · en_proceso
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Sanitario averiado en Baños del edificio 4, planta baja',
        'El sanitario no descarga correctamente y está fuera de servicio.',
        @u, @c_plom, @op, 'en_proceso',
        'Baños del edificio 4, planta baja', 21.915710, -102.317980, NULL,
        '2026-11-18 10:00:00', '2026-11-20 15:00:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @u, 'creacion', NULL, 'pendiente', NULL, '2026-11-18 10:00:00'),
    (@i, @op, 'cambio_estado', 'pendiente', 'asignada', NULL, '2026-11-19 23:00:00'),
    (@i, @op, 'cambio_estado', 'asignada', 'en_proceso', NULL, '2026-11-20 15:00:00');

-- 14 · Plomería · finalizada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Sanitario averiado en Baños de la cafetería',
        'La taza del sanitario está quebrada y se sale el agua al usarlo.',
        @r7, @c_plom, @o2, 'finalizada',
        'Baños de la cafetería', 21.914120, -102.316610, 'Se reparó el mecanismo de descarga y se verificó el funcionamiento del sanitario.',
        '2026-10-03 10:45:00', '2026-10-10 16:45:00', '2026-10-10 16:45:00');
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r7, 'creacion', NULL, 'pendiente', NULL, '2026-10-03 10:45:00'),
    (@i, @o2, 'cambio_estado', 'pendiente', 'asignada', 'Se asigna al personal de mantenimiento.', '2026-10-04 04:45:00'),
    (@i, @o2, 'cambio_estado', 'asignada', 'en_proceso', NULL, '2026-10-06 06:45:00'),
    (@i, @o2, 'cambio_estado', 'en_proceso', 'finalizada', 'Se verificó con quien reportó.', '2026-10-10 16:45:00');

-- 15 · Plomería · pendiente
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Sanitario averiado en Baños del edificio 2, planta alta',
        'El sanitario no descarga correctamente y está fuera de servicio.',
        @r1, @c_plom, NULL, 'pendiente',
        'Baños del edificio 2, planta alta', 21.914640, -102.319130, NULL,
        '2026-11-14 16:40:00', '2026-11-14 16:40:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r1, 'creacion', NULL, 'pendiente', NULL, '2026-11-14 16:40:00');

-- 16 · Plomería · finalizada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Fuga de agua en Jardín central',
        'Hay un charco constante en el piso por una posible fuga en la tubería; el piso está resbaloso.',
        @u, @c_plom, @op, 'finalizada',
        'Jardín central', 21.914720, -102.317880, 'Se reparó la junta de la tubería y se secó el área afectada.',
        '2026-10-23 12:50:00', '2026-10-28 20:50:00', '2026-10-28 20:50:00');
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @u, 'creacion', NULL, 'pendiente', NULL, '2026-10-23 12:50:00'),
    (@i, @u, 'edicion', NULL, NULL, 'Se corrigió la ubicación del reporte.', '2026-10-23 14:09:00'),
    (@i, @op, 'cambio_estado', 'pendiente', 'asignada', 'Asignada para revisión esta semana.', '2026-10-24 22:50:00'),
    (@i, @op, 'cambio_estado', 'asignada', 'en_proceso', 'Personal de mantenimiento trabajando en la reparación.', '2026-10-26 11:50:00'),
    (@i, @op, 'cambio_estado', 'en_proceso', 'finalizada', 'Se verificó con quien reportó.', '2026-10-28 20:50:00');

-- 17 · Plomería · asignada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Fuga de agua en Estacionamiento norte',
        'Sale agua por una junta del tubo y ya se formó un charco grande.',
        @r3, @c_plom, @op, 'asignada',
        'Estacionamiento norte', 21.916340, -102.318870, NULL,
        '2026-10-26 08:10:00', '2026-10-27 17:10:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r3, 'creacion', NULL, 'pendiente', NULL, '2026-10-26 08:10:00'),
    (@i, @op, 'cambio_estado', 'pendiente', 'asignada', NULL, '2026-10-27 17:10:00');

-- 18 · Plomería · cancelada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Poca presión de agua en Edificio 7, planta baja',
        'El agua sale con muy poca presión y tarda mucho en llenar; a ciertas horas del día no sale nada.',
        @r4, @c_plom, NULL, 'cancelada',
        'Edificio 7, planta baja', 21.913960, -102.317010, NULL,
        '2026-10-19 13:15:00', '2026-10-20 10:15:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r4, 'creacion', NULL, 'pendiente', NULL, '2026-10-19 13:15:00'),
    (@i, @op, 'cambio_estado', 'pendiente', 'cancelada', 'Cancelada: reporte duplicado.', '2026-10-20 10:15:00');

-- 19 · Mobiliario · finalizada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Silla rota en Aula 205, edificio 2',
        'La silla tiene la pata quebrada y es peligroso sentarse; hay que retirarla o repararla.',
        @u, @c_mob, @o1, 'finalizada',
        'Aula 205, edificio 2', 21.914520, -102.319020, 'Se reparó la pata de la silla con refuerzos y se verificó su estabilidad.',
        '2026-10-07 15:40:00', '2026-10-14 11:40:00', '2026-10-14 11:40:00');
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @u, 'creacion', NULL, 'pendiente', NULL, '2026-10-07 15:40:00'),
    (@i, @o1, 'cambio_estado', 'pendiente', 'asignada', NULL, '2026-10-09 06:40:00'),
    (@i, @o1, 'cambio_estado', 'asignada', 'en_proceso', 'Se inicia la revisión en el lugar.', '2026-10-12 02:40:00'),
    (@i, @o1, 'cambio_estado', 'en_proceso', 'finalizada', 'Se verificó con quien reportó.', '2026-10-14 11:40:00');

-- 20 · Mobiliario · pendiente
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Silla rota en Biblioteca, segundo piso',
        'Se rompió el respaldo de la silla y ya no se sostiene.',
        @r6, @c_mob, NULL, 'pendiente',
        'Biblioteca, segundo piso', 21.915330, -102.316880, NULL,
        '2026-11-24 09:45:00', '2026-11-24 09:45:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r6, 'creacion', NULL, 'pendiente', NULL, '2026-11-24 09:45:00');

-- 21 · Mobiliario · en_proceso
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Silla rota en Aula magna',
        'La silla tiene la pata quebrada y es peligroso sentarse; hay que retirarla o repararla.',
        @r7, @c_mob, @op, 'en_proceso',
        'Aula magna', 21.915120, -102.318870, NULL,
        '2026-11-14 16:20:00', '2026-11-17 13:20:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r7, 'creacion', NULL, 'pendiente', NULL, '2026-11-14 16:20:00'),
    (@i, @op, 'cambio_estado', 'pendiente', 'asignada', 'Se asigna al personal de mantenimiento.', '2026-11-16 00:20:00'),
    (@i, @op, 'cambio_estado', 'asignada', 'en_proceso', NULL, '2026-11-17 13:20:00');

-- 22 · Mobiliario · asignada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Mesa dañada en Laboratorio de física, edificio 6',
        'La mesa tiene la superficie despegada y una pata floja; se tambalea al escribir.',
        @u, @c_mob, @op, 'asignada',
        'Laboratorio de física, edificio 6', 21.916180, -102.316640, NULL,
        '2026-10-29 18:20:00', '2026-10-31 05:20:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @u, 'creacion', NULL, 'pendiente', NULL, '2026-10-29 18:20:00'),
    (@i, @op, 'cambio_estado', 'pendiente', 'asignada', 'Asignada para revisión esta semana.', '2026-10-31 05:20:00');

-- 23 · Mobiliario · pendiente
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Mesa dañada en Centro de idiomas',
        'La mesa está dañada de una esquina y se desprendió un pedazo de la cubierta.',
        @r2, @c_mob, NULL, 'pendiente',
        'Centro de idiomas', 21.913780, -102.318960, NULL,
        '2026-11-06 11:40:00', '2026-11-06 12:13:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r2, 'creacion', NULL, 'pendiente', NULL, '2026-11-06 11:40:00'),
    (@i, @r2, 'edicion', NULL, NULL, 'Se corrigió la ubicación del reporte.', '2026-11-06 12:13:00');

-- 24 · Mobiliario · en_proceso
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Puerta dañada en Oficina de servicios escolares',
        'La puerta no cierra bien porque se zafó una bisagra y quedó chueca.',
        @r3, @c_mob, @o2, 'en_proceso',
        'Oficina de servicios escolares', 21.914980, -102.316010, NULL,
        '2026-11-02 08:05:00', '2026-11-04 11:05:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r3, 'creacion', NULL, 'pendiente', NULL, '2026-11-02 08:05:00'),
    (@i, @o2, 'cambio_estado', 'pendiente', 'asignada', 'Asignada para revisión esta semana.', '2026-11-02 12:05:00'),
    (@i, @o2, 'cambio_estado', 'asignada', 'en_proceso', 'Se inicia la revisión en el lugar.', '2026-11-04 11:05:00');

-- 25 · Mobiliario · cancelada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Puerta dañada en Edificio 3, planta baja',
        'La manija de la puerta se rompió y no se puede abrir desde afuera.',
        @u, @c_mob, NULL, 'cancelada',
        'Edificio 3, planta baja', 21.914210, -102.317560, NULL,
        '2026-10-31 11:15:00', '2026-10-31 23:15:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @u, 'creacion', NULL, 'pendiente', NULL, '2026-10-31 11:15:00'),
    (@i, @op, 'cambio_estado', 'pendiente', 'cancelada', 'Cancelada: reporte duplicado.', '2026-10-31 23:15:00');

-- 26 · Mobiliario · pendiente
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Puerta que rechina en Aula 101, edificio 1',
        'La puerta rechina muy fuerte al abrirla y distrae durante las clases; se escucha en todo el pasillo.',
        @r5, @c_mob, NULL, 'pendiente',
        'Aula 101, edificio 1', 21.914820, -102.318420, NULL,
        '2026-11-19 10:00:00', '2026-11-19 10:00:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r5, 'creacion', NULL, 'pendiente', NULL, '2026-11-19 10:00:00');

-- 27 · Climatización · finalizada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Aire acondicionado sin funcionar en Aula magna',
        'El aire acondicionado no enfría y el lugar se pone muy caluroso por las tardes.',
        @r6, @c_clim, @op, 'finalizada',
        'Aula magna', 21.915120, -102.318870, 'Se limpió el equipo, se recargó el gas refrigerante y ya enfría correctamente.',
        '2026-09-18 18:45:00', '2026-09-24 05:45:00', '2026-09-24 05:45:00');
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r6, 'creacion', NULL, 'pendiente', NULL, '2026-09-18 18:45:00'),
    (@i, @op, 'cambio_estado', 'pendiente', 'asignada', NULL, '2026-09-19 06:45:00'),
    (@i, @op, 'cambio_estado', 'asignada', 'en_proceso', NULL, '2026-09-20 06:45:00'),
    (@i, @op, 'cambio_estado', 'en_proceso', 'finalizada', 'Trabajo concluido.', '2026-09-24 05:45:00');

-- 28 · Climatización · pendiente
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Aire acondicionado sin funcionar en Laboratorio de cómputo 2, edificio 4',
        'El aire acondicionado no enciende; el control manda señal pero el equipo no responde.',
        @u, @c_clim, NULL, 'pendiente',
        'Laboratorio de cómputo 2, edificio 4', 21.915870, -102.318110, NULL,
        '2026-11-26 12:05:00', '2026-11-26 12:05:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @u, 'creacion', NULL, 'pendiente', NULL, '2026-11-26 12:05:00');

-- 29 · Climatización · asignada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Aire acondicionado sin funcionar en Biblioteca, segundo piso',
        'El aire acondicionado no enfría y el lugar se pone muy caluroso por las tardes.',
        @r1, @c_clim, @o1, 'asignada',
        'Biblioteca, segundo piso', 21.915330, -102.316880, NULL,
        '2026-11-15 18:10:00', '2026-11-16 06:10:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r1, 'creacion', NULL, 'pendiente', NULL, '2026-11-15 18:10:00'),
    (@i, @o1, 'cambio_estado', 'pendiente', 'asignada', NULL, '2026-11-16 06:10:00');

-- 30 · Climatización · en_proceso
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Ventilador descompuesto en Aula 205, edificio 2',
        'El ventilador del techo no gira y hace un ruido de golpeteo al encenderlo.',
        @r2, @c_clim, @o2, 'en_proceso',
        'Aula 205, edificio 2', 21.914520, -102.319020, NULL,
        '2026-10-26 16:40:00', '2026-10-29 15:40:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r2, 'creacion', NULL, 'pendiente', NULL, '2026-10-26 16:40:00'),
    (@i, @o2, 'cambio_estado', 'pendiente', 'asignada', 'Se asigna al personal de mantenimiento.', '2026-10-27 20:40:00'),
    (@i, @o2, 'cambio_estado', 'asignada', 'en_proceso', 'Personal de mantenimiento trabajando en la reparación.', '2026-10-29 15:40:00');

-- 31 · Climatización · finalizada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Ventilador descompuesto en Sala de maestros, edificio 2',
        'El ventilador gira muy lento y se detiene después de unos minutos.',
        @u, @c_clim, @op, 'finalizada',
        'Sala de maestros, edificio 2', 21.914390, -102.319310, 'Se ajustó y lubricó el motor del ventilador; ya gira sin golpeteo.',
        '2026-09-24 08:05:00', '2026-09-30 07:05:00', '2026-09-30 07:05:00');
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @u, 'creacion', NULL, 'pendiente', NULL, '2026-09-24 08:05:00'),
    (@i, @op, 'cambio_estado', 'pendiente', 'asignada', 'Se asigna al personal de mantenimiento.', '2026-09-25 12:05:00'),
    (@i, @op, 'cambio_estado', 'asignada', 'en_proceso', 'En espera de una refacción para terminar.', '2026-09-26 01:05:00'),
    (@i, @op, 'cambio_estado', 'en_proceso', 'finalizada', 'Se verificó con quien reportó.', '2026-09-30 07:05:00');

-- 32 · Climatización · asignada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Rejilla de ventilación sucia en Edificio 4, planta alta',
        'La rejilla de ventilación está llena de polvo y casi no sale aire.',
        @r4, @c_clim, @op, 'asignada',
        'Edificio 4, planta alta', 21.915660, -102.317670, NULL,
        '2026-10-27 08:50:00', '2026-10-28 08:50:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r4, 'creacion', NULL, 'pendiente', NULL, '2026-10-27 08:50:00'),
    (@i, @r4, 'edicion', NULL, NULL, 'Se corrigió la ubicación del reporte.', '2026-10-27 10:05:00'),
    (@i, @op, 'cambio_estado', 'pendiente', 'asignada', NULL, '2026-10-28 08:50:00');

-- 33 · Climatización · pendiente
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Rejilla de ventilación sucia en Auditorio universitario',
        'La rejilla está sucia y con manchas oscuras; huele a polvo cuando funciona el aire.',
        @r5, @c_clim, NULL, 'pendiente',
        'Auditorio universitario', 21.915540, -102.319520, NULL,
        '2026-11-16 15:30:00', '2026-11-16 15:30:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r5, 'creacion', NULL, 'pendiente', NULL, '2026-11-16 15:30:00');

-- 34 · Climatización · en_proceso
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Ruido fuerte del aire acondicionado en Laboratorio de física, edificio 6',
        'El aire acondicionado hace un zumbido muy fuerte y no se escucha al profesor. El ruido cambia durante el día.',
        @u, @c_clim, @o2, 'en_proceso',
        'Laboratorio de física, edificio 6', 21.916180, -102.316640, NULL,
        '2026-10-17 15:45:00', '2026-10-21 20:45:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @u, 'creacion', NULL, 'pendiente', NULL, '2026-10-17 15:45:00'),
    (@i, @o2, 'cambio_estado', 'pendiente', 'asignada', NULL, '2026-10-19 07:45:00'),
    (@i, @o2, 'cambio_estado', 'asignada', 'en_proceso', 'Personal de mantenimiento trabajando en la reparación.', '2026-10-21 20:45:00');

-- 35 · Limpieza · finalizada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Bote de basura desbordado en Cafetería central',
        'El bote de basura está desbordado y hay residuos tirados alrededor; hace falta vaciarlo.',
        @r7, @c_limp, @o1, 'finalizada',
        'Cafetería central', 21.914050, -102.316420, 'Se vació el bote, se limpió el área y se programó su vaciado diario.',
        '2026-09-02 17:50:00', '2026-09-08 17:50:00', '2026-09-08 17:50:00');
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r7, 'creacion', NULL, 'pendiente', NULL, '2026-09-02 17:50:00'),
    (@i, @o1, 'cambio_estado', 'pendiente', 'asignada', 'Asignada para revisión esta semana.', '2026-09-03 10:50:00'),
    (@i, @o1, 'cambio_estado', 'asignada', 'en_proceso', 'En espera de una refacción para terminar.', '2026-09-05 11:50:00'),
    (@i, @o1, 'cambio_estado', 'en_proceso', 'finalizada', 'Reparación terminada y área revisada.', '2026-09-08 17:50:00');

-- 36 · Limpieza · pendiente
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Bote de basura desbordado en Cancha de usos múltiples',
        'El bote lleva días lleno y empieza a atraer insectos.',
        @r1, @c_limp, NULL, 'pendiente',
        'Cancha de usos múltiples', 21.912960, -102.316880, NULL,
        '2026-11-13 18:05:00', '2026-11-13 18:05:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r1, 'creacion', NULL, 'pendiente', NULL, '2026-11-13 18:05:00');

-- 37 · Limpieza · en_proceso
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Bote de basura desbordado en Pasillo del edificio 5',
        'El bote de basura está desbordado y hay residuos tirados alrededor; hace falta vaciarlo.',
        @u, @c_limp, @op, 'en_proceso',
        'Pasillo del edificio 5', 21.916020, -102.317240, NULL,
        '2026-11-07 14:00:00', '2026-11-11 02:00:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @u, 'creacion', NULL, 'pendiente', NULL, '2026-11-07 14:00:00'),
    (@i, @op, 'cambio_estado', 'pendiente', 'asignada', NULL, '2026-11-08 06:00:00'),
    (@i, @op, 'cambio_estado', 'asignada', 'en_proceso', 'Personal de mantenimiento trabajando en la reparación.', '2026-11-11 02:00:00');

-- 38 · Limpieza · asignada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Piso sucio en Entrada principal',
        'El piso quedó con lodo y manchas por la lluvia y no se ha limpiado en varios días.',
        @r3, @c_limp, @op, 'asignada',
        'Entrada principal', 21.913490, -102.319480, NULL,
        '2026-10-28 18:50:00', '2026-10-29 01:50:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r3, 'creacion', NULL, 'pendiente', NULL, '2026-10-28 18:50:00'),
    (@i, @op, 'cambio_estado', 'pendiente', 'asignada', 'Asignada para revisión esta semana.', '2026-10-29 01:50:00');

-- 39 · Limpieza · cancelada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Piso sucio en Edificio 3, planta baja',
        'El piso está muy sucio y pegajoso por un derrame que nadie limpió.',
        @r4, @c_limp, NULL, 'cancelada',
        'Edificio 3, planta baja', 21.914210, -102.317560, NULL,
        '2026-11-03 11:45:00', '2026-11-05 13:45:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r4, 'creacion', NULL, 'pendiente', NULL, '2026-11-03 11:45:00'),
    (@i, @op, 'cambio_estado', 'pendiente', 'cancelada', 'Cancelada por el usuario: ya se resolvió por otro medio.', '2026-11-05 13:45:00');

-- 40 · Limpieza · finalizada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Baño sin papel ni jabón en Baños del edificio 4, planta baja',
        'En el baño no hay papel ni jabón desde hace varios días.',
        @u, @c_limp, @o2, 'finalizada',
        'Baños del edificio 4, planta baja', 21.915710, -102.317980, 'Se repusieron papel y jabón y se acordó una revisión diaria.',
        '2026-08-31 18:50:00', '2026-09-05 22:50:00', '2026-09-05 22:50:00');
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @u, 'creacion', NULL, 'pendiente', NULL, '2026-08-31 18:50:00'),
    (@i, @o2, 'cambio_estado', 'pendiente', 'asignada', NULL, '2026-09-01 11:50:00'),
    (@i, @o2, 'cambio_estado', 'asignada', 'en_proceso', 'Personal de mantenimiento trabajando en la reparación.', '2026-09-04 06:50:00'),
    (@i, @o2, 'cambio_estado', 'en_proceso', 'finalizada', 'Reparación terminada y área revisada.', '2026-09-05 22:50:00');

-- 41 · Limpieza · pendiente
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Baño sin papel ni jabón en Baños de la cafetería',
        'Se terminó el papel y el dispensador de jabón está vacío.',
        @r6, @c_limp, NULL, 'pendiente',
        'Baños de la cafetería', 21.914120, -102.316610, NULL,
        '2026-11-11 14:20:00', '2026-11-11 15:29:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r6, 'creacion', NULL, 'pendiente', NULL, '2026-11-11 14:20:00'),
    (@i, @r6, 'edicion', NULL, NULL, 'Se corrigió la ubicación del reporte.', '2026-11-11 15:29:00');

-- 42 · Limpieza · pendiente
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Mal olor en Baños del edificio 2, planta alta',
        'Hay un mal olor fuerte en esta zona, parece de la coladera o de basura acumulada; se siente más por la tarde.',
        @r7, @c_limp, NULL, 'pendiente',
        'Baños del edificio 2, planta alta', 21.914640, -102.319130, NULL,
        '2026-11-22 09:40:00', '2026-11-22 09:40:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r7, 'creacion', NULL, 'pendiente', NULL, '2026-11-22 09:40:00');

-- 43 · Otros · finalizada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Vidrio roto en Aula 101, edificio 1',
        'Se rompió un vidrio de la ventana y hay pedazos que pueden lastimar a alguien.',
        @u, @c_otros, @op, 'finalizada',
        'Aula 101, edificio 1', 21.914820, -102.318420, 'Se retiraron los vidrios rotos y se colocó un vidrio nuevo.',
        '2026-09-17 10:30:00', '2026-09-24 15:30:00', '2026-09-24 15:30:00');
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @u, 'creacion', NULL, 'pendiente', NULL, '2026-09-17 10:30:00'),
    (@i, @op, 'cambio_estado', 'pendiente', 'asignada', 'Asignada para revisión esta semana.', '2026-09-18 01:30:00'),
    (@i, @op, 'cambio_estado', 'asignada', 'en_proceso', NULL, '2026-09-19 16:30:00'),
    (@i, @op, 'cambio_estado', 'en_proceso', 'finalizada', 'Se verificó con quien reportó.', '2026-09-24 15:30:00');

-- 44 · Otros · en_proceso
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Vidrio roto en Laboratorio de física, edificio 6',
        'El vidrio de la ventana está estrellado y a punto de caerse.',
        @r2, @c_otros, @o2, 'en_proceso',
        'Laboratorio de física, edificio 6', 21.916180, -102.316640, NULL,
        '2026-10-25 15:10:00', '2026-10-28 07:10:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r2, 'creacion', NULL, 'pendiente', NULL, '2026-10-25 15:10:00'),
    (@i, @o2, 'cambio_estado', 'pendiente', 'asignada', NULL, '2026-10-26 15:10:00'),
    (@i, @o2, 'cambio_estado', 'asignada', 'en_proceso', NULL, '2026-10-28 07:10:00');

-- 45 · Otros · asignada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Vidrio roto en Oficina de servicios escolares',
        'Se rompió un vidrio de la ventana y hay pedazos que pueden lastimar a alguien.',
        @r3, @c_otros, @o1, 'asignada',
        'Oficina de servicios escolares', 21.914980, -102.316010, NULL,
        '2026-10-31 16:50:00', '2026-11-01 13:50:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r3, 'creacion', NULL, 'pendiente', NULL, '2026-10-31 16:50:00'),
    (@i, @o1, 'cambio_estado', 'pendiente', 'asignada', 'Se asigna al personal de mantenimiento.', '2026-11-01 13:50:00');

-- 46 · Otros · finalizada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Humedad en la pared de Escaleras del edificio 6',
        'Hay una mancha de humedad que crece en la pared y la pintura ya se está desprendiendo.',
        @u, @c_otros, @op, 'finalizada',
        'Escaleras del edificio 6', 21.915980, -102.316210, 'Se selló la filtración y se resanó y pintó la pared.',
        '2026-09-08 11:00:00', '2026-09-13 23:00:00', '2026-09-13 23:00:00');
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @u, 'creacion', NULL, 'pendiente', NULL, '2026-09-08 11:00:00'),
    (@i, @op, 'cambio_estado', 'pendiente', 'asignada', 'Asignada para revisión esta semana.', '2026-09-08 20:00:00'),
    (@i, @op, 'cambio_estado', 'asignada', 'en_proceso', 'En espera de una refacción para terminar.', '2026-09-10 23:00:00'),
    (@i, @op, 'cambio_estado', 'en_proceso', 'finalizada', 'Reparación terminada y área revisada.', '2026-09-13 23:00:00');

-- 47 · Otros · finalizada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Humedad en la pared de Gimnasio universitario',
        'La pared tiene humedad y salitre; se nota más después de que llueve.',
        @r5, @c_otros, @op, 'finalizada',
        'Gimnasio universitario', 21.913210, -102.317930, 'Se selló la filtración y se resanó y pintó la pared.',
        '2026-10-23 10:00:00', '2026-10-27 06:00:00', '2026-10-27 06:00:00');
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r5, 'creacion', NULL, 'pendiente', NULL, '2026-10-23 10:00:00'),
    (@i, @op, 'cambio_estado', 'pendiente', 'asignada', 'Se asigna al personal de mantenimiento.', '2026-10-24 12:00:00'),
    (@i, @op, 'cambio_estado', 'asignada', 'en_proceso', 'Personal de mantenimiento trabajando en la reparación.', '2026-10-25 20:00:00'),
    (@i, @op, 'cambio_estado', 'en_proceso', 'finalizada', 'Reparación terminada y área revisada.', '2026-10-27 06:00:00');

-- 48 · Otros · cancelada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Humedad en la pared de Aula magna',
        'Hay una mancha de humedad que crece en la pared y la pintura ya se está desprendiendo.',
        @r6, @c_otros, NULL, 'cancelada',
        'Aula magna', 21.915120, -102.318870, NULL,
        '2026-09-29 16:15:00', '2026-10-01 09:15:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r6, 'creacion', NULL, 'pendiente', NULL, '2026-09-29 16:15:00'),
    (@i, @r6, 'cambio_estado', 'pendiente', 'cancelada', 'Cancelada: reporte duplicado.', '2026-10-01 09:15:00');

-- 49 · Otros · asignada
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Piso dañado en Entrada principal',
        'El piso está levantado y roto; hay riesgo de tropiezos.',
        @u, @c_otros, @o1, 'asignada',
        'Entrada principal', 21.913490, -102.319480, NULL,
        '2026-11-21 10:05:00', '2026-11-22 06:05:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @u, 'creacion', NULL, 'pendiente', NULL, '2026-11-21 10:05:00'),
    (@i, @o1, 'cambio_estado', 'pendiente', 'asignada', 'Se asigna al personal de mantenimiento.', '2026-11-22 06:05:00');

-- 50 · Otros · en_proceso
INSERT INTO incidencias (titulo, descripcion, id_usuario, id_categoria, id_operador, estado,
                         ubicacion_texto, latitud, longitud, solucion_descripcion,
                         fecha_creacion, fecha_actualizacion, fecha_finalizacion)
VALUES ('Piso dañado en Estacionamiento norte',
        'Hay losetas flojas y rotas que se mueven al pisarlas.',
        @r1, @c_otros, @o2, 'en_proceso',
        'Estacionamiento norte', 21.916340, -102.318870, NULL,
        '2026-11-02 10:05:00', '2026-11-05 01:05:00', NULL);
SET @i = LAST_INSERT_ID();
INSERT INTO historial (id_incidencia, id_usuario, accion, estado_anterior, estado_nuevo, comentario, fecha) VALUES
    (@i, @r1, 'creacion', NULL, 'pendiente', NULL, '2026-11-02 10:05:00'),
    (@i, @o2, 'cambio_estado', 'pendiente', 'asignada', 'Asignada para revisión esta semana.', '2026-11-02 17:05:00'),
    (@i, @o2, 'cambio_estado', 'asignada', 'en_proceso', 'Personal de mantenimiento trabajando en la reparación.', '2026-11-05 01:05:00');

COMMIT;

-- Comprobación rápida (ejecutar después de la carga):
-- SELECT estado, COUNT(*) FROM incidencias GROUP BY estado;
-- SELECT COUNT(*) FROM incidencias;   -- debe haber al menos 50
-- SELECT titulo, ubicacion_texto FROM incidencias WHERE titulo LIKE '%Plomería%' OR titulo LIKE '%Climatización%' LIMIT 5;