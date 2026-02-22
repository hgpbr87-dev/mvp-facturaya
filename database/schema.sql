-- 📦 Esquema de Base de Datos: FacturaYa
-- Supabase PostgreSQL

-- ============================================
-- TABLAS PRINCIPALES
-- ============================================

-- Usuarios (extiende auth.users de Supabase)
CREATE TABLE public.perfiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email VARCHAR(255) NOT NULL,
  nombre VARCHAR(255),
  telefono VARCHAR(50),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Configuración fiscal del usuario
CREATE TABLE public.configuracion_fiscal (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES public.perfiles(id) ON DELETE CASCADE,
  
  -- Datos obligatorios para AFIP
  cuit VARCHAR(13) NOT NULL, -- 20-12345678-9
  razon_social VARCHAR(255) NOT NULL,
  condicion_iva VARCHAR(50) NOT NULL, -- Monotributo, Responsable Inscripto, Exento, etc.
  domicilio_fiscal TEXT NOT NULL,
  inicio_actividades DATE NOT NULL,
  
  -- Punto de venta (por defecto 1 para monotributistas)
  punto_venta INTEGER DEFAULT 1,
  
  -- API TusFacturas (opcional, para usuarios avanzados)
  tusfacturas_api_key VARCHAR(255),
  
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  
  UNIQUE(user_id)
);

-- Clientes del usuario
CREATE TABLE public.clientes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES public.perfiles(id) ON DELETE CASCADE,
  
  nombre VARCHAR(255) NOT NULL,
  cuit VARCHAR(13), -- Opcional para consumidor final
  condicion_iva VARCHAR(50) DEFAULT 'Consumidor Final',
  domicilio TEXT,
  email VARCHAR(255),
  telefono VARCHAR(50),
  
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Facturas emitidas
CREATE TABLE public.facturas (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES public.perfiles(id) ON DELETE CASCADE,
  cliente_id UUID REFERENCES public.clientes(id),
  
  -- Datos de la factura
  tipo VARCHAR(1) NOT NULL, -- A, B, C, M
  numero VARCHAR(20), -- 0001-00000001 (se obtiene de AFIP)
  fecha DATE NOT NULL DEFAULT CURRENT_DATE,
  
  -- Importes
  subtotal DECIMAL(12,2) NOT NULL,
  iva DECIMAL(12,2) DEFAULT 0,
  total DECIMAL(12,2) NOT NULL,
  
  -- Forma de pago
  forma_pago VARCHAR(50) NOT NULL, -- Efectivo, Transferencia, Tarjeta, etc.
  
  -- Estado
  estado VARCHAR(20) DEFAULT 'Pendiente', -- Pendiente, Pagada, Vencida
  
  -- Datos de AFIP (respuesta de API)
  afip_cae VARCHAR(20),
  afip_vencimiento_cae DATE,
  afip_numero VARCHAR(20),
  
  -- Links
  pdf_url TEXT,
  mp_preference_id VARCHAR(255), -- ID de preferencia de MP
  mp_link_pago TEXT,
  
  -- Metadata
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Ítems de factura
CREATE TABLE public.factura_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  factura_id UUID REFERENCES public.facturas(id) ON DELETE CASCADE,
  
  concepto TEXT NOT NULL,
  cantidad DECIMAL(10,2) NOT NULL DEFAULT 1,
  precio_unitario DECIMAL(12,2) NOT NULL,
  subtotal DECIMAL(12,2) NOT NULL,
  
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================
-- ÍNDICES
-- ============================================

CREATE INDEX idx_clientes_user ON public.clientes(user_id);
CREATE INDEX idx_facturas_user ON public.facturas(user_id);
CREATE INDEX idx_facturas_cliente ON public.facturas(cliente_id);
CREATE INDEX idx_facturas_fecha ON public.facturas(fecha);
CREATE INDEX idx_facturas_estado ON public.facturas(estado);
CREATE INDEX idx_factura_items_factura ON public.factura_items(factura_id);

-- ============================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================

-- Perfiles: usuarios solo ven su perfil
ALTER TABLE public.perfiles ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Usuarios ven solo su perfil" ON public.perfiles
  FOR ALL USING (auth.uid() = id);

-- Configuración fiscal: solo el dueño
ALTER TABLE public.configuracion_fiscal ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Solo dueño ve su config fiscal" ON public.configuracion_fiscal
  FOR ALL USING (auth.uid() = user_id);

-- Clientes: solo los del usuario
ALTER TABLE public.clientes ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Usuarios ven solo sus clientes" ON public.clientes
  FOR ALL USING (auth.uid() = user_id);

-- Facturas: solo las del usuario
ALTER TABLE public.facturas ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Usuarios ven solo sus facturas" ON public.facturas
  FOR ALL USING (auth.uid() = user_id);

-- Factura items: solo si la factura es del usuario
ALTER TABLE public.factura_items ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Usuarios ven items de sus facturas" ON public.factura_items
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM public.facturas f 
      WHERE f.id = factura_items.factura_id 
      AND f.user_id = auth.uid()
    )
  );

-- ============================================
-- FUNCIONES ÚTILES
-- ============================================

-- Calcular totales por cliente (quién me debe)
CREATE OR REPLACE FUNCTION public.get_deuda_por_cliente(p_user_id UUID)
RETURNS TABLE (
  cliente_id UUID,
  cliente_nombre VARCHAR(255),
  total_pendiente DECIMAL(12,2),
  cantidad_facturas INTEGER
) AS $$
BEGIN
  RETURN QUERY
  SELECT 
    c.id,
    c.nombre,
    COALESCE(SUM(f.total), 0) as total_pendiente,
    COUNT(f.id)::INTEGER as cantidad_facturas
  FROM public.clientes c
  LEFT JOIN public.facturas f ON f.cliente_id = c.id AND f.estado = 'Pendiente'
  WHERE c.user_id = p_user_id
  GROUP BY c.id, c.nombre
  HAVING COALESCE(SUM(f.total), 0) > 0
  ORDER BY total_pendiente DESC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Actualizar timestamp automáticamente
CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_perfiles_updated_at BEFORE UPDATE ON public.perfiles
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_config_fiscal_updated_at BEFORE UPDATE ON public.configuracion_fiscal
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_clientes_updated_at BEFORE UPDATE ON public.clientes
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_facturas_updated_at BEFORE UPDATE ON public.facturas
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

-- ============================================
-- DATOS DE EJEMPLO (para testing)
-- ============================================

-- Estos se insertarían manualmente para testing
-- INSERT INTO public.clientes (user_id, nombre, cuit, condicion_iva, domicilio) VALUES
-- ('uuid-usuario', 'Cliente Ejemplo', '20123456789', 'Responsable Inscripto', 'Calle Falsa 123');

-- ============================================
-- COMENTARIOS
-- ============================================

COMMENT ON TABLE public.perfiles IS 'Perfiles de usuario extendiendo auth.users';
COMMENT ON TABLE public.configuracion_fiscal IS 'Configuración AFIP del usuario';
COMMENT ON TABLE public.clientes IS 'Clientes de cada usuario';
COMMENT ON TABLE public.facturas IS 'Facturas electrónicas emitidas';
COMMENT ON TABLE public.factura_items IS 'Líneas/items de cada factura';
