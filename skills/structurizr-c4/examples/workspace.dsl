workspace "Ejemplo" "Modelo C4 de ejemplo para el skill structurizr-c4" {

    !identifiers hierarchical

    model {
        user = person "Usuario" "Cliente del sistema"

        system = softwareSystem "Sistema" "Sistema principal de ejemplo" {
            web = container "Web App" "Interfaz de usuario" "Angular"
            api = container "API" "Lógica de negocio y API REST" "Spring Boot"
            db = container "Base de datos" "Almacena datos del negocio" "PostgreSQL" {
                tags "Database"
            }
        }

        mail = softwareSystem "Servicio de correo" "Envío de notificaciones" {
            tags "External"
        }

        user -> system.web "Usa" "HTTPS"
        system.web -> system.api "Consulta y envía datos" "JSON/HTTPS"
        system.api -> system.db "Lee y escribe" "JDBC"
        system.api -> mail "Envía notificaciones con" "SMTP"
    }

    views {
        systemContext system "Contexto" {
            include *
            autolayout lr
        }

        container system "Contenedores" {
            include *
            autolayout lr
        }

        styles {
            element "Person" {
                shape Person
            }
            element "Database" {
                shape Cylinder
            }
            element "External" {
                background #999999
                color #ffffff
            }
        }
    }
}
