# Publicar los Términos y la Política de privacidad (Google Apps Script)

Sirve para tener una **URL pública gratis** (la que Google Play pide) sin servidor propio. Todo el texto está en
`docs/store/apps_script/Code.gs`.

## Pasos (desde el teléfono o un computador, 5 minutos)
1. Entra a <https://script.google.com> con la cuenta de Google de Doc Games → **Nuevo proyecto**.
2. Borra el código de ejemplo y **pega todo el contenido de `Code.gs`**.
3. Arriba del archivo cambia `CORREO_DE_CONTACTO@ejemplo.com` por el correo público de soporte de Doc Games.
4. **Implementar → Nueva implementación → ⚙ Aplicación web**
   - Descripción: «Paine legal»
   - **Ejecutar como: Yo**
   - **Quién tiene acceso: Cualquier usuario**
   - Pulsa **Implementar** y autoriza los permisos que pida.
5. Copia la **URL de la aplicación web** (termina en `/exec`).
   - Términos: `URL` (o `URL?p=terminos`)
   - Privacidad: `URL?p=privacidad`
6. Pásamela y yo la dejo configurada en el juego (`data/store_links.tres`) y en la ficha de Google Play. En Google Play, el campo
   «Política de privacidad» lleva la URL con `?p=privacidad`.

## Si cambias el texto
Edita el `.gs`, y en Apps Script usa **Implementar → Administrar implementaciones → ✏ → Versión: Nueva versión**. La URL no cambia.

## Aviso
Es un texto base honesto sobre cómo funciona el juego hoy (sin cuentas, guardado local, anuncios opcionales de AdMob). **No es
asesoría legal**: antes de publicar en Google Play conviene que lo lea alguien de confianza (idealmente un abogado) y que coincida con lo
que declares en «Seguridad de los datos». Si integras AdMob de verdad, revisa la sección 3 de privacidad.
