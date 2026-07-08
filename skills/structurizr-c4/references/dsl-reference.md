# Referencia condensada — Structurizr DSL

Referencia rápida para escribir `workspace.dsl`. Docs completas: https://docs.structurizr.com/dsl

## Estructura general

```
workspace "Nombre" "Descripción" {
    !identifiers hierarchical      // IDs jerárquicos: system.container.component
    model { ... }
    views { ... }
}
```

Directivas útiles:
- `!identifiers hierarchical` — permite referir `sistema.contenedor` (recomendado).
- `!include <archivo|directorio|url>` — divide el modelo en varios archivos.
- `!docs <dir>` / `!adrs <dir>` — adjunta documentación / ADRs (Markdown/AsciiDoc).

## Model

Elementos (cada uno acepta `descripción`, y contenedores/componentes además `tecnología`, y `tags` opcionales):

```
model {
    user = person "Usuario" "Descripción"

    sistema = softwareSystem "Sistema" "Descripción" {
        web = container "Web App" "Descripción" "Angular"
        api = container "API" "Descripción" "Spring Boot" {
            ctrl = component "Controller" "Endpoints REST" "Spring MVC"
            svc  = component "Service" "Lógica de negocio" "Spring"
        }
        db = container "Base de datos" "Descripción" "PostgreSQL" {
            tags "Database"
        }
    }

    externo = softwareSystem "Sistema externo" {
        tags "External"
    }
}
```

Tipos: `person`, `softwareSystem`, `container`, `component`, `deploymentNode`, `infrastructureNode`, `containerInstance`, `softwareSystemInstance`.

### Relaciones

```
origen -> destino "Descripción (intención)" "Tecnología"
user -> sistema.web "Usa" "HTTPS"
sistema.api -> db "Lee y escribe" "JDBC"
```

- Siempre etiqueta la **intención** (no solo "Usa" a secas cuando puedas ser específico) y la **tecnología/protocolo**.
- Unidireccionales por defecto.

### Grupos y despliegue

```
group "Equipo A" { s1 = softwareSystem "S1"; s2 = softwareSystem "S2" }

deploymentEnvironment "Producción" {
    deploymentNode "AWS" {
        deploymentNode "EKS" "Kubernetes" {
            apiInstance = containerInstance sistema.api
        }
    }
}
```

## Views

```
views {
    systemLandscape "landscape" { include *; autolayout lr }
    systemContext sistema "contexto" { include *; autolayout lr }
    container sistema "contenedores" { include *; autolayout lr }
    component sistema.api "componentes-api" { include *; autolayout tb }
    dynamic sistema "flujo" "Descripción" {
        user -> sistema.web "1. Abre"
        sistema.web -> sistema.api "2. Llama" "REST"
        autolayout lr
    }
    deployment sistema "Producción" "despliegue" { include *; autolayout lr }

    styles {
        element "Person"   { shape Person }
        element "Database" { shape Cylinder }
        element "External" { background #999999 color #ffffff }
    }
    // theme default   (opcional; carga estilos remotos, el cloud service llega a EOL en 2026)
}
```

### Expresiones include/exclude

- `*` — todos los elementos.
- `*?` — wildcard reluctante (solo elementos conectados directamente).
- `element.tag==Tag` / `element.tag!=Tag`
- `element.type==Container` / `element.parent==identificador`
- `->identificador->` — el elemento y sus conexiones entrantes/salientes.
- `relationship==*` — todas las relaciones.
- Combinar con `&&` / `||`. Entrecomillar si hay espacios: `include "element.tag==Mi Tag"`.

### autoLayout

- `autolayout tb` (arriba→abajo, por defecto), `lr` (izq→der), `bt`, `rl`.
- `autolayout lr 300 150` — con separación de rango/nodo.
- Sin `autolayout` se preserva el layout manual guardado desde la UI.

## CLI (vía `strz`)

- Validar: `strz validate [dir]`  → `structurizr.war validate -w workspace.dsl`
- Inspeccionar (buenas prácticas): `strz inspect [dir]`
- Exportar: `strz export [dir] [formato]`  → `-f mermaid|plantuml|c4plantuml|json|websequencediagrams|static|theme`
- Visor: `strz start|restart|stop|status|open`

## Convenciones C4 (recordatorio)

- Cada `container`/`component` con **tecnología** explícita.
- Cada relación con **intención + protocolo**.
- Un solo modelo → múltiples vistas (no dupliques elementos).
- 5–20 elementos por vista; muestra toda dependencia externa; incluye título y leyenda.
- La mayoría de sistemas solo necesitan Context + Container; Component solo cuando aporta.
