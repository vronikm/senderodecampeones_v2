-- =====================================================================
-- Preparar una copia de producción restaurada en la PC para hacer pruebas
-- =====================================================================
-- QUE PROBLEMA RESUELVE
--
-- Una copia de producción restaurada en WAMP no sirve tal cual para probar:
--
--   · Las vistas llegan con DEFINER=`digitech`@`localhost`, el usuario MySQL
--     del hosting, que en la PC no existe. insights_v_asistencia_dia es SQL
--     SECURITY DEFINER: cualquier consulta que la use falla con «1449 The
--     user specified as a definer does not exist». El 2026-12-05 eso tumbaba
--     13 pantallas (perfil de Alumno, Pagos, Asistencia, Cobranza…) y
--     parecía un fallo del código que se quería probar.
--   · La facturación electrónica llega en ambiente 2 (Producción): una
--     factura de prueba iría al SRI real con la numeración real.
--
-- QUE HACE
--
--   1. Recrea cada vista cuyo DEFINER no sea el usuario actual, con el MISMO
--      SQL, la misma seguridad (DEFINER/INVOKER) y ALGORITHM=UNDEFINED (el
--      que tienen todas). Sólo cambia el dueño.
--   2. Pone la facturación electrónica en ambiente 1 (Pruebas).
--   3. Muestra el estado de la base: si aún le faltan CHECK o claves
--      foráneas, dice que se ejecute reparar_restauracion_phpmyadmin.sql.
--
-- No toca datos (salvo el ambiente del SRI) y SE PUEDE REPETIR: lo que ya
-- está bien no se cambia.
--
-- NUNCA EN PRODUCCION. Se detiene si el servidor MySQL no es de Windows (el
-- hosting es Linux; WAMP, Windows). En producción el ambiente debe seguir en
-- Producción y las vistas, a nombre de su usuario.
--
-- Los correos no necesitan nada: en WAMP mail() apunta a localhost:25, donde
-- no hay servidor, y la copia trae el SMTP propio desactivado.
--
-- USO (copia nueva):  reparar_restauracion_phpmyadmin.sql  y luego este.
-- En phpMyAdmin, con la base abierta o con «USE nombre_de_la_base;» como
-- primera línea. Con la consola:  mysql -u root BASE < preparar_copia_local.sql
-- =====================================================================
SET NAMES utf8mb4;

-- La base, como en la 094: si phpMyAdmin deja information_schema como base
-- activa, la única base DigiSports visible; si hay varias, se detiene.
SET @db := DATABASE();
SET @db := IF(@db IS NULL OR @db = 'information_schema',
    (SELECT IF(COUNT(DISTINCT TABLE_SCHEMA) = 1, MIN(TABLE_SCHEMA), NULL)
       FROM information_schema.TABLES WHERE TABLE_NAME = 'seguridad_rol_modulo'),
    @db);
SET @sql := IF(@db IS NULL,
    'SELECT * FROM information_schema.`DETENIDO_escriba_USE_nombre_de_la_base_en_la_primera_linea`',
    IF(@@version_compile_os NOT LIKE 'Win%',
       'SELECT * FROM information_schema.`DETENIDO_esto_es_solo_para_la_copia_en_la_PC_no_para_produccion`',
       IF((SELECT COUNT(*) FROM information_schema.TABLES WHERE BINARY TABLE_SCHEMA = BINARY @db AND TABLE_NAME = 'seguridad_rol_modulo') = 0,
          'SELECT * FROM information_schema.`DETENIDO_no_es_una_base_DigiSports`', 'DO 0')));
PREPARE st FROM @sql; EXECUTE st; DEALLOCATE PREPARE st;

/* ---------- 1. Vistas a nombre del usuario actual ----------
   Cada bloque toma la primera vista que aún tenga otro dueño y la recrea.
   Diez bloques: Sendero tiene 3 vistas. Si hubiera más, la comprobación de
   abajo lo dice; se vuelve a ejecutar. */

