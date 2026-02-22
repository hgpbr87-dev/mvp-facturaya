#!/bin/bash
# 🚀 Setup inicial de FacturaYa

set -e

echo "📦 Iniciando setup de FacturaYa..."

# Crear proyecto Vite
echo "📂 Creando proyecto React + TypeScript..."
npm create vite@latest facturaya -- --template react-ts
cd facturaya

# Instalar dependencias
echo "📥 Instalando dependencias..."
npm install

# Instalar dependencias adicionales
echo "🎨 Instalando UI y utilidades..."
npm install -D tailwindcss postcss autoprefixer
npx tailwindcss init -p

npm install \
  @supabase/supabase-js \
  zustand \
  react-hook-form \
  zod \
  @hookform/resolvers \
  react-router-dom \
  lucide-react \
  clsx \
  tailwind-merge

# Crear estructura de carpetas
echo "📁 Creando estructura..."
mkdir -p src/{components/{ui,forms,layout},pages/{Facturas,Clientes},hooks,lib,types,utils}
mkdir -p supabase/functions/{generar-factura,crear-preferencia-mp}

# Archivos base
echo "📝 Creando archivos base..."

# tailwind.config.js
cat > tailwind.config.js << 'EOF'
/** @type {import('tailwindcss').Config} */
export default {
  content: [
    "./index.html",
    "./src/**/*.{js,ts,jsx,tsx}",
  ],
  theme: {
    extend: {
      colors: {
        primary: {
          50: '#eff6ff',
          100: '#dbeafe',
          500: '#3b82f6',
          600: '#2563eb',
          700: '#1d4ed8',
        }
      }
    },
  },
  plugins: [],
}
EOF

# index.css
cat > src/index.css << 'EOF'
@tailwind base;
@tailwind components;
@tailwind utilities;

@layer base {
  html {
    @apply antialiased;
  }
  body {
    @apply bg-gray-50 text-gray-900;
  }
}

@layer components {
  .btn-primary {
    @apply bg-primary-600 text-white px-4 py-2 rounded-lg hover:bg-primary-700 transition-colors;
  }
  .btn-secondary {
    @apply bg-gray-200 text-gray-800 px-4 py-2 rounded-lg hover:bg-gray-300 transition-colors;
  }
  .input-field {
    @apply w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-primary-500;
  }
  .card {
    @apply bg-white rounded-xl shadow-sm border border-gray-200 p-6;
  }
}
EOF

# Supabase client
cat > src/lib/supabase.ts << 'EOF'
import { createClient } from '@supabase/supabase-js'

const supabaseUrl = import.meta.env.VITE_SUPABASE_URL
const supabaseKey = import.meta.env.VITE_SUPABASE_ANON_KEY

export const supabase = createClient(supabaseUrl, supabaseKey)

export type Tables = {
  perfiles: {
    id: string
    email: string
    nombre: string | null
    telefono: string | null
  }
  configuracion_fiscal: {
    id: string
    user_id: string
    cuit: string
    razon_social: string
    condicion_iva: string
    domicilio_fiscal: string
    inicio_actividades: string
    punto_venta: number
  }
  clientes: {
    id: string
    user_id: string
    nombre: string
    cuit: string | null
    condicion_iva: string
    domicilio: string | null
    email: string | null
    telefono: string | null
  }
  facturas: {
    id: string
    user_id: string
    cliente_id: string | null
    tipo: string
    numero: string | null
    fecha: string
    subtotal: number
    iva: number
    total: number
    forma_pago: string
    estado: string
    afip_cae: string | null
    mp_link_pago: string | null
  }
}
EOF

# Types
cat > src/types/index.ts << 'EOF'
export interface Cliente {
  id: string
  nombre: string
  cuit?: string
  condicion_iva: string
  domicilio?: string
  email?: string
  telefono?: string
}

export interface FacturaItem {
  concepto: string
  cantidad: number
  precio_unitario: number
  subtotal: number
}

export interface Factura {
  id: string
  tipo: 'A' | 'B' | 'C'
  numero?: string
  fecha: string
  cliente: Cliente
  items: FacturaItem[]
  subtotal: number
  iva: number
  total: number
  forma_pago: string
  estado: 'Pendiente' | 'Pagada'
  mp_link_pago?: string
}
EOF

# App.tsx básico
cat > src/App.tsx << 'EOF'
import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom'
import { useAuth } from './hooks/useAuth'
import Login from './pages/Login'
import Register from './pages/Register'
import Dashboard from './pages/Dashboard'
import Layout from './components/layout/Layout'
import './index.css'

