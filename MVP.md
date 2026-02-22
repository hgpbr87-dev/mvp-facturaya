# 🚀 MVP: FacturaYa - Facturación + MercadoPago

_Facturación AFIP simple con cobro integrado_

---

## 📋 Alcance MVP (2 semanas)

### Lo que SÍ incluye:
- [ ] Login/registro de usuario
- [ ] Configurar datos fiscales (CUIT, razón social, etc.)
[ ] Crear factura electrónica A/B/C
- [ ] Generar link de pago MP automáticamente
- [ ] Enviar factura por WhatsApp
- [ ] Listado de facturas emitidas
- [ ] Dashboard simple: "quién me debe"

### Lo que NO incluye (post-MVP):
- Notas de crédito
- Múltiples puntos de venta
- Presupuestos
- Integración con contador
- API pública
- App mobile nativa (usamos PWA)

---

## 👤 User Stories MVP

### US1: Registro
**Como** freelancer  
**Quiero** registrarme con email  
**Para** empezar a facturar

**Criterios:**
- Email + password
- Verificación de email
- Onboarding de datos fiscales

### US2: Configurar datos fiscales
**Como** usuario registrado  
**Quiero** cargar mis datos de AFIP  
**Para** poder emitir facturas válidas

**Datos necesarios:**
- CUIT
- Razón social
- Condición IVA (Monotributo, Responsable Inscripto, etc.)
- Domicilio fiscal
- Inicio de actividades
- Punto de venta (por defecto 1)

### US3: Crear factura
**Como** usuario  
**Quiero** crear una factura en 30 segundos  
**Para** cobrarle a un cliente

**Flujo:**
1. Seleccionar tipo (A/B/C)
2. Buscar/crear cliente
3. Agregar ítems (concepto, cantidad, precio)
4. Seleccionar forma de pago
5. Generar factura AFIP

### US4: Cobro con MercadoPago
**Como** usuario  
**Quiero** que se genere un link de pago automático  
**Para** que mi cliente pague fácil

**Flujo:**
- Al crear factura, opción "Incluir link de pago MP"
- Link generado automáticamente con el monto
- Se adjunta en el mensaje de WhatsApp

### US5: Enviar por WhatsApp
**Como** usuario  
**Quiero** enviar la factura por WhatsApp  
**Para** que el cliente la reciba inmediatamente

**Flujo:**
- Botón "Enviar por WhatsApp"
- Abre wa.me con mensaje pre-armado
- Incluye link a PDF de factura + link de pago MP

### US6: Ver facturas
**Como** usuario  
**Quiero** ver todas mis facturas  
**Para** tener control

**Features:**
- Listado con filtros (fecha, cliente, estado)
- Estado: Pagada / Pendiente / Vencida
- Descargar PDF

### US7: Dashboard "Quién me debe"
**Como** usuario  
**Quiero** ver quién me debe plata  
**Para** hacer seguimiento de cobranzas

**Datos:**
- Total por cliente
- Facturas vencidas
- Monto total pendiente

---

## 🛠️ Stack Técnico MVP

### Frontend
- **Framework:** React + TypeScript
- **UI:** Tailwind CSS + HeadlessUI
- **Formularios:** React Hook Form + Zod
- **Estado:** Zustand
- **Router:** React Router
- **Build:** Vite

### Backend
- **BaaS:** Supabase
  - Auth (email/password)
  - PostgreSQL
  - Row Level Security
- **Serverless Functions:** Supabase Edge Functions (Deno)

### APIs Externas
- **TusFacturas API:** Generación de facturas AFIP
  - Doc: developers.tusfacturas.app
- **MercadoPago:** Links de pago
  - Doc: mercadopago.com.ar/developers

### Hosting
- **Frontend:** Vercel/Netlify
- **Backend:** Supabase (ya incluye todo)

---

## 📁 Estructura de Carpetas

