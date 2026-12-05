# Migración de Sendero de Campeones (v1) a DigiSports

Convierte una copia de la base de Sendero de Campeones v1 en una base
DigiSports. Ensayada el 2026-11-04 sobre `digitech_migra_senderocampeones`,
copia de `digitech_senderocampeones`. La base de origen nunca se toca: se
trabaja sobre una copia.

Variante de `../migracion_champions/` (SoccerEasy → DigiSports). Usa sus
archivos genéricos y sustituye solo los que llevan decisiones de Champions.

## Por qué no sirve tal cual la cadena de Champions

Sendero v1 es SoccerEasy **más exactamente las nueve tablas** que crea
`000_previo_champions.sql` (consentimientos, `carnet_configuracion` y las siete
de facturación electrónica), ya con datos propios. Comparado columna a columna
el 2026-11-04:

| tabla | diferencia con el 000 de Champions |
|---|---|
| `alumno_consentimiento`, `carnet_configuracion`, `facturas_electronicas_certificado`, `_detalle`, `_forma_pago`, `_pagos`, `_secuenciales` | idénticas |
| `facturas_electronicas` | + `factura_origen_id`, `reemplazada_por_id`, `reemplazo_motivo`, `reemplazo_confirmado_at`, `reemplazo_confirmado_by` (reemplazo por SECUENCIAL REGISTRADO, v1). Se conservan; DigiSports no las usa |
| `facturas_electronicas_config` | + `servicio_activo`, `mantenimiento_mensaje`, `ruc_proveedor`, `etiqueta_ruc_proveedor`. La `071` las da por existentes y no las repite |

Además ya no tenía `facturacion_factura(_pago)` y `torneo_equipo.equipo_categoria`
ya era `VARCHAR(50)`.

Por eso `aplicar_migracion.sh` de Champions se niega (la base ya tiene
`facturas_electronicas`) y su `pre_retirar_residuos_qa.sql` **borraría**
`carnet_configuracion`. No usarlos con Sendero.

## Qué cambia respecto a Champions

