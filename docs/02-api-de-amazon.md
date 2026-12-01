# Guía: cómo obtener la API de Amazon (SP-API) — paso a paso

La **Selling Partner API (SP-API)** permite que nuestros agentes **lean** los datos de la cuenta: ventas, inventario FBA,
precios y Buy Box, tarifas, salud de la cuenta y finanzas. Por decisión de los socios, **los agentes solo leen**;
nunca cambian nada en Amazon.

Nosotros somos un **"desarrollador privado"**: una app solo para nuestra propia cuenta, que no se publica para otros.
Es el caso más simple.

> Tiempo estimado: 1 hora de trabajo tuyo + entre unos días y 2–3 semanas de espera a que Amazon apruebe el perfil.
> Fuentes oficiales al final. Amazon cambia los nombres de los menús con frecuencia: si algo no coincide, busca "Develop Apps".

---

## Antes de empezar (requisitos)
- [ ] Cuenta de vendedor **Profesional** (no Individual).
- [ ] Iniciar sesión con el **usuario principal (Primary User)** de Seller Central. Solo ese usuario puede autorizar la app.
      Si no sabes quién es: Seller Central → Settings → User Permissions.
- [ ] Tener a mano: nombre legal (Anygoods LLC), dirección, un correo y teléfono de contacto técnico.
- [ ] Decidir dónde se guardarán las claves (ver Paso 5). **Nunca** en un chat, en un correo ni en GitHub.

---

## Paso 1 — Registrarse como desarrollador (Developer Profile)
1. Entra a **sellercentral.amazon.com** con el usuario principal.
2. Menú ☰ → **Apps and Services** → **Develop Apps**. (En versiones antiguas: *Partner Network → Develop Apps*.)
3. Si es la primera vez, verás un botón para crear el **Developer Profile** (Perfil de desarrollador). Llénalo:
   - **Organization**: Anygoods LLC, sitio web, contacto.
   - **Tipo de desarrollador / uso**: elige la opción de **"Private developer: I build application(s) to integrate my own company with Amazon APIs"**
     (desarrollador privado para nuestra propia empresa). **No** elijas desarrollador público.
   - **Data Access / Roles**: marca solo los que necesitamos (tabla abajo). Menos roles = aprobación más rápida y menos riesgo.
   - **Use cases**: explica en inglés, simple. Texto sugerido:
     > *"Anygoods LLC is an Amazon seller. We are building a private, internal application that only reads data from our own
     > Seller Central account (orders, FBA inventory, pricing, fees, account health and financial reports) to produce internal
     > reports and inventory replenishment recommendations. The application does not modify listings, prices or settings and
     > does not share data with third parties."*
   - **Security / data protection questions**: responde con honestidad. Lo que vamos a cumplir:
     credenciales guardadas cifradas como "secrets" (Supabase/Cloudflare), acceso solo para los 4 socios,
     sin descargar datos personales de compradores, conexión HTTPS, borrar datos que no se necesiten.
4. Envía el perfil y **espera el correo de aprobación** de Amazon. Si te piden más información, respóndela en Seller Central.

### Roles a solicitar
| Rol (como aparece en Amazon) | Para qué lo usan los agentes | ¿Pedir? |
|---|---|---|
| **Product Listing** | Leer nuestros listings y su estado | Sí |
| **Pricing** | Precios, Buy Box, competidores, estimado de tarifas | Sí |
| **Inventory and Order Tracking** | Ventas y pedidos (sin datos personales) | Sí |
| **Amazon Fulfillment** | Inventario FBA, envíos a Amazon, reposición | Sí |
| **Selling Partner Insights** | Salud de la cuenta y métricas de desempeño | Sí |
| **Finance and Accounting** | Liquidaciones, tarifas reales, rentabilidad | Sí |
| **Brand Analytics** | Términos de búsqueda (solo si tenemos Brand Registry o nos dan acceso) | Opcional |
| Direct-to-Consumer Shipping / Tax Invoicing / Tax Remittance | Datos personales de compradores (roles **restringidos**) | **No** |

---

## Paso 2 — Crear la aplicación (App client)
Cuando el perfil esté aprobado:
1. Vuelve a **Apps and Services → Develop Apps** → **Add new app client**.
2. **App name**: `Anygoods Agentes (solo lectura)`.
3. **API Type**: **SP API**.
4. **Roles**: marca los mismos de la tabla.
5. Guarda. La app queda en estado **Draft** (borrador). **Está bien así**: las apps privadas no se publican.

