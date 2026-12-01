/**
 * Doc Games — páginas legales públicas de «Paine» (Términos y condiciones + Política de privacidad).
 * Se publica como «Aplicación web» de Google Apps Script (gratis, sin servidor propio).
 *
 * Páginas:  <URL>?p=terminos  (por defecto)   ·   <URL>?p=privacidad
 * Cómo publicarlo: docs/store/PUBLICAR_TERMINOS.md
 *
 * Antes de publicar: cambia CONTACTO por el correo público de soporte de Doc Games.
 */
var CONTACTO = 'CORREO_DE_CONTACTO@ejemplo.com';   // <- CAMBIAR
var VIGENCIA = '1 de diciembre de 2026';
var JUEGO = 'Paine';
var ESTUDIO = 'Doc Games';

function doGet(e) {
  var p = (e && e.parameter && e.parameter.p) ? String(e.parameter.p).toLowerCase() : 'terminos';
  var esPriv = (p === 'privacidad' || p === 'privacy');
  var titulo = esPriv ? 'Política de privacidad' : 'Términos y condiciones';
  var cuerpo = esPriv ? privacidad_() : terminos_();
  var html = '<!doctype html><html lang="es"><head><meta charset="utf-8">' +
    '<meta name="viewport" content="width=device-width, initial-scale=1">' +
    '<style>' +
    'body{margin:0;background:#14161a;color:#e8e2d0;font:17px/1.65 Georgia,"Times New Roman",serif}' +
    'main{max-width:760px;margin:0 auto;padding:28px 20px 60px}' +
    'h1{font:700 30px/1.2 Helvetica,Arial,sans-serif;letter-spacing:.04em;margin:0 0 4px}' +
    'h2{font:700 20px/1.3 Helvetica,Arial,sans-serif;margin:30px 0 6px;color:#f0aa28}' +
    '.meta{color:#a9a395;font:14px Helvetica,Arial,sans-serif;margin-bottom:22px}' +
    'a{color:#f0aa28}nav a{margin-right:14px;font:14px Helvetica,Arial,sans-serif}' +
    'hr{border:0;border-top:2px solid #b0262e;width:70px;margin:14px 0 18px;text-align:left}' +
    'li{margin:4px 0}' +
    '</style><title>' + JUEGO + ' — ' + titulo + '</title></head><body><main>' +
    '<nav><a href="?p=terminos">Términos y condiciones</a><a href="?p=privacidad">Política de privacidad</a></nav>' +
    '<h1>' + ESTUDIO.toUpperCase() + '</h1><hr>' +
    '<h1 style="font-size:24px">' + JUEGO + ' — ' + titulo + '</h1>' +
    '<div class="meta">Vigente desde el ' + VIGENCIA + ' · Contacto: <a href="mailto:' + CONTACTO + '">' + CONTACTO + '</a></div>' +
    cuerpo + '</main></body></html>';
  return HtmlService.createHtmlOutput(html).setTitle(JUEGO + ' — ' + titulo)
    .addMetaTag('viewport', 'width=device-width, initial-scale=1');
}

