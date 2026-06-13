CREATE TABLE usuario (
    id BIGINT PRIMARY KEY,
    nombre_usuario VARCHAR(150) NOT NULL,
    correo VARCHAR(254) NOT NULL,
    contrasena_hash VARCHAR(128) NOT NULL,
    rol VARCHAR(20) NOT NULL,
    telefono VARCHAR(30),
    activo BOOLEAN NOT NULL,
    fecha_ultimo_acceso TIMESTAMP,
    creado_en TIMESTAMP NOT NULL,
    actualizado_en TIMESTAMP NOT NULL
);

CREATE TABLE cliente (
    id BIGINT PRIMARY KEY,
    nombre VARCHAR(150) NOT NULL,
    telefono VARCHAR(30),
    correo VARCHAR(254),
    direccion TEXT,
    tipo_cliente VARCHAR(30) NOT NULL,
    usuario_id BIGINT,
    creado_en TIMESTAMP NOT NULL,
    actualizado_en TIMESTAMP NOT NULL,
    FOREIGN KEY (usuario_id) REFERENCES usuario(id)
);

CREATE TABLE lote (
    id BIGINT PRIMARY KEY,
    codigo VARCHAR(50) NOT NULL,
    fecha_inicio DATE NOT NULL,
    fecha_fin DATE,
    cantidad_inicial INTEGER NOT NULL,
    cantidad_actual INTEGER NOT NULL,
    etapa VARCHAR(30) NOT NULL,
    estado VARCHAR(30) NOT NULL,
    resumen_cierre JSON,
    creado_en TIMESTAMP NOT NULL,
    actualizado_en TIMESTAMP NOT NULL
);

CREATE TABLE produccion_diaria (
    id BIGINT PRIMARY KEY,
    lote_id BIGINT NOT NULL,
    fecha DATE NOT NULL,
    stock_anterior INTEGER NOT NULL,
    stock_actual INTEGER NOT NULL,
    observacion TEXT,
    creado_por_id BIGINT,
    creado_en TIMESTAMP NOT NULL,
    FOREIGN KEY (lote_id) REFERENCES lote(id),
    FOREIGN KEY (creado_por_id) REFERENCES usuario(id)
);

CREATE TABLE categoria_huevo (
    codigo VARCHAR(20) PRIMARY KEY,
    nombre VARCHAR(80) NOT NULL,
    descripcion TEXT,
    activo BOOLEAN NOT NULL
);

CREATE TABLE detalle_produccion (
    id BIGINT PRIMARY KEY,
    produccion_id BIGINT NOT NULL,
    categoria_huevo_codigo VARCHAR(20) NOT NULL,
    cantidad INTEGER NOT NULL,
    FOREIGN KEY (produccion_id) REFERENCES produccion_diaria(id),
    FOREIGN KEY (categoria_huevo_codigo) REFERENCES categoria_huevo(codigo)
);

CREATE TABLE inventario_huevo (
    id BIGINT PRIMARY KEY,
    categoria_huevo_codigo VARCHAR(20) NOT NULL,
    stock_actual INTEGER NOT NULL,
    stock_minimo INTEGER NOT NULL,
    precio_por_maple DECIMAL(10,2) NOT NULL,
    precio_por_paquete DECIMAL(10,2),
    precio_publico DECIMAL(10,2) NOT NULL,
    descripcion TEXT,
    activo BOOLEAN NOT NULL,
    creado_en TIMESTAMP,
    actualizado_en TIMESTAMP NOT NULL,
    FOREIGN KEY (categoria_huevo_codigo) REFERENCES categoria_huevo(codigo)
);

CREATE TABLE movimiento_huevo (
    id BIGINT PRIMARY KEY,
    fecha DATE NOT NULL,
    tipo_movimiento VARCHAR(20) NOT NULL,
    categoria_huevo_codigo VARCHAR(20) NOT NULL,
    cantidad INTEGER NOT NULL,
    descripcion TEXT,
    origen VARCHAR(20) NOT NULL,
    creado_por_id BIGINT,
    creado_en TIMESTAMP NOT NULL,
    FOREIGN KEY (categoria_huevo_codigo) REFERENCES categoria_huevo(codigo),
    FOREIGN KEY (creado_por_id) REFERENCES usuario(id)
);

