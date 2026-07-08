#!/usr/bin/env bash
# strz — CLI para Structurizr vNext en local, sin Docker.
# Fuente de verdad del skill structurizr-c4. Autónomo: compila el .war si falta.
set -euo pipefail

STRZ_HOME="${STRZ_HOME:-$HOME/.local/share/structurizr}"
STRZ_WAR="${STRZ_WAR:-$STRZ_HOME/structurizr.war}"
STRZ_REPO="${STRZ_REPO:-$STRZ_HOME/repo}"
STRZ_RUN_DIR="${STRZ_RUN_DIR:-$STRZ_HOME/run}"
STRZ_PORT="${STRZ_PORT:-8080}"
STRZ_REPO_URL="${STRZ_REPO_URL:-https://github.com/structurizr/structurizr.git}"

err()  { printf 'strz: ERROR: %s\n' "$*" >&2; }
info() { printf 'strz: %s\n' "$*" >&2; }

require_java() {
  command -v java >/dev/null 2>&1 || { err "Java no encontrado. Instala Java 21+ (p.ej. 'sdk install java 21.0.9-amzn')."; exit 1; }
}

require_war() {
  [ -f "$STRZ_WAR" ] || { err "No existe el .war en $STRZ_WAR. Ejecuta 'strz setup'."; exit 1; }
}

# Resuelve el directorio del workspace: arg explícito > ./docs/architecture > directorio actual.
resolve_dir() {
  local d="${1:-}"
  if [ -n "$d" ]; then printf '%s\n' "$d"; return; fi
  if [ -d "docs/architecture" ]; then printf '%s\n' "docs/architecture"; return; fi
  printf '%s\n' "."
}

pidfile() { printf '%s\n' "$STRZ_RUN_DIR/$STRZ_PORT.pid"; }

is_running() {
  local pf; pf="$(pidfile)"
  [ -f "$pf" ] && kill -0 "$(cat "$pf")" 2>/dev/null
}

require_workspace() {
  local ws="$1"
  [ -f "$ws" ] || { err "No existe $ws (crea el workspace.dsl o pasa el directorio correcto)."; exit 1; }
}

cmd_setup() {
  require_java
  mkdir -p "$STRZ_HOME"
  if [ ! -d "$STRZ_REPO/.git" ]; then
    info "Clonando Structurizr vNext en $STRZ_REPO ..."
    git clone --depth 1 "$STRZ_REPO_URL" "$STRZ_REPO"
  fi
  cmd_build
}

cmd_build() {
  require_java
  [ -d "$STRZ_REPO/.git" ] || { err "No hay repo en $STRZ_REPO. Ejecuta 'strz setup'."; exit 1; }
  info "Compilando structurizr-application (unos minutos la primera vez) ..."
  ( cd "$STRZ_REPO" && ./mvnw -q -Dmaven.test.skip=true -am -pl structurizr-application package )
  cp "$STRZ_REPO/structurizr-application/target/structurizr-1.0.0.war" "$STRZ_WAR"
  info "Listo: $STRZ_WAR"
}

cmd_update() {
  [ -d "$STRZ_REPO/.git" ] || { err "No hay repo en $STRZ_REPO. Ejecuta 'strz setup'."; exit 1; }
  info "Actualizando fuente ..."
  git -C "$STRZ_REPO" pull --ff-only
  cmd_build
}

cmd_start() {
  require_java; require_war
  local dir; dir="$(resolve_dir "${1:-}")"
  mkdir -p "$STRZ_RUN_DIR" "$dir"
  if is_running; then
    info "Ya hay una instancia en el puerto $STRZ_PORT (PID $(cat "$(pidfile)")). Usa 'strz restart'."
    return 0
  fi
  local log="$STRZ_RUN_DIR/$STRZ_PORT.log"
  info "Levantando Structurizr en http://localhost:$STRZ_PORT (dir: $dir) ..."
  nohup java -Dserver.port="$STRZ_PORT" -jar "$STRZ_WAR" local "$dir" >"$log" 2>&1 &
  echo $! > "$(pidfile)"
  printf '%s\n' "$dir" > "$STRZ_RUN_DIR/$STRZ_PORT.dir"
  info "PID $(cat "$(pidfile)") · log: $log"
  info "Espera unos segundos y abre con 'strz open'."
}

