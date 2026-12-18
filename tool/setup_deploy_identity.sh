#!/usr/bin/env bash
# Creates the identity GitHub Actions deploys to Firebase Hosting with (0007).
# No key is stored anywhere: GitHub proves which repository and which branch
# run a workflow, and Google lends a service account to the default branch of
# this repository and to nothing else. A pull request does not get in, not
# even one that rewrites the workflows.
#
# Whoever owns the Google Cloud project and administers the repository runs
# it once, logged in to both:
#
#   gcloud auth login you@example.com
#   gh auth login
#   tool/setup_deploy_identity.sh you@example.com pokedex-87220
#
# The Google account and the project are always given: the script never uses
# the ones that happen to be active in gcloud. It lists what it is about to
# create and waits for a "y" before the first change; a third argument,
# --yes, skips the question.
#
# Running it again is safe: every step leaves what already exists as it is,
# except the provider, whose condition is always set again. It ends by
# writing the two repository variables the deploy workflows read. They are
# identifiers, not secrets:
#
#   GCP_WORKLOAD_IDENTITY_PROVIDER  where GitHub exchanges its token
#   GCP_SERVICE_ACCOUNT             the account the workflows deploy as

set -euo pipefail
cd "$(dirname "$0")/.."

usage='usage: tool/setup_deploy_identity.sh <google account> <project> [--yes]'
google_account=${1:?$usage}
project=${2:?$usage}
confirmed=${3:-}
if [[ -n "$confirmed" && "$confirmed" != --yes ]]; then
  printf '%s\n' "$usage" >&2
  exit 2
fi

hosted=$(jq --raw-output .projects.default .firebaserc)
if [[ "$project" != "$hosted" ]]; then
  printf 'The workflows deploy to %s (.firebaserc), not to %s.\n' \
    "$hosted" "$project" >&2
  exit 2
fi

repository=JorgeDiazz/pokedex
branch=main
pool=github
provider=pokedex
account=github-deploy
email="$account@$project.iam.gserviceaccount.com"

# IAM and Resource Manager hold the account, the pool and the roles. Security
# Token Service exchanges the token of GitHub, and Service Account Credentials
# lends the account.
apis=(
  iam.googleapis.com cloudresourcemanager.googleapis.com
  sts.googleapis.com iamcredentials.googleapis.com
)

# The least that deploys to Hosting with the Firebase CLI:
#
#   firebasehosting.admin              publishes the live site and the
#                                      preview channels
#   serviceusage.apiKeysViewer         Firebase asks it of whoever deploys
#                                      with the CLI
#   serviceusage.serviceUsageConsumer  the CLI checks that the Hosting API is
#                                      enabled before each deploy
#
# The deploy action lists three more, which this project does not need:
# firebaseauth.admin adds the preview URLs to Firebase Authentication, which
# the app does not use; run.viewer is for rewrites to Cloud Run, and
# cloudfunctions.developer for deploys that include functions.
roles=(
  roles/firebasehosting.admin roles/serviceusage.apiKeysViewer
  roles/serviceusage.serviceUsageConsumer
)

# Every gcloud command names the account and the project it acts on.
as_owner=(--account "$google_account" --project "$project")
in_pool=("${as_owner[@]}" --location global)
in_provider=("${in_pool[@]}" --workload-identity-pool "$pool")

step() { printf '\n==> %s\n' "$1"; }

# Both lines only read. GitHub never gives the number of a repository to
# another one, while its name is free to take after a rename or a deletion:
# the identity trusts the number.
github_account=$(gh api user --jq .login)
repository_id=$(gh api "repos/$repository" --jq .id)

# What keeps everybody else out of the pool: only a workflow that runs on the
# default branch of this repository gets in. A pull request runs on its own
# ref with its own copy of the workflows, so Google turns it away.
condition="assertion.repository_id == '$repository_id'"
condition+=" && assertion.ref == 'refs/heads/$branch'"

cat <<EOF

Google account     $google_account
Google project     $project
GitHub account     $github_account
GitHub repository  $repository, number $repository_id

This creates what is missing of:

  APIs             ${apis[*]}
  Service account  $email
  Its roles        ${roles[*]}
  Identity pool    $pool
  Provider         $provider, which admits only
                   $condition
  Permission       for what the provider admits to act as the service account
  Variables        GCP_WORKLOAD_IDENTITY_PROVIDER and GCP_SERVICE_ACCOUNT,
                   in $repository

EOF
if [[ "$confirmed" != --yes ]]; then
  read -r -p 'Continue? [y/N] ' answer || answer=''
  if [[ "$answer" != [yY] ]]; then
    printf 'Nothing was changed.\n'
    exit 1
  fi
fi

step '1. APIs'
# Enabling an API that is already enabled changes nothing.
gcloud services enable "${as_owner[@]}" "${apis[@]}"

step '2. Service account that deploys'
gcloud iam service-accounts describe "$email" "${as_owner[@]}" \
  >/dev/null 2>&1 ||
  gcloud iam service-accounts create "$account" "${as_owner[@]}" \
    --display-name 'GitHub Actions deploys to Firebase Hosting'

step '3. Roles of the service account'
# Google takes a few seconds to show a new account everywhere. If this step
# cannot find the account that step 2 just created, run the script again.
for role in "${roles[@]}"; do
  gcloud projects add-iam-policy-binding "$project" \
    --account "$google_account" \
    --member "serviceAccount:$email" --role "$role" \
    --condition None --format none
done

step '4. Workload identity pool'
gcloud iam workload-identity-pools describe "$pool" "${in_pool[@]}" \
  >/dev/null 2>&1 ||
  gcloud iam workload-identity-pools create "$pool" "${in_pool[@]}" \
    --display-name 'GitHub Actions'

step '5. Provider that only admits the default branch of this repository'
# An existing provider is updated, so its condition is always the one above.
verb=create-oidc
gcloud iam workload-identity-pools providers describe "$provider" \
  "${in_provider[@]}" >/dev/null 2>&1 && verb=update-oidc
gcloud iam workload-identity-pools providers "$verb" "$provider" \
  "${in_provider[@]}" \
  --issuer-uri https://token.actions.githubusercontent.com \
  --attribute-mapping \
  'google.subject=assertion.sub,attribute.repository_id=assertion.repository_id' \
  --attribute-condition "$condition"

step '6. Permission to act as the service account'
pool_name=$(gcloud iam workload-identity-pools describe "$pool" \
  "${in_pool[@]}" --format 'value(name)')
gcloud iam service-accounts add-iam-policy-binding "$email" \
  "${as_owner[@]}" --role roles/iam.workloadIdentityUser \
  --member "principalSet://iam.googleapis.com/$pool_name/attribute.repository_id/$repository_id" \
  --format none

step '7. Repository variables'
provider_name=$(gcloud iam workload-identity-pools providers describe \
  "$provider" "${in_provider[@]}" --format 'value(name)')
gh variable set GCP_WORKLOAD_IDENTITY_PROVIDER --repo "$repository" \
  --body "$provider_name"
gh variable set GCP_SERVICE_ACCOUNT --repo "$repository" --body "$email"

printf '\nDone. The default branch of %s can publish to %s.\n' \
  "$repository" "$project"