CREATE TABLE insumo (
    id BIGINT PRIMARY KEY,
    nombre VARCHAR(150) NOT NULL,
    categoria VARCHAR(100) NOT NULL,
    unidad VARCHAR(30) NOT NULL,
    stock_actual DECIMAL(12,2) NOT NULL,
    stock_minimo DECIMAL(12,2) NOT NULL,
    creado_en TIMESTAMP NOT NULL,
    actualizado_en TIMESTAMP NOT NULL
);

CREATE TABLE movimiento_insumo (
    id BIGINT PRIMARY KEY,
    insumo_id BIGINT NOT NULL,
    fecha DATE NOT NULL,
    tipo_movimiento VARCHAR(20) NOT NULL,
    cantidad DECIMAL(12,2) NOT NULL,
    descripcion TEXT,
    creado_por_id BIGINT,
    creado_en TIMESTAMP NOT NULL,
    FOREIGN KEY (insumo_id) REFERENCES insumo(id),
    FOREIGN KEY (creado_por_id) REFERENCES usuario(id)
);

CREATE TABLE equipo_herramienta (
    id BIGINT PRIMARY KEY,
    nombre VARCHAR(150) NOT NULL,
    tipo_equipo VARCHAR(100) NOT NULL,
    cantidad INTEGER NOT NULL,
    estado VARCHAR(30) NOT NULL,
    fecha_compra DATE,
    observacion TEXT,
    creado_en TIMESTAMP NOT NULL,
    actualizado_en TIMESTAMP NOT NULL
);

CREATE TABLE uso_equipo_lote (
    id BIGINT PRIMARY KEY,
    lote_id BIGINT NOT NULL,
    equipo_id BIGINT NOT NULL,
    cantidad_usada INTEGER NOT NULL,
    fecha DATE NOT NULL,
    observacion TEXT,
    creado_en TIMESTAMP NOT NULL,
    FOREIGN KEY (lote_id) REFERENCES lote(id),
    FOREIGN KEY (equipo_id) REFERENCES equipo_herramienta(id)
);

CREATE TABLE ubicacion_entrega (
    id BIGINT PRIMARY KEY,
    cliente_id BIGINT NOT NULL,
    direccion TEXT NOT NULL,
    referencia TEXT,
    latitud DECIMAL(9,6),
    longitud DECIMAL(9,6),
    creado_en TIMESTAMP NOT NULL,
    FOREIGN KEY (cliente_id) REFERENCES cliente(id)
);

CREATE TABLE pedido (
    id BIGINT PRIMARY KEY,
    cliente_id BIGINT NOT NULL,
    ubicacion_entrega_id BIGINT,
    fecha_pedido DATE NOT NULL,
    fecha_entrega DATE,
    hora_entrega TIME,
    metodo_pago VARCHAR(20) NOT NULL,
    estado VARCHAR(30) NOT NULL,
    total DECIMAL(12,2) NOT NULL,
    observacion TEXT,
    inventario_descontado BOOLEAN NOT NULL,
    creado_en TIMESTAMP NOT NULL,
    actualizado_en TIMESTAMP NOT NULL,
    FOREIGN KEY (cliente_id) REFERENCES cliente(id),
    FOREIGN KEY (ubicacion_entrega_id) REFERENCES ubicacion_entrega(id)
);

CREATE TABLE detalle_pedido (
    id BIGINT PRIMARY KEY,
    pedido_id BIGINT NOT NULL,
    categoria_huevo_codigo VARCHAR(20) NOT NULL,
    tipo_unidad VARCHAR(10) NOT NULL,
    cantidad INTEGER NOT NULL,
    cantidad_huevos INTEGER NOT NULL,
    precio_unitario DECIMAL(10,2) NOT NULL,
    subtotal DECIMAL(12,2) NOT NULL,
    FOREIGN KEY (pedido_id) REFERENCES pedido(id),
    FOREIGN KEY (categoria_huevo_codigo) REFERENCES categoria_huevo(codigo)
);

CREATE TABLE venta (
    id BIGINT PRIMARY KEY,
    cliente_id BIGINT NOT NULL,
    pedido_id BIGINT,
    fecha DATE NOT NULL,
    metodo_pago VARCHAR(20) NOT NULL,
    total DECIMAL(12,2) NOT NULL,
    origen VARCHAR(20) NOT NULL,
    creado_por_id BIGINT,
    creado_en TIMESTAMP NOT NULL,
    FOREIGN KEY (cliente_id) REFERENCES cliente(id),
    FOREIGN KEY (pedido_id) REFERENCES pedido(id),
    FOREIGN KEY (creado_por_id) REFERENCES usuario(id)
);

