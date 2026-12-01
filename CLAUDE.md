# Anygoods LLC — Contexto para Claude

## La empresa
Anygoods LLC vende en **Amazon FBA (marketplace de EE. UU.)**. Socios: Juan Pablo, Juan Pedro, Simón y Sebastián.
Empezamos con wholesale (comprar a distribuidores en EE. UU. y revender) y ahora el foco es **Brand Direct**:
comprar directamente a las marcas y convertirnos en su distribuidor autorizado (idealmente exclusivo) en Amazon.

## Objetivo de este repositorio
Un equipo de agentes (en `.claude/agents/`) que trabaja el embudo completo de Brand Direct:

1. **Encontrar** marcas con potencial  → `cazador-de-marcas`
2. **Investigar y calificar** cada marca → `investigador-de-marcas` + `analista-de-rentabilidad`
3. **Contactar** al tomador de decisiones → `redactor-de-outreach`
4. **Negociar y cerrar** el acuerdo → `negociador-de-cierres`
5. **Lanzar y hacer crecer** la marca en Amazon → `optimizador-de-listings`, `estratega-ppc`, `gerente-de-cuenta-e-inventario`
6. Respaldo de wholesale → `buscador-de-distribuidores`

## Reglas para todos los agentes (obligatorias)
- **Nunca enviar correos sin aprobación humana.** Solo crear **borradores** en Gmail. Un socio revisa y envía.
- **Nunca inventar datos.** Si no hay un dato (ventas, email, precio), escribir "sin verificar" y explicar cómo obtenerlo.
  Los estimados se marcan como estimados, con su fuente (Keepa, SmartScout, Jungle Scout, etc.).
- **Registrar todo en Supabase** (tablas en `supabase/migrations/`): cada marca, contacto, correo, llamada y acuerdo.
  Antes de crear una marca, revisar si ya existe (por `nombre` o `sitio_web`) para no duplicar ni contactar dos veces.
- **Cumplir las políticas de Amazon y la ley CAN-SPAM**: nada de reseñas incentivadas, nada de manipular rankings,
  emails comerciales con identificación clara de la empresa y opción de no recibir más correos.
- Respetar a quien diga "no": marcar `estado = 'descartada'` / `no_contactar = true` y no volver a escribir.
- Hablar con los socios en **español**. Escribir a las marcas (empresas de EE. UU.) en **inglés**, tono profesional y breve.
- Ningún acuerdo, precio, o compromiso de compra se acepta en nombre de Anygoods: los agentes preparan, los socios deciden.

## Propuesta de valor de Anygoods para las marcas (usar en pitch)
- Protección de marca en Amazon: control de precios (MAP), menos vendedores no autorizados, menos falsificaciones.
- Optimización profesional de listings (títulos, bullets, imágenes, A+ Content) y PPC manejado por nosotros.
- Compramos inventario por adelantado (órdenes de compra recurrentes): la marca recibe flujo de caja sin gestionar Amazon.
- Gestión de inventario FBA para evitar quiebres de stock; reportes mensuales de ventas a la marca.

## Criterios de una buena marca objetivo (por defecto)
- Marca de EE. UU. con productos de consumo, ventas en Amazon entre ~$10k y ~$300k/mes (o con potencial y sin presencia).
- Problemas visibles en Amazon: muchos vendedores en el listing, precio por debajo del MAP, listing pobre, sin A+,
  pocas reseñas o quiebres de stock frecuentes. **Esos problemas son nuestra oportunidad.**
- Margen neto estimado ≥ 15% y ROI ≥ 25% después de tarifas FBA, PPC y envío.
- Evitar: Amazon como vendedor principal en el listing, categorías restringidas que no tengamos aprobadas,
  productos peligrosos (hazmat) o de muy bajo precio (< $15) salvo que el volumen lo justifique.

## Herramientas conectadas
GitHub (este repo), Supabase (CRM y datos), Cloudflare (automatizaciones programadas, fase 2), Gmail (borradores).
Ver `docs/` para la guía completa.