SET @vistas_ajenas_antes := (SELECT COUNT(*) FROM information_schema.VIEWS
    WHERE BINARY TABLE_SCHEMA = BINARY @db AND BINARY DEFINER <> BINARY CURRENT_USER());

SET @sql := (SELECT CONCAT('CREATE OR REPLACE ALGORITHM=UNDEFINED DEFINER=CURRENT_USER SQL SECURITY ', SECURITY_TYPE,
                           ' VIEW `', @db, '`.`', TABLE_NAME, '` AS ', VIEW_DEFINITION,
                           IF(CHECK_OPTION <> 'NONE', CONCAT(' WITH ', CHECK_OPTION, ' CHECK OPTION'), ''))
               FROM information_schema.VIEWS
              WHERE BINARY TABLE_SCHEMA = BINARY @db AND BINARY DEFINER <> BINARY CURRENT_USER()
              ORDER BY TABLE_NAME LIMIT 1);
SET @sql := COALESCE(@sql, 'DO 0');
PREPARE st FROM @sql; EXECUTE st; DEALLOCATE PREPARE st;

SET @sql := (SELECT CONCAT('CREATE OR REPLACE ALGORITHM=UNDEFINED DEFINER=CURRENT_USER SQL SECURITY ', SECURITY_TYPE,
                           ' VIEW `', @db, '`.`', TABLE_NAME, '` AS ', VIEW_DEFINITION,
                           IF(CHECK_OPTION <> 'NONE', CONCAT(' WITH ', CHECK_OPTION, ' CHECK OPTION'), ''))
               FROM information_schema.VIEWS
              WHERE BINARY TABLE_SCHEMA = BINARY @db AND BINARY DEFINER <> BINARY CURRENT_USER()
              ORDER BY TABLE_NAME LIMIT 1);
SET @sql := COALESCE(@sql, 'DO 0');
PREPARE st FROM @sql; EXECUTE st; DEALLOCATE PREPARE st;

SET @sql := (SELECT CONCAT('CREATE OR REPLACE ALGORITHM=UNDEFINED DEFINER=CURRENT_USER SQL SECURITY ', SECURITY_TYPE,
                           ' VIEW `', @db, '`.`', TABLE_NAME, '` AS ', VIEW_DEFINITION,
                           IF(CHECK_OPTION <> 'NONE', CONCAT(' WITH ', CHECK_OPTION, ' CHECK OPTION'), ''))
               FROM information_schema.VIEWS
              WHERE BINARY TABLE_SCHEMA = BINARY @db AND BINARY DEFINER <> BINARY CURRENT_USER()
              ORDER BY TABLE_NAME LIMIT 1);
SET @sql := COALESCE(@sql, 'DO 0');
PREPARE st FROM @sql; EXECUTE st; DEALLOCATE PREPARE st;

SET @sql := (SELECT CONCAT('CREATE OR REPLACE ALGORITHM=UNDEFINED DEFINER=CURRENT_USER SQL SECURITY ', SECURITY_TYPE,
                           ' VIEW `', @db, '`.`', TABLE_NAME, '` AS ', VIEW_DEFINITION,
                           IF(CHECK_OPTION <> 'NONE', CONCAT(' WITH ', CHECK_OPTION, ' CHECK OPTION'), ''))
               FROM information_schema.VIEWS
              WHERE BINARY TABLE_SCHEMA = BINARY @db AND BINARY DEFINER <> BINARY CURRENT_USER()
              ORDER BY TABLE_NAME LIMIT 1);
SET @sql := COALESCE(@sql, 'DO 0');
PREPARE st FROM @sql; EXECUTE st; DEALLOCATE PREPARE st;

SET @sql := (SELECT CONCAT('CREATE OR REPLACE ALGORITHM=UNDEFINED DEFINER=CURRENT_USER SQL SECURITY ', SECURITY_TYPE,
                           ' VIEW `', @db, '`.`', TABLE_NAME, '` AS ', VIEW_DEFINITION,
                           IF(CHECK_OPTION <> 'NONE', CONCAT(' WITH ', CHECK_OPTION, ' CHECK OPTION'), ''))
               FROM information_schema.VIEWS
              WHERE BINARY TABLE_SCHEMA = BINARY @db AND BINARY DEFINER <> BINARY CURRENT_USER()
              ORDER BY TABLE_NAME LIMIT 1);
