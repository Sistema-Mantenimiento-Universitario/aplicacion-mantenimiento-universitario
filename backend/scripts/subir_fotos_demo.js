// Sube las fotos de las incidencias de demostración usando la API del backend.
//
// Lee database/fotos_demo.json (qué fotos lleva cada incidencia) y las imágenes de
// database/fotos_demo/. Busca cada incidencia por su título y sube sus fotos con
// POST /api/incidencias/:id/evidencias, usando una cuenta de OPERADOR (puede subir
// fotos de reporte y de atención a cualquier incidencia).
//
// Se puede ejecutar varias veces: no vuelve a subir una foto que la incidencia ya tiene.
//
// Las credenciales se leen de variables de entorno (nunca se escriben en el código).
// Uso, desde la raíz del repositorio (PowerShell):
//
//   $env:API_URL = "http://localhost:3000/api"
//   $env:DEMO_CORREO = "operador@uaa.mx"
//   $env:DEMO_PASSWORD = "<contraseña del operador>"
//   node backend/scripts/subir_fotos_demo.js
//
// En Git Bash, macOS o Linux: API_URL=... DEMO_CORREO=... DEMO_PASSWORD=... node backend/scripts/subir_fotos_demo.js
//
// Variables opcionales: FOTOS_JSON y FOTOS_CARPETA (para usar otras rutas).

const fs = require('fs');
const path = require('path');

const RAIZ = path.join(__dirname, '..', '..');
const ARCHIVO_JSON = process.env.FOTOS_JSON || path.join(RAIZ, 'database', 'fotos_demo.json');
const CARPETA_FOTOS = process.env.FOTOS_CARPETA || path.join(RAIZ, 'database', 'fotos_demo');
const API_URL = (process.env.API_URL || 'http://localhost:3000/api').replace(/\/+$/, '');
const CORREO = process.env.DEMO_CORREO;
const PASSWORD = process.env.DEMO_PASSWORD;

const MIME = { '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.png': 'image/png', '.webp': 'image/webp' };
const MAX_POR_PETICION = 5; // límite del backend
const MAX_BYTES = 5 * 1024 * 1024; // límite del backend

// Llamada a la API; si responde con error, lanza una excepción con el mensaje del backend
const pedir = async (metodo, ruta, { token, cuerpo, formulario } = {}) => {
  const headers = {};
  if (token) headers.Authorization = `Bearer ${token}`;

  let body;
  if (formulario) {
    body = formulario;
  } else if (cuerpo) {
    headers['Content-Type'] = 'application/json';
    body = JSON.stringify(cuerpo);
  }

  const respuesta = await fetch(`${API_URL}${ruta}`, { method: metodo, headers, body });
  const datos = await respuesta.json().catch(() => null);

  if (!respuesta.ok) {
    const detalle =
      datos?.errores?.map((e) => e.mensaje).join('; ') || datos?.mensaje || respuesta.statusText;
    throw new Error(`${metodo} ${ruta} respondió ${respuesta.status}: ${detalle}`);
  }
  return datos;
};

const subirGrupo = async (token, idIncidencia, tipo, fotos) => {
  const formulario = new FormData();
  for (const foto of fotos) {
    const extension = path.extname(foto.archivo).toLowerCase();
    const datos = fs.readFileSync(path.join(CARPETA_FOTOS, foto.archivo));
    formulario.append('imagenes', new Blob([datos], { type: MIME[extension] }), foto.archivo);
  }
  formulario.append('tipo', tipo);
  await pedir('POST', `/incidencias/${idIncidencia}/evidencias`, { token, formulario });
};