CREATE TABLE detalle_venta (
    id BIGINT PRIMARY KEY,
    venta_id BIGINT NOT NULL,
    lote_id BIGINT,
    categoria_huevo_codigo VARCHAR(20) NOT NULL,
    cantidad INTEGER NOT NULL,
    precio_unitario DECIMAL(10,2) NOT NULL,
    subtotal DECIMAL(12,2) NOT NULL,
    FOREIGN KEY (venta_id) REFERENCES venta(id),
    FOREIGN KEY (lote_id) REFERENCES lote(id),
    FOREIGN KEY (categoria_huevo_codigo) REFERENCES categoria_huevo(codigo)
);

CREATE TABLE egreso (
    id BIGINT PRIMARY KEY,
    fecha DATE NOT NULL,
    tipo_egreso VARCHAR(30) NOT NULL,
    etapa VARCHAR(30) NOT NULL,
    monto DECIMAL(12,2) NOT NULL,
    lote_id BIGINT,
    descripcion TEXT,
    creado_por_id BIGINT,
    creado_en TIMESTAMP NOT NULL,
    actualizado_en TIMESTAMP NOT NULL,
    FOREIGN KEY (lote_id) REFERENCES lote(id),
    FOREIGN KEY (creado_por_id) REFERENCES usuario(id)
);

CREATE TABLE monitoreo_lote (
    id BIGINT PRIMARY KEY,
    lote_id BIGINT NOT NULL,
    fecha DATE NOT NULL,
    aves_vivas INTEGER NOT NULL,
    mortalidad_diaria INTEGER NOT NULL,
    peso_promedio DECIMAL(8,2),
    temperatura DECIMAL(5,2),
    humedad DECIMAL(5,2),
    estado_salud VARCHAR(30) NOT NULL,
    puntaje_riesgo SMALLINT NOT NULL,
    nivel_riesgo VARCHAR(20) NOT NULL,
    resumen_prediccion TEXT,
    razones_riesgo JSON,
    recomendaciones JSON,
    sugerencias_vacunas JSON,
    observaciones TEXT,
    creado_por_id BIGINT,
    creado_en TIMESTAMP NOT NULL,
    FOREIGN KEY (lote_id) REFERENCES lote(id),
    FOREIGN KEY (creado_por_id) REFERENCES usuario(id)
);

CREATE TABLE evento_sanitario (
    id BIGINT PRIMARY KEY,
    lote_id BIGINT NOT NULL,
    fecha DATE NOT NULL,
    tipo_evento VARCHAR(30) NOT NULL,
    descripcion TEXT NOT NULL,
    responsable VARCHAR(150) NOT NULL,
    creado_por_id BIGINT,
    creado_en TIMESTAMP NOT NULL,
    FOREIGN KEY (lote_id) REFERENCES lote(id),
    FOREIGN KEY (creado_por_id) REFERENCES usuario(id)
);

CREATE TABLE reporte_mensual (
    id BIGINT PRIMARY KEY,
    mes SMALLINT NOT NULL,
    anio SMALLINT NOT NULL,
    total_ingresos DECIMAL(12,2) NOT NULL,
    total_egresos DECIMAL(12,2) NOT NULL,
    ganancia_perdida DECIMAL(12,2) NOT NULL,
    creado_en TIMESTAMP NOT NULL
);

CREATE TABLE notificacion (
    id BIGINT PRIMARY KEY,
    usuario_id BIGINT,
    titulo VARCHAR(150) NOT NULL,
    mensaje TEXT NOT NULL,
    tipo_notificacion VARCHAR(30) NOT NULL,
    leido BOOLEAN NOT NULL,
    creado_en TIMESTAMP NOT NULL,
    FOREIGN KEY (usuario_id) REFERENCES usuario(id)
);

CREATE TABLE testimonio_cliente (
    id BIGINT PRIMARY KEY,
    cliente_id BIGINT,
    nombre VARCHAR(80) NOT NULL,
    comentario TEXT NOT NULL,
    activo BOOLEAN NOT NULL,
    creado_en TIMESTAMP NOT NULL,
    FOREIGN KEY (cliente_id) REFERENCES cliente(id)
);