SET @sql := COALESCE(@sql, 'DO 0');
PREPARE st FROM @sql; EXECUTE st; DEALLOCATE PREPARE st;

SET @sql := (SELECT CONCAT('CREATE OR REPLACE ALGORITHM=UNDEFINED DEFINER=CURRENT_USER SQL SECURITY ', SECURITY_TYPE,
                           ' VIEW `', @db, '`.`', TABLE_NAME, '` AS ', VIEW_DEFINITION,
                           IF(CHECK_OPTION <> 'NONE', CONCAT(' WITH ', CHECK_OPTION, ' CHECK OPTION'), ''))
               FROM information_schema.VIEWS
              WHERE BINARY TABLE_SCHEMA = BINARY @db AND BINARY DEFINER <> BINARY CURRENT_USER()
              ORDER BY TABLE_NAME LIMIT 1);
SET @sql := COALESCE(@sql, 'DO 0');
PREPARE st FROM @sql; EXECUTE st; DEALLOCATE PREPARE st;

SET @sql := (SELECT CONCAT('CREATE OR REPLACE ALGORITHM=UNDEFINED DEFINER=CURRENT_USER SQL SECURITY ', SECURITY_TYPE,
                           ' VIEW `', @db, '`.`', TABLE_NAME, '` AS ', VIEW_DEFINITION,
                           IF(CHECK_OPTION <> 'NONE', CONCAT(' WITH ', CHECK_OPTION, ' CHECK OPTION'), ''))
               FROM information_schema.VIEWS
              WHERE BINARY TABLE_SCHEMA = BINARY @db AND BINARY DEFINER <> BINARY CURRENT_USER()
              ORDER BY TABLE_NAME LIMIT 1);
SET @sql := COALESCE(@sql, 'DO 0');
PREPARE st FROM @sql; EXECUTE st; DEALLOCATE PREPARE st;

SET @sql := (SELECT CONCAT('CREATE OR REPLACE ALGORITHM=UNDEFINED DEFINER=CURRENT_USER SQL SECURITY ', SECURITY_TYPE,
                           ' VIEW `', @db, '`.`', TABLE_NAME, '` AS ', VIEW_DEFINITION,
                           IF(CHECK_OPTION <> 'NONE', CONCAT(' WITH ', CHECK_OPTION, ' CHECK OPTION'), ''))
               FROM information_schema.VIEWS
              WHERE BINARY TABLE_SCHEMA = BINARY @db AND BINARY DEFINER <> BINARY CURRENT_USER()
              ORDER BY TABLE_NAME LIMIT 1);
SET @sql := COALESCE(@sql, 'DO 0');
PREPARE st FROM @sql; EXECUTE st; DEALLOCATE PREPARE st;

SET @sql := (SELECT CONCAT('CREATE OR REPLACE ALGORITHM=UNDEFINED DEFINER=CURRENT_USER SQL SECURITY ', SECURITY_TYPE,
                           ' VIEW `', @db, '`.`', TABLE_NAME, '` AS ', VIEW_DEFINITION,
                           IF(CHECK_OPTION <> 'NONE', CONCAT(' WITH ', CHECK_OPTION, ' CHECK OPTION'), ''))
               FROM information_schema.VIEWS
              WHERE BINARY TABLE_SCHEMA = BINARY @db AND BINARY DEFINER <> BINARY CURRENT_USER()
              ORDER BY TABLE_NAME LIMIT 1);
SET @sql := COALESCE(@sql, 'DO 0');
PREPARE st FROM @sql; EXECUTE st; DEALLOCATE PREPARE st;