## Paso 3 — Ver las credenciales LWA
En la lista de apps, en tu app, haz clic en **View** (bajo "LWA credentials"). Verás:
- **Client identifier** (empieza por `amzn1.application-oa2-client...`)
- **Client secret**

No las copies a ningún chat ni documento. Ve directo al Paso 5 para guardarlas.

## Paso 4 — Autorizar la app en nuestra propia cuenta (self-authorization)
1. En la lista de apps, junto a **Edit App**, abre la flecha ▾ → **Authorize**.
2. Clic en **Authorize app** para la cuenta de Anygoods (marketplace de EE. UU.).
3. Aparece un **Refresh token** (empieza por `Atzr|...`). **Cópialo una sola vez directo al lugar seguro del Paso 5.**
   - Si lo pierdes, puedes generar otro (los anteriores siguen sirviendo, así que si uno se filtra hay que revocarlo).

## Paso 5 — Guardar las claves de forma segura
Son 3 valores: **Client ID**, **Client secret** y **Refresh token**. Cualquiera que los tenga puede leer nuestros datos de Amazon.
- Lugar recomendado: **Secrets de Supabase (Edge Functions)** o **Cloudflare Worker secrets**. Cuando llegues aquí, avísame:
  te guío para pegarlos tú mismo en la pantalla de Supabase/Cloudflare. **El agente nunca los ve ni los maneja**
  (crear o cambiar credenciales es una tarea prohibida para el agente).
- Guarda también una copia en un gestor de contraseñas de la empresa (1Password, Bitwarden).
- Nunca en GitHub, Gmail, WhatsApp, Drive ni en el chat con Claude.

## Paso 6 — Conexión (lo hago yo cuando las claves estén guardadas)
Datos técnicos para la conexión:
- Intercambio de token: `POST https://api.amazon.com/auth/o2/token` (refresh token → access token, dura ~1 hora).
- Endpoint de Norteamérica: `https://sellingpartnerapi-na.amazon.com`
- Marketplace de EE. UU.: `ATVPDKIKX0DER`
- La conexión que construiré **solo usará operaciones de lectura (GET y reportes)**. Bloquearé en el código
  cualquier operación que cambie algo, como segunda capa de seguridad además de los permisos.

---

## Costos (verificar antes de empezar)
Amazon anunció una **tarifa anual de US$1,400 para desarrolladores externos ("third-party developers")** desde el
31 de enero de 2026 y una **tarifa mensual por uso (llamadas GET)** desde el 30 de abril de 2026. Algunos reportes dicen que
los vendedores que usan la API **solo para su propio negocio** no pagan esas tarifas. Otros dicen que el cobro se aplazó.
**No está 100% claro para nuestro caso.** Antes de registrarte revisa la sección de facturación/billing en el
portal de desarrolladores y, si hace falta, pregunta a soporte de Amazon (Developer Support) si una app privada
autoautorizada para nuestra propia cuenta paga la tarifa.

## Problemas comunes
| Problema | Solución |
|---|---|
| No veo "Develop Apps" | No eres el usuario principal o la cuenta no es Profesional |
| No aparece el botón "Authorize" | El perfil aún no está aprobado o no eres el Primary User |
| Rechazan el perfil | Quita roles que no se necesitan y explica mejor el uso interno y de solo lectura |
| Error 403 al conectar | Falta un rol en la app → editar la app, agregar el rol y volver a autorizar |

## Mientras esperas la aprobación
Los agentes pueden trabajar con reportes descargados de Seller Central (Reports → Business Reports, Inventory → FBA Inventory,
Payments → Reports Repository) si alguien los sube a la carpeta compartida. Así no frenamos nada.

## Fuentes oficiales
- [Registrarse como desarrollador privado](https://developer-docs.amazon.com/sp-api/docs/register-as-a-private-developer)
- [Autorizar apps privadas (self-authorization)](https://developer-docs.amazon.com/sp-api/docs/self-authorization)
- [Roles de acceso a datos](https://developer-docs.amazon.com/sp-api/docs/amazon-seller-data-access)
- [Anuncio de tarifas de Amazon](https://developer.amazonservices.com/spp-announcement)