const main = async () => {
  if (!CORREO || !PASSWORD) {
    console.error('Faltan las variables de entorno DEMO_CORREO y DEMO_PASSWORD (ver el encabezado del script).');
    process.exit(1);
  }

  const entradas = JSON.parse(fs.readFileSync(ARCHIVO_JSON, 'utf8'));
  console.log(`API: ${API_URL}`);

  const { token, usuario } = await pedir('POST', '/auth/login', {
    cuerpo: { correo: CORREO, password: PASSWORD },
  });
  if (usuario.rol !== 'operador') {
    throw new Error('La cuenta debe ser de un operador: solo él puede subir fotos de atención.');
  }
  console.log(`Sesión iniciada como ${usuario.nombre} (${usuario.rol})\n`);

  const resumen = { subidas: 0, yaExistian: 0, sinIncidencia: [], faltanArchivos: new Set(), errores: [] };

  for (const entrada of entradas) {
    if (!entrada.fotos || entrada.fotos.length === 0) continue; // incidencia sin foto

    try {
      // Buscar la incidencia por su título exacto
      const resultados = await pedir('GET', `/incidencias?q=${encodeURIComponent(entrada.titulo)}`, { token });
      const incidencia = resultados.find((i) => i.titulo === entrada.titulo);
      if (!incidencia) {
        resumen.sinIncidencia.push(entrada.titulo);
        continue;
      }

      // Fotos que la incidencia ya tiene (para no duplicarlas)
      const existentes = await pedir('GET', `/incidencias/${incidencia.id_incidencia}/evidencias`, { token });

      for (const tipo of ['reporte', 'atencion']) {
        const deEsteTipo = entrada.fotos.filter((f) => f.tipo === tipo);
        const porSubir = [];

        for (const foto of deEsteTipo) {
          const yaEsta = existentes.some((e) => e.tipo === tipo && e.nombre_original === foto.archivo);
          const ruta = path.join(CARPETA_FOTOS, foto.archivo);

          if (yaEsta) {
            resumen.yaExistian++;
          } else if (!MIME[path.extname(foto.archivo).toLowerCase()]) {
            resumen.errores.push(`${entrada.titulo}: ${foto.archivo} no es JPG, PNG ni WEBP`);
          } else if (!fs.existsSync(ruta)) {
            resumen.faltanArchivos.add(foto.archivo);
          } else if (fs.statSync(ruta).size > MAX_BYTES) {
            resumen.errores.push(`${entrada.titulo}: ${foto.archivo} pesa más de 5 MB`);
          } else {
            porSubir.push(foto);
          }
        }

        for (let i = 0; i < porSubir.length; i += MAX_POR_PETICION) {
          const grupo = porSubir.slice(i, i + MAX_POR_PETICION);
          await subirGrupo(token, incidencia.id_incidencia, tipo, grupo);
          resumen.subidas += grupo.length;
        }
      }
      console.log(`OK  ${entrada.titulo}`);
    } catch (error) {
      resumen.errores.push(`${entrada.titulo}: ${error.message}`);
      console.log(`ERR ${entrada.titulo}`);
    }
  }

  console.log('\n--- Resumen ---');
  console.log(`Fotos subidas ahora: ${resumen.subidas}`);
  console.log(`Fotos que ya estaban: ${resumen.yaExistian}`);
  if (resumen.sinIncidencia.length) {
    console.log(`\nIncidencias que no existen en la base (¿se cargó datos_demo.sql?): ${resumen.sinIncidencia.length}`);
    resumen.sinIncidencia.forEach((t) => console.log(`  - ${t}`));
  }
  if (resumen.faltanArchivos.size) {
    console.log(`\nArchivos que faltan en ${CARPETA_FOTOS}:`);
    [...resumen.faltanArchivos].sort().forEach((a) => console.log(`  - ${a}`));
  }
  if (resumen.errores.length) {
    console.log('\nErrores:');
    resumen.errores.forEach((e) => console.log(`  - ${e}`));
  }

  const hayProblemas =
    resumen.sinIncidencia.length > 0 || resumen.faltanArchivos.size > 0 || resumen.errores.length > 0;
  process.exit(hayProblemas ? 1 : 0);
};

main().catch((error) => {
  console.error(`\nError: ${error.message}`);
  process.exit(1);
});
