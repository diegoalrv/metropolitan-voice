# Referencia Rápida - Mensajes WebSocket

## 📡 Conexión

```python
WS_URL = "ws://localhost:8000/ws/room/{ROOM_NAME}/?role={CLIENT_ROLE}"
```

**Parámetros:**
- `ROOM_NAME`: Nombre del room (ej: "map_room")
- `CLIENT_ROLE`: Rol del cliente (ej: "controller", "viewer")

---

## 🔧 Todas las Funciones Disponibles

### 1. Chat Message
Enviar mensajes de chat entre usuarios.

**Python:**
```python
client.send_chat_message("Hola desde Python!")
```

**JSON:**
```json
{
  "type": "chat_message",
  "message": "Hola desde Python!"
}
```

---

### 2. Set Layer State
Controlar visibilidad de capas (activar/desactivar).

**Python:**
```python
client.set_layer_state(layer_id=1, is_on=True)
```

**JSON:**
```json
{
  "type": "set_layer_state",
  "data": {
    "layer_id": 1,
    "state": {
      "is_on": true
    }
  }
}
```

**Parámetros:**
- `layer_id` (int): ID de la capa
- `is_on` (bool): True para mostrar, False para ocultar

---

### 3. Set Layer Colormap State
Actualizar la visualización de colores de una capa.

**Python:**
```python
client.set_layer_colormap(
    layer_id=1,
    current_min=0.0,
    current_max=100.0,
    name='viridis',
    fallback='#ffffff'
)
```

**JSON:**
```json
{
  "type": "set_layer_colormap_state",
  "data": {
    "layer_id": 1,
    "colormap": {
      "current_min": 0.0,
      "current_max": 100.0,
      "name": "viridis",
      "fallback": "#ffffff"
    }
  }
}
```

**Parámetros:**
- `layer_id` (int): ID de la capa
- `current_min` (float, opcional): Valor mínimo del rango
- `current_max` (float, opcional): Valor máximo del rango
- `name` (str, opcional): Nombre del colormap ('viridis', 'magma', 'plasma', etc.)
- `fallback` (str, opcional): Color de fallback en formato hex

---

### 4. Set Time State
Controlar animaciones temporales.

**Python:**
```python
# Iniciar animación
client.set_time_state(
    time=0.0,
    playing=True,
    duration=100.0,
    looping=True
)

# Pausar
client.set_time_state(playing=False)

# Avanzar a tiempo específico
client.set_time_state(time=50.0)
```

**JSON:**
```json
{
  "type": "set_time_state",
  "data": {
    "time": 0.0,
    "playing": true,
    "duration": 100.0,
    "looping": true
  }
}
```

**Parámetros:**
- `time` (float, opcional): Timestamp actual
- `playing` (bool, opcional): True si está reproduciendo
- `duration` (float, opcional): Duración total de la animación
- `looping` (bool, opcional): True si debe repetirse

---

### 5. Ask Time State
Solicitar el estado temporal actual.

**Python:**
```python
client.ask_time_state()
```

**JSON:**
```json
{
  "type": "ask_time_state"
}
```

---

### 6. Set Selection State
Actualizar qué capa está seleccionada.

**Python:**
```python
# Seleccionar capa
client.set_selection_state(selected_layer_id=5)

# Seleccionar con padre
client.set_selection_state(
    selected_layer_id=8,
    parent_layer_id=5
)

# Deseleccionar
client.set_selection_state(
    selected_layer_id=None,
    parent_layer_id=None
)
```

**JSON:**
```json
{
  "type": "set_selection_state",
  "data": {
    "selectedLayerId": 5,
    "parentLayerId": 3
  }
}
```

**Parámetros:**
- `selectedLayerId` (int/null, opcional): ID de la capa seleccionada
- `parentLayerId` (int/null, opcional): ID de la capa padre

---

## 📨 Mensajes que Recibirás

Todos los mensajes broadcast incluyen:

```json
{
  "type": "set_layer_state",  // tipo del mensaje original
  "data": { ... },             // datos del mensaje
  "sender": "channel_name",    // quien lo envió
  "user_id": 123,              // ID del usuario (si está autenticado)
  "timestamp": 1638360000.0    // timestamp del mensaje
}
```

### Mensajes Especiales

**Welcome (al conectar):**
```json
{
  "type": "welcome",
  "message": "WebSocket conectado"
}
```

**Error:**
```json
{
  "type": "error",
  "message": "Layer 999 not found"
}
```

---

## 🎯 Casos de Uso Comunes

### Caso 1: Mostrar una Capa
```python
client.set_layer_state(layer_id=1, is_on=True)
```