cmd_stop() {
  local pf; pf="$(pidfile)"
  if is_running; then
    kill "$(cat "$pf")" 2>/dev/null || true
    info "Detenido (puerto $STRZ_PORT)."
  else
    info "No hay instancia corriendo en el puerto $STRZ_PORT."
  fi
  rm -f "$pf"
}

cmd_restart() { cmd_stop; sleep 1; cmd_start "${1:-}"; }

cmd_status() {
  if is_running; then
    local dir=""; [ -f "$STRZ_RUN_DIR/$STRZ_PORT.dir" ] && dir="$(cat "$STRZ_RUN_DIR/$STRZ_PORT.dir")"
    info "CORRIENDO · puerto $STRZ_PORT · PID $(cat "$(pidfile)") · dir: $dir · http://localhost:$STRZ_PORT"
  else
    info "DETENIDO · puerto $STRZ_PORT"
  fi
}

cmd_open() {
  local url="http://localhost:$STRZ_PORT"
  if command -v open >/dev/null 2>&1; then open "$url"
  elif command -v xdg-open >/dev/null 2>&1; then xdg-open "$url"
  else info "Abre manualmente: $url"; fi
}

cmd_export() {
  require_java; require_war
  local dir; dir="$(resolve_dir "${1:-}")"
  local format="${2:-mermaid}"
  local ws="$dir/workspace.dsl"
  require_workspace "$ws"
  mkdir -p "$dir/diagrams"
  info "Exportando $ws → $format en $dir/diagrams ..."
  java -jar "$STRZ_WAR" export -w "$ws" -f "$format" -o "$dir/diagrams"
  info "Exportado a $dir/diagrams"
}

cmd_validate() {
  require_java; require_war
  local dir; dir="$(resolve_dir "${1:-}")"
  local ws="$dir/workspace.dsl"
  require_workspace "$ws"
  java -jar "$STRZ_WAR" validate -w "$ws"
}

cmd_inspect() {
  require_java; require_war
  local dir; dir="$(resolve_dir "${1:-}")"
  local ws="$dir/workspace.dsl"
  require_workspace "$ws"
  java -jar "$STRZ_WAR" inspect -w "$ws"
}

usage() {
  cat >&2 <<'EOF'
strz — Structurizr vNext local (sin Docker)

Uso: strz <comando> [args]

  setup                 Clona y compila Structurizr vNext (una sola vez)
  build                 Recompila el .war desde el repo local
  update                git pull + recompilar
  start [dir]           Levanta el visor (dir: docs/architecture o el actual)
  restart [dir]         Reinicia el visor
  stop                  Detiene el visor
  status                Estado del visor
  open                  Abre el visor en el navegador
  export [dir] [fmt]    Exporta vistas (fmt: mermaid|plantuml|c4plantuml|json|...; def. mermaid)
  validate [dir]        Valida el DSL (workspace.dsl)
  inspect [dir]         Inspecciona el modelo (buenas prácticas C4)
  version               Versión de Structurizr
  help                  Esta ayuda

Variables: STRZ_PORT (def. 8080), STRZ_HOME, STRZ_WAR, STRZ_REPO
EOF
}

main() {
  local cmd="${1:-help}"; shift || true
  case "$cmd" in
    setup)    cmd_setup ;;
    build)    cmd_build ;;
    update)   cmd_update ;;
    start)    cmd_start "${1:-}" ;;
    restart)  cmd_restart "${1:-}" ;;
    stop)     cmd_stop ;;
    status)   cmd_status ;;
    open)     cmd_open ;;
    export)   cmd_export "${1:-}" "${2:-}" ;;
    validate) cmd_validate "${1:-}" ;;
    inspect)  cmd_inspect "${1:-}" ;;
    version)  require_war; java -jar "$STRZ_WAR" version ;;
    help|-h|--help) usage ;;
    *) err "Comando desconocido: $cmd"; usage; exit 1 ;;
  esac
}

main "$@"
