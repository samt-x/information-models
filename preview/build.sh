#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

production_url=https://samt-x.github.io/information-models
site_url=${1:-$production_url}
app_path=$(node -p 'new URL("ontology-playground/app/", process.argv[1] + "/").pathname' "${1:-http://localhost}")
explorer_image=ghcr.io/matdata-eu/ontology-explorer@sha256:658388bc15286e18b97106c1cf5df5d6fa009784a272a34bf758650a38bf55a9
playground_rev=7bf7acb427424ce68f917fa26f484fb06ca42051
playground=preview/ontology-playground

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export LINKML_DOCS_DIR="$work/docs"
site="$work/public"
app="$work/playground"
mkdir -p "$LINKML_DOCS_DIR" "$app" "$site/ontology-playground"

add_playground_model() {
  local graph=$1 slug=$2 title=$3 url=$4
  local entry="$app/catalogue/external/samt-bu/$slug"
  mkdir -p "$entry"
  jq -n --arg title "$title" \
    '{"@id": "urn:samt-bu:playground:model", "http://www.w3.org/2000/01/rdf-schema#label": $title}' > "$work/title.jsonld"
  sparqlquery "$graph" "$work/title.jsonld" -qf "$playground/visning.rq" -f xml > "$entry/visning.rdf"

  sparqlquery "$graph" -q 'SELECT DISTINCT ?license WHERE { [] <http://purl.org/dc/terms/license> ?license }' |
    jq --arg name "$title" --arg url "$site_url/$url" '{
      name: $name, description: "Visningsmodell generert fra SAMT-BUs OWL-eksport.",
      author: "SAMT-BU", category: "general", sourceUrl: $url,
      license: ([.results.bindings[].license.value] | sort | if length > 0 then join(", ") else "NOASSERTION" end)
    }' > "$entry/metadata.json"
}

build_explorer() (
  docker run --rm --user "$(id -u):$(id -g)" -v "$site:/site" -w /site/linkml "$explorer_image" \
    build --title 'Informasjonsmodeller' -o /site/model.json -- "${models[@]}"
  viewer="$site/ontology-explorer"
  mkdir -p "$viewer/assets"
  cp preview/ontology-explorer/index.html "$viewer/"
  shared_module="$production_url/ontology-explorer/assets/ontology-explorer.js"
  if [[ ${GITHUB_EVENT_NAME:-} == pull_request ]] && curl -fsI "$shared_module" > /dev/null; then
    printf 'import "%s";\n' "$shared_module" > "$viewer/assets/ontology-explorer.js"
    return
  fi
  container=$(docker run --rm -d --read-only -p 127.0.0.1::8080 "$explorer_image")
  trap 'docker stop "$container" > /dev/null' EXIT
  server="http://$(docker port "$container" 8080/tcp)"
  while IFS= read -r asset; do
    curl -fsS --retry 5 --retry-all-errors "$server/assets/$asset" -o "$viewer/assets/$asset"
  done < preview/ontology-explorer/assets.txt
  mv "$viewer"/assets/index-*.js "$viewer/assets/ontology-explorer.js"
  docker cp "$container:/usr/share/doc/ontology-explorer/." "$viewer/"
)

shopt -s globstar nullglob
schemas=(linkml/**/*.{yaml,yml})
if (( ${#schemas[@]} == 0 )); then
  echo 'Fant ingen LinkML-skjemaer under linkml/.' >&2
  exit 1
fi

python3 -m venv "$work/venv"
export PATH="$work/venv/bin:$PATH"
python -m pip install linkml==1.12.1 linkml-runtime==1.12.1 rdflib==7.6.0 mkdocs==1.6.1 mkdocs-material==9.6.22

# Midlertidig rettelse for alt_descriptions i dokumentasjonsmalen i LinkML 1.12.1.
python - <<'PY'
from importlib.util import find_spec
from pathlib import Path

template = Path(find_spec("linkml.generators.docgen").origin).with_suffix("") / "common_metadata.md.jinja2"
source = template.read_text(encoding="utf-8")
old = "element.alt_descriptions.items()"
assert source.count(old) == 1, "Uventet LinkML-mal: sjekk om rettelsen fortsatt trengs."
value = "element.alt_descriptions"
template.write_text(source.replace(old, f"({value}._as_dict if {value}._as_dict is defined else {value}).items()"), encoding="utf-8")
PY

curl -fsSL --retry 3 "https://codeload.github.com/microsoft/Ontology-Playground/tar.gz/$playground_rev" |
  tar -xz --strip-components=1 -C "$app"

sparqlquery "$playground/test/gjelder.ttl" -qf "$playground/visning.rq" -f turtle |
  sparqlquery - -qf "$playground/test/gjelder.rq" -f json | jq -e '.boolean' > /dev/null

cp preview/.nojekyll preview/index.html "$site/"
cp "$playground/index.html" "$site/ontology-playground/"
cp preview/linkml-docs/index.md "$LINKML_DOCS_DIR/index.md"
models=()
for schema in "${schemas[@]}"; do
  module=${schema#linkml/}
  module=${module%.*}
  output="$LINKML_DOCS_DIR/$module"
  model="$module.owl.ttl"
  turtle="$LINKML_DOCS_DIR/$model"
  if [[ -e "$turtle" ]]; then
    echo "Flere skjemaer har samme publiseringssti: $module" >&2
    exit 1
  fi
  linkml generate doc --render-imports --subfolder-type-separation -d "$output" "$schema"
  linkml generate owl "$schema" | rdfpipe -i turtle -o turtle - > "$turtle"
  rdfpipe -i turtle -o xml "$turtle" > "$output.rdf"
  models+=("$model")

  slug=$module
  if [[ ! $slug =~ ^[a-z0-9]+([-_][a-z0-9]+)*$ ]]; then
    slug="x--$(printf %s "$module" | od -An -v -tx1 | tr -d ' \n')"
  fi
  path=$(jq -nr --arg name "$module" '$name | split("/") | map(@uri) | join("/")')
  model_path="$path.owl.ttl"
  add_playground_model "$turtle" "model-$slug" "$module" "linkml/$path.rdf"
  printf '| %s | %s | %s | %s | %s | %s |\n' \
    "[$module](<$path/index.md>)" "[$model](<$model_path>)" "[$module.rdf](<$path.rdf>)" \
    "[Ontology Explorer](../ontology-explorer/?src=../linkml/${model_path//%/%25})" \
    "[Reactodia](../reactodia/?model=$model_path)" \
    "[Playground](../ontology-playground/app/#/catalogue/external/samt-bu/model-$slug)" >> "$LINKML_DOCS_DIR/index.md"
done

printf '%s\n' "${models[@]}" > "$LINKML_DOCS_DIR/models.txt"
(cd "$LINKML_DOCS_DIR" && rdfpipe -i turtle -o xml "${models[@]}") > "$site/ontology-playground/all.rdf"
add_playground_model "$site/ontology-playground/all.rdf" all "Alle modeller" ontology-playground/all.rdf
mkdocs build --strict -f preview/linkml-docs/mkdocs-config.yaml -d "$site/linkml"

build_explorer
bash preview/linkml-modeler/build.sh "$site"
(cd preview/reactodia && npm ci && npm test && npm run build -- --outDir "$site/reactodia")
(cd "$app" && npm ci --ignore-scripts --no-audit --no-fund && VITE_BASE_PATH="$app_path" npm run build)
cp -R "$app/build" "$site/ontology-playground/app"
cp "$app/LICENSE" "$site/ontology-playground/app/"

rsync -a --delete "$site/" public/