### Caso 2: Configurar Visualización Completa
```python
# Activar capa
client.set_layer_state(layer_id=2, is_on=True)

# Configurar colormap
client.set_layer_colormap(
    layer_id=2,
    current_min=0.0,
    current_max=100.0,
    name='viridis'
)
```

### Caso 3: Animación Temporal
```python
# Iniciar
client.set_time_state(time=0.0, playing=True, duration=60.0, looping=True)

# Esperar...
time.sleep(5)

# Pausar
client.set_time_state(playing=False)

# Avanzar
client.set_time_state(time=30.0)

# Reanudar
client.set_time_state(playing=True)
```

### Caso 4: Seleccionar y Analizar
```python
# Seleccionar capa
client.set_selection_state(selected_layer_id=3)

# Ajustar visualización para análisis
client.set_layer_colormap(
    layer_id=3,
    current_min=10.0,
    current_max=90.0
)
```

---

## 🤖 Integración con LLM

Las funciones se pueden usar como herramientas (tools) de un LLM:

```python
class MapControlTools:
    def show_layer(self, layer_id: int) -> str:
        """Muestra una capa en el mapa"""
        self.client.set_layer_state(layer_id=layer_id, is_on=True)
        return f"Capa {layer_id} activada"
    
    def hide_layer(self, layer_id: int) -> str:
        """Oculta una capa del mapa"""
        self.client.set_layer_state(layer_id=layer_id, is_on=False)
        return f"Capa {layer_id} desactivada"
    
    def adjust_color_range(self, layer_id: int, min_val: float, max_val: float) -> str:
        """Ajusta el rango de colores de una capa"""
        self.client.set_layer_colormap(
            layer_id=layer_id,
            current_min=min_val,
            current_max=max_val
        )
        return f"Rango ajustado a [{min_val}, {max_val}]"
    
    def start_animation(self, duration: float = 100.0) -> str:
        """Inicia animación temporal"""
        self.client.set_time_state(
            time=0.0,
            playing=True,
            duration=duration,
            looping=True
        )
        return f"Animación iniciada ({duration}s)"
```

**Ejemplo de uso con LLM:**
```
User: "Muestra la capa 1 y ajusta el rango de colores entre 0 y 50"

LLM Tools:
1. show_layer(1)
2. adjust_color_range(1, 0.0, 50.0)

Response: "Listo! He activado la capa 1 y ajustado el rango de colores entre 0 y 50."
```

---

## 💡 Tips

1. **Usar Context Manager:** Asegura desconexión automática
   ```python
   with MapWebSocketClient(url) as client:
       client.set_layer_state(1, True)
   ```

2. **Agregar Delays:** Entre mensajes para no saturar
   ```python
   client.set_layer_state(1, True)
   time.sleep(0.5)
   client.set_layer_state(2, True)
   ```

3. **Callbacks para Eventos:** Escuchar cambios en tiempo real
   ```python
   def on_change(message):
       print(f"Cambio: {message['type']}")
   
   client.add_message_callback(on_change)
   ```

4. **Debug Mode:** Activar para desarrollo
   ```python
   client = MapWebSocketClient(url, debug=True)
   ```

---

## 📚 Recursos

- **Notebook Completo:** `websocket_client_examples.ipynb`
- **Documentación Backend:** Revisar `consumers.py` para detalles de implementación
- **Documentación Frontend:** Revisar `wsService.ts` para protocolo TypeScript

---

## ⚠️ Notas Importantes

1. **Autenticación:** Actualmente el backend NO valida autenticación (revisar revisión del backend)
2. **Rate Limiting:** No hay límite de mensajes implementado en el backend actual
3. **IDs de Capas:** Deben existir en la base de datos o recibirás error
4. **Formato JSON:** Todos los mensajes deben ser JSON válido
5. **Thread Safety:** La clase usa threading interno, es thread-safe para uso normal

---

## 🔍 Debugging

### Ver mensajes recibidos:
```python
print(client.messages)  # Lista de todos los mensajes
```

### Esperar mensaje específico:
```python
msg = client.wait_for_message('set_layer_state', timeout=5)
if msg:
    print(f"Recibido: {msg}")
```

### Verificar conexión:
```python
if client.connected:
    print("Conectado!")
```

---

## 📋 Checklist de Implementación

- [ ] Instalar `websocket-client`: `pip install websocket-client`
- [ ] Configurar `WS_URL` con tu servidor
- [ ] Conectar: `client.connect()`
- [ ] Enviar mensajes según necesidad
- [ ] Desconectar: `client.disconnect()` (o usar `with`)

---

## 🎓 Siguiente Paso

Usar el **Jupyter Notebook** (`websocket_client_examples.ipynb`) que contiene:
- Clase completa del cliente
- 8+ ejemplos ejecutables
- Integración con LLM Tools
- Monitor de mensajes en tiempo real