function App() {
  const { user, loading } = useAuth()

  if (loading) {
    return <div className="flex items-center justify-center h-screen">Cargando...</div>
  }

  return (
    <BrowserRouter>
      <Routes>
        <Route path="/login" element={!user ? <Login /> : <Navigate to="/" />} />
        <Route path="/register" element={!user ? <Register /> : <Navigate to="/" />} />
        <Route path="/" element={user ? <Layout /> : <Navigate to="/login" />}>
          <Route index element={<Dashboard />} />
        </Route>
      </Routes>
    </BrowserRouter>
  )
}

export default App
EOF

# Hook de auth
cat > src/hooks/useAuth.ts << 'EOF'
import { useEffect, useState } from 'react'
import { supabase } from '../lib/supabase'
import { User } from '@supabase/supabase-js'

export function useAuth() {
  const [user, setUser] = useState<User | null>(null)
  const [loading, setLoading] = useState(true)

  useEffect(() => {
    // Obtener sesión actual
    supabase.auth.getSession().then(({ data: { session } }) => {
      setUser(session?.user ?? null)
      setLoading(false)
    })

    // Escuchar cambios
    const { data: { subscription } } = supabase.auth.onAuthStateChange((_event, session) => {
      setUser(session?.user ?? null)
    })

    return () => subscription.unsubscribe()
  }, [])

  const signIn = async (email: string, password: string) => {
    return supabase.auth.signInWithPassword({ email, password })
  }

  const signUp = async (email: string, password: string) => {
    return supabase.auth.signUp({ email, password })
  }

  const signOut = () => supabase.auth.signOut()

  return { user, loading, signIn, signUp, signOut }
}
EOF

# Páginas básicas
mkdir -p src/pages

cat > src/pages/Login.tsx << 'EOF'
import { useState } from 'react'
import { useNavigate, Link } from 'react-router-dom'
import { useAuth } from '../hooks/useAuth'

export default function Login() {
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [error, setError] = useState('')
  const { signIn } = useAuth()
  const navigate = useNavigate()

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault()
    setError('')
    
    const { error } = await signIn(email, password)
    if (error) {
      setError(error.message)
    } else {
      navigate('/')
    }
  }

  return (
    <div className="min-h-screen flex items-center justify-center bg-gray-50">
      <div className="card w-full max-w-md">
        <h1 className="text-2xl font-bold text-center mb-6">FacturaYa</h1>
        
        {error && (
          <div className="bg-red-100 text-red-700 p-3 rounded-lg mb-4">
            {error}
          </div>
        )}
        
        <form onSubmit={handleSubmit} className="space-y-4">
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">
              Email
            </label>
            <input
              type="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className="input-field"
              required
            />
          </div>
          
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">
              Contraseña
            </label>
            <input
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              className="input-field"
              required
            />
          </div>
          
          <button type="submit" className="btn-primary w-full">
            Iniciar sesión
          </button>
        </form>
        
        <p className="mt-4 text-center text-sm text-gray-600">
          ¿No tenés cuenta?{' '}
          <Link to="/register" className="text-primary-600 hover:underline">
            Registrate
          </Link>
        </p>
      </div>
    </div>
  )
}
EOF

cat > src/pages/Register.tsx << 'EOF'
import { useState } from 'react'
import { useNavigate, Link } from 'react-router-dom'
import { useAuth } from '../hooks/useAuth'

export default function Register() {
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [error, setError] = useState('')
  const { signUp } = useAuth()
  const navigate = useNavigate()

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault()
    setError('')
    
    const { error } = await signUp(email, password)
    if (error) {
      setError(error.message)
    } else {
      navigate('/')
    }
  }

  return (
    <div className="min-h-screen flex items-center justify-center bg-gray-50">
      <div className="card w-full max-w-md">
        <h1 className="text-2xl font-bold text-center mb-6">Crear cuenta</h1>
        
        {error && (
          <div className="bg-red-100 text-red-700 p-3 rounded-lg mb-4">
            {error}
          </div>
        )}
        
        <form onSubmit={handleSubmit} className="space-y-4">
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">
              Email
            </label>
            <input
              type="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className="input-field"
              required
            />
          </div>
          
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">
              Contraseña
            </label>
            <input
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              className="input-field"
              required
              minLength={6}
            />
          </div>
          
          <button type="submit" className="btn-primary w-full">
            Crear cuenta
          </button>
        </form>
        
        <p className="mt-4 text-center text-sm text-gray-600">
          ¿Ya tenés cuenta?{' '}
          <Link to="/login" className="text-primary-600 hover:underline">
            Iniciá sesión
          </Link>
        </p>
      </div>
    </div>
  )
}
EOF