function terminos_() {
  return '' +
  '<h2>1. Quiénes somos y qué es este documento</h2>' +
  '<p>«' + JUEGO + '» es un videojuego de terror y supervivencia para Android creado por ' + ESTUDIO + ', un desarrollador independiente de Chile (en adelante «nosotros»). Al instalar o jugar ' + JUEGO + ' aceptas estos términos. Si no estás de acuerdo, no uses el juego.</p>' +
  '<h2>2. Edad y contenido</h2>' +
  '<p>' + JUEGO + ' contiene <b>violencia gráfica, sangre, criaturas y temas perturbadores</b>. Está pensado para personas <b>mayores de edad</b> (18 años o más, o la mayoría de edad de tu país). Si eres menor, solo puedes jugarlo con permiso y supervisión de tu madre, padre o tutor. Si tienes epilepsia o sensibilidad a efectos de luz, ten cuidado: el juego usa oscuridad, destellos y linternas.</p>' +
  '<h2>3. Licencia de uso</h2>' +
  '<p>Te damos una licencia personal, no exclusiva, intransferible y revocable para instalar y jugar ' + JUEGO + ' en tus dispositivos, para fines no comerciales. El juego se te <b>licencia, no se vende</b>: el software, los personajes, la historia, la música adaptada y el arte siguen siendo de ' + ESTUDIO + ' o de sus licenciantes (ver la pantalla «Créditos» dentro del juego).</p>' +
  '<h2>4. Lo que no puedes hacer</h2>' +
  '<ul><li>Copiar, vender, alquilar o redistribuir el juego o sus archivos.</li>' +
  '<li>Descompilar, extraer o reutilizar sus recursos (modelos, imágenes, sonidos, textos) fuera de lo permitido por sus licencias originales.</li>' +
  '<li>Hacer trampas que afecten a otros, o usar el juego para actividades ilegales.</li>' +
  '<li>Publicar versiones modificadas haciéndolas pasar por oficiales.</li></ul>' +
  '<p>Puedes grabar y compartir videos y capturas de tu partida, citando a ' + ESTUDIO + ' como creador.</p>' +
  '<h2>5. Anuncios y compras</h2>' +
  '<p>' + JUEGO + ' es gratuito. Puede incluir <b>anuncios con recompensa opcionales</b> (por ejemplo, ver un anuncio para recibir munición o curación) y, en el futuro, una compra opcional para quitar anuncios. Los anuncios los entregan terceros (como Google AdMob) y se rigen por sus propias políticas; no somos responsables del contenido de esos anuncios. Las compras, si existen, se procesan por Google Play y se rigen por sus condiciones de reembolso.</p>' +
  '<h2>6. Progreso y datos</h2>' +
  '<p>Tu partida se guarda <b>solo en tu dispositivo</b>. Si lo desinstalas, borras sus datos o lo pierdes, puedes perder tu progreso. No ofrecemos cuentas ni copias de respaldo en la nube. Más detalle en la <a href="?p=privacidad">Política de privacidad</a>.</p>' +
  '<h2>7. Sin garantías</h2>' +
  '<p>Hacemos nuestro mejor esfuerzo, pero ' + JUEGO + ' se ofrece <b>«tal cual»</b>, sin garantías de que funcione sin errores, de forma continua o en todos los dispositivos. Pueden existir fallos, cambios o actualizaciones.</p>' +
  '<h2>8. Límite de responsabilidad</h2>' +
  '<p>En la medida permitida por la ley, ' + ESTUDIO + ' no responde por daños indirectos, pérdida de datos de partida o de uso derivados del juego. Nada de esto limita los derechos que la ley de tu país te reconoce como consumidor.</p>' +
  '<h2>9. Cambios a estos términos</h2>' +
  '<p>Podemos actualizar estos términos. La versión vigente estará siempre en esta página con su fecha. Si sigues jugando después de un cambio, entendemos que lo aceptas.</p>' +
  '<h2>10. Ley aplicable y contacto</h2>' +
  '<p>Estos términos se rigen por las leyes de Chile, sin perjuicio de los derechos del consumidor de tu país de residencia. Para dudas, reclamos o solicitudes: <a href="mailto:' + CONTACTO + '">' + CONTACTO + '</a>.</p>' +
  '<h2>11. Créditos y licencias de terceros</h2>' +
  '<p>' + JUEGO + ' usa recursos de terceros bajo sus licencias (por ejemplo, música de Kevin MacLeod, CC BY 4.0, y modelos y sonidos CC0). La lista completa está en la pantalla «Créditos» del juego.</p>';
}

function privacidad_() {
  return '' +
  '<h2>1. Resumen</h2>' +
  '<p>' + JUEGO + ' no pide que crees una cuenta, no te pide nombre ni correo y <b>no tiene servidor propio</b>. Tu partida se guarda solo en tu teléfono.</p>' +
  '<h2>2. Datos que guarda el juego en tu dispositivo</h2>' +
  '<ul><li>Tu progreso de partida (guardados).</li><li>Tus ajustes (volumen, opciones gráficas, brillo).</li></ul>' +
  '<p>Estos datos no salen de tu dispositivo. Los puedes borrar desde los ajustes de Android (Aplicaciones → ' + JUEGO + ' → Almacenamiento → Borrar datos) o desinstalando el juego.</p>' +
  '<h2>3. Anuncios (si la versión que usas los incluye)</h2>' +
  '<p>Si el juego muestra anuncios con recompensa, estos los entrega un tercero (Google AdMob). Ese servicio puede recopilar y compartir, según su versión y tu configuración: dirección IP (ubicación aproximada), interacciones con la aplicación y los anuncios, datos de diagnóstico e identificadores del dispositivo (por ejemplo, el identificador de publicidad de Android), para entregar y medir publicidad y prevenir fraude. Puedes restablecer o eliminar tu identificador de publicidad en los ajustes de Android, y donde la ley lo exige, el juego te pedirá tu consentimiento antes de mostrar anuncios personalizados. Más información en la política de Google: <a href="https://policies.google.com/privacy">policies.google.com/privacy</a>.</p>' +
  '<h2>4. Datos que no recopilamos</h2>' +
  '<p>No recopilamos tu nombre, correo, teléfono, contactos, fotos, micrófono, ubicación precisa ni datos de pago. Las compras, si existen, las procesa Google Play.</p>' +
  '<h2>5. Menores de edad</h2>' +
  '<p>' + JUEGO + ' es un juego para mayores de edad por su contenido. No recopilamos a sabiendas datos de menores.</p>' +
  '<h2>6. Tus derechos</h2>' +
  '<p>Como no tenemos tus datos personales en un servidor, no hay datos tuyos que podamos acceder, corregir o borrar por ti: los controlas tú en tu dispositivo. Para cualquier duda escríbenos a <a href="mailto:' + CONTACTO + '">' + CONTACTO + '</a>.</p>' +
  '<h2>7. Cambios</h2>' +
  '<p>Si cambiamos esta política (por ejemplo, al integrar un nuevo servicio), publicaremos la versión actualizada en esta página con su fecha de vigencia.</p>';
}