| paso | Sendero |
|---|---|
| `pre_retirar_residuos_qa` | **no se aplica** (borra `carnet_configuracion`; Sendero no tiene residuos QA) |
| `000` | `000_previo_sendero.sql`: solo `alumno_repreid` admite NULL (para la `008`) |
| `001`–`064` | iguales, con `014`, `015` y `041` de `migracion_champions/` |
| `065` | `065_ajustes_sendero.sql`: **no** quita Facturación al Administrador (Sendero factura), logo de Sendero, y cuelga los menús 43/44 que Sendero ya tenía del grupo 927 «Inscripción Online» |
| `066` | la de Champions (genérica) |
| `067` | `067_tarjeta_cumple_sendero.sql`: el marco y las medidas de la tarjeta de cumpleaños de Sendero v1 (franja verde #054017) |
| `068` | **no se aplica** (corrige un pago de Champions) |
| `069`–`083` | las de Champions (genéricas, repetibles) |
| `082` | `082_ver_asistencias_sendero.sql`: menú «Ver asistencias» (`asistenciaList`) bajo «Asistencia alumnos», con permiso de ver y exportar para el Administrador. Los `08x_*_sendero.sql` siguientes entran solos en la cadena |
| `084` | `084_secuencial_por_ambiente_sendero.sql`: pruebas y producción numeran por separado: columna `ambiente` en `facturas_electronicas_secuenciales` y el ambiente en la clave única del número (Fútbol y League). El siguiente secuencial de cada ambiente se define en Core › Puntos de emisión. Repetible |
| `085` | `085_posicion_juego_alumno_sendero.sql`: posición de juego preferida del alumno (catálogo `posicion_juego`). Los alumnos sin posición quedan en «No definido» (`3ND`), que pasa a ser el valor por defecto de `alumno_posicionid`. Repetible |

Sendero tiene el rol 6 «Asistente» (como barcelona). No choca con la `029`,
que crea «Árbitro» y «Oficial de mesa» por nombre, con id automático.

## Un solo comando

```bash
MYSQL=/ruta/a/mysql MYSQL_OPTS="-u USUARIO -pCLAVE" \
  ds_core/database/migracion_sendero/aplicar_migracion.sh BASE
```

86 archivos, se detiene en el primer error. Antes de empezar exige que `BASE`
sea Sendero v1 **sin migrar** (tiene `facturas_electronicas` y no tiene
`cumple_plantilla`). Para phpMyAdmin: `--generar ARCHIVO.sql`; ese archivo
empieza con la misma comprobación en SQL y, si la base no sirve, se detiene
con un error que lo dice (`DETENIDO_esta_base_ya_esta_migrada…`,
`DETENIDO_no_es_copia_de_Sendero_v1…`) sin aplicar nada.

## Orden completo

1. Crear la base vacía:
   ```sql
   CREATE DATABASE nombre CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
   ```
2. Restaurar el volcado de Sendero v1 con `SET default_storage_engine=InnoDB;
   SET FOREIGN_KEY_CHECKS=0;` al principio y `SET FOREIGN_KEY_CHECKS=1;` al final.
3. `aplicar_migracion.sh BASE`.
4. Comprobar (abajo).
5. Llevarla al hosting (siguiente apartado).

## Llevarla a producción

En el hosting no hay `SUPER`: un volcado con `DEFINER=root@localhost` falla
al crear las vistas (`#1227 - Acceso negado… SUPER or SET_USER_ID`). El
*Exportar* de phpMyAdmin siempre lo escribe y, además (5.2.3, comprobado el
2026-11-23), en las 17 tablas de Arena y League que tienen restricciones
`CHECK` **omite el `CHECK` y el `ENGINE=InnoDB`**: se crean con el motor por
defecto del servidor (MyISAM en WAMP) y la restauración falla en las claves
foráneas (`#1824 Failed to open the referenced table 'dsl_partido'`). Quitar
el `DEFINER` a ese archivo no basta. El volcado se hace así:

```bash
mysqldump -u root --default-character-set=utf8mb4 --single-transaction \
  --skip-triggers --no-tablespaces --set-gtid-purged=OFF BASE \
  | sed -E 's/DEFINER=`[^`]+`@`[^`]+`//g; s/SQL SECURITY DEFINER/SQL SECURITY INVOKER/g' \
  > sendero_produccion.sql
```

Comprobado el 2026-11-09 y el 2026-11-23: se restaura sin errores con un
usuario que solo tiene permisos sobre su base, aun con MyISAM como motor por
defecto (106 tablas InnoDB, 3 vistas que responden, 94 claves foráneas y 22
`CHECK`, igual que el origen).

1. **Congelar Sendero v1** desde el momento de la copia: lo que se registre
   después no estará en la base nueva.
2. Migrar la copia **limpia** (pasos 1 a 4). No hacer pruebas sobre la base
   que va a subir: una factura de ensayo, un correo cambiado o el ambiente
   SRI en pruebas viajan a producción. Si hubo pruebas, repetir desde la copia.
3. Volcar sin `DEFINER` (arriba) e importar en la base del hosting **vacía**.
4. Copiar los archivos de «Archivos fuera de la base» y `ds_core/config/secrets.php`.
5. En el sistema ya publicado, comprobar en Core › Facturación electrónica
   que el ambiente sea **Producción** y en Core › Puntos de emisión que el
   próximo número de producción siga al último autorizado en el SRI.

Alternativa sin volcado: `aplicar_migracion.sh --generar ARCHIVO.sql` e
importarlo en phpMyAdmin sobre la copia de v1 restaurada en el hosting. Las
vistas las crea el usuario que importa, así que no hay `DEFINER` que quitar.

### Si ya se restauró con el Exportar de phpMyAdmin

Le pasó a la COPIA LOCAL de producción del 2026-11-27, no a producción: el
archivo exportado traía las 94 claves foráneas y ninguna tabla en MyISAM,
pero sin `ENGINE` ni `CHECK` en 17 tablas. Al importarlo en WAMP (motor
por defecto MyISAM) esas tablas se crearon en MyISAM y la importación se
cortó en las claves: quedaron 11 de 95 claves y 0 de 22 `CHECK`, con los
datos completos. En un servidor con InnoDB por defecto sólo se pierden los
`CHECK`. Sin claves foráneas la base acepta, por ejemplo, un pago de un
alumno que no existe.

Para saber si una base lo necesita, en phpMyAdmin, poniendo el nombre de
la base. Con `DATABASE()` todo da 0: al nombrar `information_schema`,
phpMyAdmin cambia a esa base (como se explica en la 094).

```sql
SELECT ENGINE, COUNT(*) FROM information_schema.TABLES
 WHERE TABLE_SCHEMA = 'NOMBRE_DE_LA_BASE' AND TABLE_TYPE = 'BASE TABLE' GROUP BY ENGINE;
SELECT COUNT(*) AS claves_foraneas FROM information_schema.REFERENTIAL_CONSTRAINTS
 WHERE CONSTRAINT_SCHEMA = 'NOMBRE_DE_LA_BASE';
SELECT COUNT(*) AS checks FROM information_schema.TABLE_CONSTRAINTS
 WHERE CONSTRAINT_SCHEMA = 'NOMBRE_DE_LA_BASE' AND CONSTRAINT_TYPE = 'CHECK';
```

Sana: todo InnoDB, 95 claves (94 antes de la 096) y 22 `CHECK`.

`reparar_restauracion_phpmyadmin.sql` lo corrige sobre la base en uso, sin
tocar datos: pasa a InnoDB lo que debe serlo y crea las claves foráneas y
los `CHECK` que falten. Se puede repetir. Generado comparando con una base
migrada desde cero con esta cadena; en la copia de producción dejó motores,
columnas, índices, claves y `CHECK` idénticos a esa base. Si una clave falla
por un dato huérfano, se detiene ahí sin perder lo hecho: corregir el dato y
volver a ejecutar.

### Copia de producción en la PC para pruebas

Una copia de producción restaurada en WAMP, por ejemplo en
`digitech_migra_senderocampeones`, necesita dos ajustes además de la
reparación de arriba:

- **Las vistas llegan a nombre de `digitech`@`localhost`**, el usuario del
  hosting, que en la PC no existe. `insights_v_asistencia_dia` corre con los
  permisos de su dueño, así que todo lo que la usa falla con `1449 The user
  specified as a definer does not exist`. El 2026-12-05 eso tumbaba 13
  pantallas (perfil de Alumno, Pagos, Asistencia, Cobranza…) y parecía un
  error del código que se quería probar.
- **La facturación electrónica llega en Producción**: una factura de prueba
  iría al SRI real con la numeración real.

En la PC, con la copia recién restaurada:

1. `reparar_restauracion_phpmyadmin.sql`: los `CHECK`, las claves y el motor
   InnoDB.
2. `preparar_copia_local.sql`: recrea las vistas a nombre del usuario actual,
   con el mismo SQL y la misma seguridad, y pone el SRI en Pruebas. Termina
   con una fila de estado que debe decir **LISTA PARA PRUEBAS**. Si dice que
   falta reparar, hay que correr el paso 1 y repetir este.

Los dos se pueden repetir y no tocan datos; `preparar_copia_local.sql` sólo
cambia el ambiente del SRI. **Nunca en producción:** `preparar_copia_local.sql`
se detiene si el servidor MySQL no es de Windows (el hosting es Linux).
Probados el 2026-12-05 sobre la copia de ese día: la base preparada por los
scripts quedó igual, tabla por tabla, a la preparada a mano, y las 46
pantallas principales cargan sin errores.

Los correos no necesitan ajuste: en WAMP `mail()` apunta a `localhost:25`,
donde no hay servidor, y la copia trae el SMTP propio desactivado. La firma
queda `SIN_CLAVE` mientras la PC no tenga el `.cryptokey.php` de producción
(ver «Archivos fuera de la base»). La copia tiene datos reales de alumnos
menores y representantes: no debe salir de la PC (LOPDP).

### Migraciones posteriores en una base ya migrada

`aplicar_migracion.sh` sólo trabaja sobre v1 sin migrar. Las migraciones
comunes nuevas (`ds_core/database/0NN_*.sql`, todas repetibles) se ejecutan
una a una en phpMyAdmin, con la base de la escuela abierta, en orden de
número.

El phpMyAdmin del hosting (MySQL 8.0.37, 2026-11-27) ejecuta el lote
entero con `information_schema` como base activa si alguna sentencia la
nombra: ahí `DATABASE()` devuelve `information_schema` aunque se haya
abierto la escuela, y la 094 y la 096 no aplicaban nada. Desde entonces
(092, 094, 096, 105, 106 y la reparación) usan la única base DigiSports visible; como
la cuenta del hosting ve las bases de todas las escuelas, se detienen con
`DETENIDO_escriba_USE_nombre_de_la_base_en_la_primera_linea`. Entonces se
agrega como primera línea, por ejemplo:

```sql
USE digitech_senderocampeones;
```

Producción, 2026-11-27: faltaban **093** (Insights › Ingresos del
mes), **094** (bloque y banco de los egresos) y **096** (código interno para
una sede «PERSONALIZADO»; Sendero no tiene ninguna, sólo añade columnas).
Orden: 093, 094 y 096. `reparar_restauracion_phpmyadmin.sql` sólo si las
consultas de arriba muestran algo distinto de una base sana; sobre una base
sana no hace nada.

Después, **105** (mes de cada pago de honorarios) y **106** (asistencia por
sesión), en ese orden y **antes** de subir el código que las usa (Honorarios
y Asistencia leen sus columnas). La 106 termina con `marcas_antes` y
`marcas_despues`: deben ser iguales. Probadas el 2026-12-01 sobre copias de
tres bases (primera vez y repetidas): sin errores y sin perder marcas.

Si una migración se corta con `ERROR 1615 … needs to be re-prepared`, se
vuelve a ejecutar: es la caché de definiciones de MySQL, que se vacía en un
servidor con muchas bases; todas son repetibles y siguen donde quedaron.

## Archivos fuera de la base

Mismas rutas en v1 y en DigiSports, bajo `ds_futbol/`:

| Sendero v1 | DigiSports |
|---|---|
| `app/views/imagenes/…` (fotos, cédulas, pagos, ingresos, carnet, cumples) | `ds_futbol/app/views/imagenes/…` |
| `app/views/fotos/usuario/` | `ds_futbol/app/views/fotos/usuario/` |
| `storage/certificados/` (`firma.p12`, **`.cryptokey.php`**) | `ds_futbol/storage/certificados/` |
| `storage/sri/` (xml, ride, logs) | `ds_futbol/storage/sri/` |

Los de Sendero sobrescriben los marcadores de DigiSports donde coinciden
(fondo del carné `vertical_fondo.jpg`, imágenes por defecto, marco de cumpleaños).

Marca de Core (`ds_core/assets/img/marca/`): `organizacion_sendero.png`
(LogoSC de v1) y las fotos de sede que existan (`La_Salle_70.jpg`,
`El_Paraíso_26.jpg`); las sedes sin foto heredan el logo.

**La firma electrónica:** la clave está cifrada en la base con la llave de
`.cryptokey.php`. Hay que copiar la de **producción**: con la de desarrollo la
firma queda `SIN_CLAVE` (ocurre igual en v1 local con esta misma base).
Las instalaciones nuevas guardan la llave en `.cryptokey` (sin `.php`); el
sistema lee las dos. `storage/certificados/.htaccess` viene en el repositorio
y debe subirse con él: el código ya no lo escribe (Imunify360 lo tomaba por
malware) y sin él no deja cargar la firma.

## Comprobación del ensayo 2026-11-04

`php ds_core/database/estado_migraciones.php`: **36 aplicadas, 0 pendientes,
28 no determinables** (lo mismo que Champions).

Esquema idéntico a `digitech_migra_champions_cf` (104 tablas, 3 vistas,
mismos tipos, todo `utf8mb4_0900_ai_ci`) salvo las 5 columnas de reemplazo de
facturas de Sendero.

Datos contra el origen: alumnos 374 (230 activos), representantes 321, pagos
1112 (suma 23 878,88 / saldo 0,00), descuentos 160, asistencias 722, facturas
24 (780,00; 22 autorizadas), consentimientos 112, carnés 884, usuarios 5,
empleados 8, sedes 7 y el hash de nombres de alumnos, representantes y sedes:
**idénticos**. Única diferencia: `asistencia_asignahorario` 349 → 348; la fila
que falta apuntaba al alumno 119 y al horario 1, que no existen, y la `008` la
retira antes de crear las claves foráneas.

## Traído de Sendero v1

- «Ver asistencias» (`asistenciaList`, grilla mensual por alumno): vista
  `ds_futbol/app/views/content/asistenciaList-view.php`, métodos al final de
  `asistenciaController` y menú en la `082`. Diferencias con v1:
  - Las sedes siguen la regla de la sesión (`condicionSede`).
  - Cuenta los atrasos (A).
  - El porcentaje es el de «Ver registro»: (P + A) / días registrados.
  - Excel e imprimir solo con `permiso_exportar`.
  - Solo se sombrean los fines de semana: DigiSports no tiene tabla de feriados.