cat > src/pages/Dashboard.tsx << 'EOF'
export default function Dashboard() {
  return (
    <div className="space-y-6">
      <h1 className="text-3xl font-bold">Dashboard</h1>
      
      <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
        <div className="card">
          <p className="text-sm text-gray-600">Facturas este mes</p>
          <p className="text-3xl font-bold text-primary-600">0</p>
        </div>
        
        <div className="card">
          <p className="text-sm text-gray-600">Total facturado</p>
          <p className="text-3xl font-bold text-green-600">$0</p>
        </div>
        
        <div className="card">
          <p className="text-sm text-gray-600">Pendiente de cobro</p>
          <p className="text-3xl font-bold text-orange-600">$0</p>
        </div>
      </div>
      
      <div className="card">
        <h2 className="text-lg font-semibold mb-4">Acciones rápidas</h2>
        <div className="flex gap-3">
          <button className="btn-primary">
            + Nueva factura
          </button>
          <button className="btn-secondary">
            + Nuevo cliente
          </button>
        </div>
      </div>
    </div>
  )
}
EOF

cat > src/components/layout/Layout.tsx << 'EOF'
import { Outlet, Link, useLocation } from 'react-router-dom'
import { useAuth } from '../../hooks/useAuth'
import { LogOut, FileText, Users, Settings, Home } from 'lucide-react'

export default function Layout() {
  const { signOut } = useAuth()
  const location = useLocation()

  const navItems = [
    { path: '/', icon: Home, label: 'Dashboard' },
    { path: '/facturas', icon: FileText, label: 'Facturas' },
    { path: '/clientes', icon: Users, label: 'Clientes' },
    { path: '/configuracion', icon: Settings, label: 'Configuración' },
  ]

  return (
    <div className="min-h-screen bg-gray-50">
      {/* Sidebar */}
      <aside className="fixed left-0 top-0 h-full w-64 bg-white border-r border-gray-200">
        <div className="p-6">
          <h1 className="text-xl font-bold text-primary-600">FacturaYa</h1>
        </div>
        
        <nav className="px-4 space-y-1">
          {navItems.map((item) => (
            <Link
              key={item.path}
              to={item.path}
              className={`flex items-center gap-3 px-4 py-3 rounded-lg transition-colors ${
                location.pathname === item.path
                  ? 'bg-primary-50 text-primary-700'
                  : 'text-gray-600 hover:bg-gray-100'
              }`}
            >
              <item.icon size={20} />
              <span>{item.label}</span>
            </Link>
          ))}
        </nav>
        
        <div className="absolute bottom-0 left-0 right-0 p-4">
          <button
            onClick={signOut}
            className="flex items-center gap-3 px-4 py-3 w-full text-gray-600 hover:bg-gray-100 rounded-lg transition-colors"
          >
            <LogOut size={20} />
            <span>Cerrar sesión</span>
          </button>
        </div>
      </aside>

      {/* Main content */}
      <main className="ml-64 p-8">
        <Outlet />
      </main>
    </div>
  )
}
EOF

# .env.example
cat > .env.example << 'EOF'
VITE_SUPABASE_URL=tu_supabase_url
VITE_SUPABASE_ANON_KEY=tu_supabase_anon_key
EOF

# README
cat > README.md << 'EOF'
# FacturaYa

Facturación AFIP simple con cobro integrado MercadoPago.

## Setup

1. Clonar repo
2. `npm install`
3. Copiar `.env.example` a `.env` y configurar credenciales de Supabase
4. Ejecutar `database/schema.sql` en Supabase
5. `npm run dev`

## Estructura

- `src/pages/` - Páginas/rutas
- `src/components/` - Componentes React
- `src/hooks/` - Custom hooks
- `src/lib/` - Configuraciones (Supabase, etc.)
- `src/types/` - TypeScript types
- `supabase/functions/` - Edge functions

## Roadmap MVP

Ver `MVP.md`
EOF

echo "✅ Setup completo!"
echo ""
echo "Próximos pasos:"
echo "1. Configurar Supabase (crear proyecto, ejecutar schema.sql)"
echo "2. Copiar .env.example a .env con tus credenciales"
echo "3. npm run dev"
echo ""
echo "Estructura creada en: $(pwd)"
