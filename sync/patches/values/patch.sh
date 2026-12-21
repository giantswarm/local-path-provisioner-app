#!/usr/bin/env bash

set -o errexit
set -o nounset
set -o pipefail

SCRIPT_DIR=$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd ) ; readonly SCRIPT_DIR
source "${SCRIPT_DIR}"/../../_helpers.sh

echo "Patching values"

# replace tag values with a placeholder so that the patch will apply
sed -i -E "s/^(  tag:).*/\1 UPSTREAM_SYNC_PLACEHOLDER/g" "${VALUES_YAML}"

set -x
git apply "${SCRIPT_DIR}/_values.yaml.patch"
{ set +x; } 2>/dev/null

# get the upstream sync version from vendir.yml
UPSTREAM_SYNC_VERSION=$(yq -r .directories[0].contents[0].git.ref "${REPO_DIR}"/vendir.yml)

# set the correct tag version in values.yaml
sed -i -E "s/UPSTREAM_SYNC_PLACEHOLDER/${UPSTREAM_SYNC_VERSION}/g" "${VALUES_YAML}"

# Generate schema.
echo "Generating values schema..."
if ! helm plugin list | grep -q values-schema-json; then
  helm plugin install https://github.com/losisin/helm-values-schema-json.git --verify=false || true
fi
helm schema -f "${VALUES_YAML}" -o "${CHART_DIR}"/values.schema.json