SET @sql := (SELECT CONCAT('CREATE OR REPLACE ALGORITHM=UNDEFINED DEFINER=CURRENT_USER SQL SECURITY ', SECURITY_TYPE,
                           ' VIEW `', @db, '`.`', TABLE_NAME, '` AS ', VIEW_DEFINITION,
                           IF(CHECK_OPTION <> 'NONE', CONCAT(' WITH ', CHECK_OPTION, ' CHECK OPTION'), ''))
               FROM information_schema.VIEWS
              WHERE BINARY TABLE_SCHEMA = BINARY @db AND BINARY DEFINER <> BINARY CURRENT_USER()
              ORDER BY TABLE_NAME LIMIT 1);
SET @sql := COALESCE(@sql, 'DO 0');
PREPARE st FROM @sql; EXECUTE st; DEALLOCATE PREPARE st;

/* ---------- 2. Facturación electrónica en Pruebas ---------- */

SET @cambio_sri := 0;
SET @sql := IF((SELECT COUNT(*) FROM information_schema.TABLES WHERE BINARY TABLE_SCHEMA = BINARY @db AND TABLE_NAME = 'facturas_electronicas_config') = 1,
    CONCAT('UPDATE `', @db, '`.facturas_electronicas_config SET ambiente = 1 WHERE ambiente <> 1'), 'DO 0');
PREPARE st FROM @sql; EXECUTE st; SET @cambio_sri := GREATEST(ROW_COUNT(), 0); DEALLOCATE PREPARE st;

SET @ambiente := NULL;
SET @sql := IF((SELECT COUNT(*) FROM information_schema.TABLES WHERE BINARY TABLE_SCHEMA = BINARY @db AND TABLE_NAME = 'facturas_electronicas_config') = 1,
    CONCAT('SELECT GROUP_CONCAT(DISTINCT ambiente) INTO @ambiente FROM `', @db, '`.facturas_electronicas_config'), 'DO 0');
PREPARE st FROM @sql; EXECUTE st; DEALLOCATE PREPARE st;

/* ---------- 3. Estado de la base ----------
   SELECT normal: phpMyAdmin no sabe mostrar el resultado de un EXECUTE.
   Una copia de Sendero sana: todo InnoDB, 95 claves foráneas y 22 CHECK. */

SELECT x.base, x.vistas_antes - x.vistas_de_otro_dueno AS vistas_recreadas, x.vistas_de_otro_dueno,
       x.tablas_no_innodb, x.claves_foraneas, x.checks, x.ambiente_sri, x.sri_pasado_a_pruebas,
       CASE WHEN x.vistas_de_otro_dueno > 0 THEN 'Quedan vistas de otro dueño: ejecute este archivo otra vez'
            WHEN x.tablas_no_innodb > 0 OR x.claves_foraneas < 95 OR x.checks < 22
                 THEN 'Falta reparar: ejecute reparar_restauracion_phpmyadmin.sql y luego este otra vez'
            WHEN x.ambiente_sri <> '1' THEN 'Revise el ambiente del SRI: debe ser 1 (Pruebas)'
            ELSE 'LISTA PARA PRUEBAS' END AS estado
  FROM (SELECT @db AS base,
               @vistas_ajenas_antes AS vistas_antes,
               (SELECT COUNT(*) FROM information_schema.VIEWS
                 WHERE BINARY TABLE_SCHEMA = BINARY @db AND BINARY DEFINER <> BINARY CURRENT_USER()) AS vistas_de_otro_dueno,
               (SELECT COUNT(*) FROM information_schema.TABLES
                 WHERE BINARY TABLE_SCHEMA = BINARY @db AND TABLE_TYPE = 'BASE TABLE' AND ENGINE <> 'InnoDB') AS tablas_no_innodb,
               (SELECT COUNT(*) FROM information_schema.REFERENTIAL_CONSTRAINTS
                 WHERE BINARY CONSTRAINT_SCHEMA = BINARY @db) AS claves_foraneas,
               (SELECT COUNT(*) FROM information_schema.TABLE_CONSTRAINTS
                 WHERE BINARY CONSTRAINT_SCHEMA = BINARY @db AND CONSTRAINT_TYPE = 'CHECK') AS checks,
               COALESCE(@ambiente, 'sin facturación') AS ambiente_sri,
               @cambio_sri AS sri_pasado_a_pruebas) x;
