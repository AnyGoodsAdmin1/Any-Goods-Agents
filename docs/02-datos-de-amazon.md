# Datos de Amazon: los agentes preguntan, los socios consultan

**Decisión de los socios:** no usamos la API de Amazon (SP-API) y **ningún agente usa la cuenta de Seller Central**,
ni siquiera para consultar. La regla está en `CLAUDE.md` y en la base de datos (tarea `acceso_seller_central` = `prohibido`).

## Cómo funciona
1. Un agente necesita un dato de la cuenta (ventas de un ASIN, inventario FBA, ACoS, salud de la cuenta, Buy Box...).
2. Crea una **solicitud de información** (`I-0001`, `I-0002`...) en Supabase con:
   - **Qué necesita**, concreto ("Unidades vendidas de los ASIN B0XXXX y B0YYYY en los últimos 30 días").
   - **Para qué** ("calcular cuánto reponer antes de diciembre").
   - **Dónde buscarlo** en Seller Central (menú exacto o reporte a descargar).
3. La solicitud aparece en el correo-resumen diario a info@any-goods.com.
4. Un socio la consulta **personalmente** y responde el correo:
   ```
   RESPUESTA I-0003 B0XXXX vendió 142 unidades, B0YYYY vendió 37. Inventario disponible: 210 y 0.
   NO DISPONIBLE I-0004 no tenemos ese reporte
   ```
   Si el dato es un reporte largo, pueden adjuntarlo al correo o subirlo a la carpeta compartida y responder `RESPUESTA I-0005 ver adjunto`.
5. El agente trabaja **solo** con lo que el socio le dijo y lo registra.

Las respuestas se aceptan de info@any-goods.com (o de un socio en una conversación directa con Claude).

## Qué sí puede consultar el agente sin preguntar
Información **pública**, como la ve cualquier comprador, **sin iniciar sesión**: páginas de producto en amazon.com
(precio, vendedores visibles, reseñas, contenido), sitios web de marcas, Google, LinkedIn, Faire, tablas públicas de
tarifas de Amazon. Nada que requiera usuario y contraseña de Anygoods.

## Consultas frecuentes y dónde están en Seller Central
| Dato | Dónde lo encuentra un socio |
|---|---|
| Ventas y tráfico por ASIN | Reports → Business Reports → Detail Page Sales and Traffic by Child Item |
| Inventario FBA disponible / en camino | Inventory → FBA Inventory (o Inventory → Inventory Planning) |
| Recomendaciones de reposición | Inventory → Inventory Planning → Restock |
| Salud de la cuenta | Performance → Account Health |
| Buy Box por producto | Reports → Business Reports → (columna Featured Offer / Buy Box %) |
| Campañas PPC (términos de búsqueda) | Advertising → Campaign Manager → Reports → Sponsored Products → Search term |
| Tarifas y liquidaciones | Payments → Reports Repository |
| Tarifa FBA exacta de un producto | Calculadora de ingresos FBA (Revenue Calculator) |
| Aprobación de categoría/marca (gating) | Catalog → Add Products → buscar el ASIN → ver si pide aprobación |

(Amazon cambia los menús seguido; si no aparece, buscar el nombre del reporte en el buscador de Seller Central.)

## Para no recargarlos de preguntas
- Los agentes **agrupan** las preguntas: idealmente una sola solicitud por tema y por día.
- Si un dato se necesita cada semana (por ejemplo, inventario), el agente lo propondrá como rutina fija:
  "Cada lunes, descargar el reporte X y subirlo a la carpeta".
- Una solicitud sin respuesta en 7 días se cierra y el agente sigue con estimados marcados como "sin verificar".
