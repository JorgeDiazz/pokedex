#!/usr/bin/env bash
# Creates the identity GitHub Actions deploys to Firebase Hosting with (0007).
# No key is stored anywhere: GitHub proves which repository runs a workflow,
# and Google lends a service account to this repository and to no other.
#
# Whoever owns the Google Cloud project and administers the repository runs
# it once, logged in to both:
#
#   gcloud auth login
#   gh auth login
#   tool/setup_deploy_identity.sh
#
# Running it again is safe: every step leaves what already exists as it is.
# It ends by writing the two repository variables the deploy workflows read.
# They are identifiers, not secrets:
#
#   GCP_WORKLOAD_IDENTITY_PROVIDER  where GitHub exchanges its token
#   GCP_SERVICE_ACCOUNT             the account the workflows deploy as

set -euo pipefail
cd "$(dirname "$0")/.."

repository=JorgeDiazz/pokedex
project=$(jq --raw-output .projects.default .firebaserc)
pool=github
provider=pokedex
account=github-deploy
email="$account@$project.iam.gserviceaccount.com"

in_project=(--project "$project")
in_pool=(--project "$project" --location global)
in_provider=("${in_pool[@]}" --workload-identity-pool "$pool")

step() { printf '\n==> %s\n' "$1"; }

# GitHub never gives the number of a repository to another one, while its
# name is free to take after a rename or a deletion. The identity trusts the
# number.
repository_id=$(gh api "repos/$repository" --jq .id)

step '1. APIs'
# IAM and Resource Manager hold the account, the pool and the roles. Security
# Token Service exchanges the token of GitHub, and Service Account Credentials
# lends the account. Enabling an API that is already enabled changes nothing.
gcloud services enable "${in_project[@]}" \
  iam.googleapis.com cloudresourcemanager.googleapis.com \
  sts.googleapis.com iamcredentials.googleapis.com

step '2. Service account that deploys'
gcloud iam service-accounts describe "$email" "${in_project[@]}" \
  >/dev/null 2>&1 ||
  gcloud iam service-accounts create "$account" "${in_project[@]}" \
    --display-name 'GitHub Actions deploys to Firebase Hosting'

step '3. Roles of the service account'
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
#
# Google takes a few seconds to show a new account everywhere. If this step
# cannot find the account that step 2 just created, run the script again.
for role in firebasehosting.admin serviceusage.apiKeysViewer \
  serviceusage.serviceUsageConsumer; do
  gcloud projects add-iam-policy-binding "$project" \
    --member "serviceAccount:$email" --role "roles/$role" \
    --condition None --format none
done

step '4. Workload identity pool'
gcloud iam workload-identity-pools describe "$pool" "${in_pool[@]}" \
  >/dev/null 2>&1 ||
  gcloud iam workload-identity-pools create "$pool" "${in_pool[@]}" \
    --display-name 'GitHub Actions'

step '5. Provider that only admits this repository'
# The condition is what keeps every other repository of GitHub out of the
# pool. An existing provider is updated, so the condition is always this one.
verb=create-oidc
gcloud iam workload-identity-pools providers describe "$provider" \
  "${in_provider[@]}" >/dev/null 2>&1 && verb=update-oidc
gcloud iam workload-identity-pools providers "$verb" "$provider" \
  "${in_provider[@]}" \
  --issuer-uri https://token.actions.githubusercontent.com \
  --attribute-mapping \
  'google.subject=assertion.sub,attribute.repository_id=assertion.repository_id' \
  --attribute-condition "assertion.repository_id == '$repository_id'"

step '6. Permission for this repository to act as the service account'
pool_name=$(gcloud iam workload-identity-pools describe "$pool" \
  "${in_pool[@]}" --format 'value(name)')
gcloud iam service-accounts add-iam-policy-binding "$email" \
  "${in_project[@]}" --role roles/iam.workloadIdentityUser \
  --member "principalSet://iam.googleapis.com/$pool_name/attribute.repository_id/$repository_id" \
  --format none

step '7. Repository variables'
provider_name=$(gcloud iam workload-identity-pools providers describe \
  "$provider" "${in_provider[@]}" --format 'value(name)')
gh variable set GCP_WORKLOAD_IDENTITY_PROVIDER --repo "$repository" \
  --body "$provider_name"
gh variable set GCP_SERVICE_ACCOUNT --repo "$repository" --body "$email"

printf '\nDone. The deploy workflows of %s can publish to %s.\n' \
  "$repository" "$project"