```
facturaya/
├── src/
│   ├── components/           # Componentes React
│   │   ├── ui/              # Atómicos (Button, Input, etc.)
│   │   ├── forms/           # Formularios
│   │   └── layout/          # Layouts (Sidebar, Header)
│   ├── pages/               # Páginas/routes
│   │   ├── Login.tsx
│   │   ├── Register.tsx
│   │   ├── Dashboard.tsx
│   │   ├── Facturas/
│   │   │   ├── Lista.tsx
│   │   │   ├── Nueva.tsx
│   │   │   └── Detalle.tsx
│   │   ├── Clientes/
│   │   │   ├── Lista.tsx
│   │   │   └── Nuevo.tsx
│   │   └── Configuracion.tsx
│   ├── hooks/               # Custom hooks
│   │   ├── useAuth.ts
│   │   ├── useFacturas.ts
│   │   └── useClientes.ts
│   ├── lib/                 # Configuraciones
│   │   ├── supabase.ts
│   │   ├── tusfacturas.ts
│   │   └── mercadopago.ts
│   ├── types/               # TypeScript types
│   │   └── index.ts
│   ├── utils/               # Helpers
│   │   ├── formatters.ts
│   │   └── validations.ts
│   └── App.tsx
├── supabase/
│   ├── functions/           # Edge functions
│   │   ├── generar-factura/
│   │   └── crear-preferencia-mp/
│   └── migrations/          # SQL migrations
├── public/
├── package.json
├── tsconfig.json
├── tailwind.config.js
└── README.md
```

---

## 🗓️ Roadmap 2 Semanas

### Semana 1: Fundamentos + Auth + Datos

#### Día 1-2: Setup
- [ ] Crear proyecto Vite + React + TS
- [ ] Configurar Tailwind
- [ ] Configurar Supabase project
- [ ] Setup repo Git

#### Día 3-4: Autenticación
- [ ] Login page
- [ ] Register page
- [ ] Auth context + hook
- [ ] Protected routes

#### Día 5-6: Configuración Fiscal
- [ ] Formulario de datos fiscales
- [ ] Guardar en Supabase
- [ ] Validaciones

#### Día 7: Clientes
- [ ] CRUD de clientes
- [ ] Buscador de clientes

### Semana 2: Facturación + Integraciones

#### Día 8-9: Crear Factura (UI)
- [ ] Formulario nueva factura
- [ ] Agregar ítems dinámicos
- [ ] Cálculo de totales
- [ ] Preview de factura

#### Día 10-11: TusFacturas API
- [ ] Edge function: generar factura AFIP
- [ ] Integrar con formulario
- [ ] Guardar resultado en DB
- [ ] Manejo de errores

#### Día 12-13: MercadoPago + WhatsApp
- [ ] Edge function: crear preferencia MP
- [ ] Generar link de pago
- [ ] Integrar envío por WhatsApp
- [ ] Mensaje pre-armado

#### Día 14: Dashboard + Polish
- [ ] Dashboard "quién me debe"
- [ ] Listado de facturas con filtros
- [ ] UI polish
- [ ] Testing básico

---

## 💰 Costos MVP

| Servicio | Costo mensual |
|----------|---------------|
| Supabase (free tier) | $0 |
| Vercel (hobby) | $0 |
| TusFacturas API | ~$0.10/factura (variable) |
| MercadoPago | % por transacción (cliente paga) |
| **Total fijo** | **$0** |

---

## 🔐 Seguridad Consideraciones

- Nunca guardar certificados AFIP en frontend
- Edge functions para operaciones sensibles
- Row Level Security en Supabase
- Validar todas las entradas (Zod)

---

## 📱 Post-MVP (Mes 2)

- [ ] Notas de crédito
- [ ] Presupuestos
- [ ] Recibos X
- [ ] Recordatorios automáticos de pago
- [ ] App móvil nativa (React Native)
- [ ] Multi-usuario (equipos)
- [ ] Reportes de ventas

---

## ✅ Definition of Done MVP

- [ ] Usuario puede registrarse y loguearse
- [ ] Puede configurar datos fiscales
- [ ] Puede crear una factura válida en AFIP
- [ ] Se genera link de MP automáticamente
- [ ] Puede enviar por WhatsApp
- [ ] Ve listado de facturas
- [ ] Dashboard de deudores funciona
- [ ] Funciona en mobile (responsive)

---

_Última actualización: Feb 2026_
