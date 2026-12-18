#!/usr/bin/env bash
# Creates the identity GitHub Actions deploys to Firebase Hosting with (0007).
# No key is stored anywhere: GitHub proves which repository, which branch and
# which workflow run, and Google lends a service account to the two deploy
# workflows of the default branch of this repository and to nothing else. A
# pull request does not get in, not even one that rewrites the workflows.
#
# Whoever owns the Google Cloud project and administers the repository runs
# it once, logged in to both:
#
#   gcloud auth login you@example.com
#   gh auth login
#   tool/setup_deploy_identity.sh you@example.com pokedex-87220
#
# The Google account and the project are always given: the script never uses
# the ones that happen to be active in gcloud.
#
# Before it changes anything it reads GitHub and Google, and refuses to go on
# when the account of gh does not administer the repository, or when more
# than one account can write to the default branch and nothing protects it:
# whoever writes there decides what the deploy workflows do. Then it lists
# what it is about to create and waits for a "y". A third argument, --yes,
# skips that question, but never the one it asks when the pool or the
# provider already exist and are not what it would create.
#
# Running it again is safe: every step leaves what already exists as it is.
# It ends by writing the two repository variables the deploy workflows read.
# They are identifiers, not secrets:
#
#   GCP_WORKLOAD_IDENTITY_PROVIDER  where GitHub exchanges its token
#   GCP_SERVICE_ACCOUNT             the account the workflows deploy as

set -euo pipefail

repository=JorgeDiazz/pokedex
branch=main
# The only workflows that get the identity.
deploy_workflows=(deploy-live.yml deploy-preview.yml)
# A pool for the deploys of this repository and for nothing else: the
# permission of step 6 trusts whatever provider the pool holds.
pool=pokedex-deploy
provider=github-actions
account=github-deploy
issuer=https://token.actions.githubusercontent.com
mapping='attribute.repository_id=assertion.repository_id'
mapping+=',google.subject=assertion.sub'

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

# provider_condition <number of the repository>: what a token of GitHub has
# to say to get into the pool. GitHub never gives the number of a repository
# to another one, while its name is free to take after a rename or a
# deletion. The branch and the workflow keep out every other run of this
# repository: a pull request runs on its own ref, and a workflow that is not
# one of the two that deploy has no business with the identity.
provider_condition() {
  local workflow any='' from="$repository/.github/workflows"
  for workflow in "${deploy_workflows[@]}"; do
    any+="${any:+ || }assertion.workflow_ref == "
    any+="'$from/$workflow@refs/heads/$branch'"
  done
  printf "assertion.repository_id == '%s' && " "$1"
  printf "assertion.ref == 'refs/heads/%s' && (%s)\n" "$branch" "$any"
}

# branch_problem <accounts that can write> <true when a protection rule
# guards the branch> <rules of rulesets on the branch>: why the default
# branch cannot be trusted with the identity, or nothing when it can.
#
# The identity admits the workflows of the default branch, so whoever can
# write there can change what they deploy. With one account that is the
# owner, and the server has nobody to protect the branch from.
branch_problem() {
  local writers=$1 protected=$2 rules=$3
  if ((writers < 1)); then
    printf 'It is not known who can write to %s.\n' "$branch"
  elif ((writers > 1)) && [[ "$protected" != true ]] && ((rules == 0)); then
    printf '%d accounts can write to %s and nothing protects it: ' \
      "$writers" "$branch"
    printf 'any of them could deploy by changing a workflow there. '
    printf 'Protect %s with a ruleset first.\n' "$branch"
  fi
}

# provider_differences <a provider as gcloud describes it, in JSON>
# <condition>: what the provider has that is not what this script sets, or
# nothing when it is the same.
provider_differences() {
  jq --raw-output --arg condition "$2" --arg mapping "$mapping" \
    --arg issuer "$issuer" '
    [
      ["condition", .attributeCondition // "", $condition],
      ["mapping",
        (.attributeMapping // {} | to_entries | sort_by(.key)
          | map("\(.key)=\(.value)") | join(",")),
        $mapping],
      ["issuer", .oidc.issuerUri // "", $issuer]
    ][]
    | select(.[1] != .[2])
    | "  \(.[0]) now:    \(.[1])\n  \(.[0]) wanted: \(.[2])"' <<<"$1"
}

step() { printf '\n==> %s\n' "$1"; }

refuse() {
  printf '\nREFUSED: %s\nNothing was changed.\n' "$1" >&2
  exit 1
}

# ask <question>: succeeds only on a "y".
ask() {
  local answer
  read -r -p "$1 [y/N] " answer || answer=''
  [[ "$answer" == [yY] ]]
}

main() {
  cd "$(dirname "${BASH_SOURCE[0]}")/.."

  local usage
  usage='usage: tool/setup_deploy_identity.sh <google account> <project>'
  usage+=' [--yes]'
  local google_account=${1:?$usage} project=${2:?$usage} confirmed=${3:-}
  if [[ -n "$confirmed" && "$confirmed" != --yes ]]; then
    printf '%s\n' "$usage" >&2
    exit 2
  fi

  local hosted
  hosted=$(jq --raw-output .projects.default .firebaserc)
  if [[ "$project" != "$hosted" ]]; then
    printf 'The workflows deploy to %s (.firebaserc), not to %s.\n' \
      "$hosted" "$project" >&2
    exit 2
  fi

  local email="$account@$project.iam.gserviceaccount.com"
  # Every gcloud command names the account and the project it acts on.
  local as_owner=(--account "$google_account" --project "$project")
  local in_pool=("${as_owner[@]}" --location global)
  local in_provider=("${in_pool[@]}" --workload-identity-pool "$pool")

  # --- Before anything changes: GitHub. Every line only reads. ---

  local github_account about_repository repository_id
  github_account=$(gh api user --jq .login)
  about_repository=$(gh api "repos/$repository")
  repository_id=$(jq .id <<<"$about_repository")
  if [[ "$(jq .permissions.admin <<<"$about_repository")" != true ]]; then
    refuse "$github_account does not administer $repository, and only an \
administrator can set its variables."
  fi

  local writers protected rules problem
  writers=$(gh api --paginate "repos/$repository/collaborators" \
    --jq '.[] | select(.permissions.push) | .login')
  protected=$(gh api "repos/$repository/branches/$branch" --jq .protected)
  rules=$(gh api "repos/$repository/rules/branches/$branch" --jq length)
  problem=$(branch_problem "$(grep --count . <<<"$writers" || true)" \
    "$protected" "$rules")
  [[ -z "$problem" ]] || refuse "$problem"

  # --- Before anything changes: Google. Every line only reads. ---

  local condition existing surprises='' others
  condition=$(provider_condition "$repository_id")
  existing=$(gcloud iam workload-identity-pools providers describe \
    "$provider" "${in_provider[@]}" --format json 2>/dev/null) || existing=''
  if [[ -n "$existing" ]]; then
    surprises=$(provider_differences "$existing" "$condition")
  fi
  others=$(gcloud iam workload-identity-pools providers list \
    "${in_provider[@]}" --format 'value(name)' 2>/dev/null |
    grep --invert-match "/providers/$provider\$" || true)

  local can_write=${writers//$'\n'/, }
  cat <<EOF

Google account     $google_account
Google project     $project
GitHub account     $github_account, administrator of the repository
GitHub repository  $repository, number $repository_id
Can write to it    $can_write

This creates what is missing of:

  APIs             ${apis[*]}
  Service account  $email
  Its roles        ${roles[*]}
  Identity pool    $pool
  Provider         $provider, which admits only a token that says
                   $condition
  Permission       for what the pool admits to act as the service account
  Variables        GCP_WORKLOAD_IDENTITY_PROVIDER and GCP_SERVICE_ACCOUNT,
                   in $repository

EOF
  if [[ -n "$surprises" ]]; then
    printf 'The provider %s exists and is not what this script sets:\n%s\n\n' \
      "$provider" "$surprises"
  fi
  if [[ -n "$others" ]]; then
    printf 'The pool %s holds other providers, and the permission would ' \
      "$pool"
    printf 'trust what they admit too:\n%s\n\n' "$others"
  fi
  if [[ -n "$surprises$others" ]]; then
    # --yes never answers this one.
    ask 'Something is already there. Go on and set the above?' ||
      refuse 'the pool or the provider are not the ones this script creates.'
  elif [[ "$confirmed" != --yes ]]; then
    ask 'Continue?' || refuse 'it was not confirmed.'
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
  local role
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
      --display-name 'Deploys of pokedex'

  step '5. Provider that only admits the two deploy workflows'
  local settings=(
    --issuer-uri "$issuer" --attribute-mapping "$mapping"
    --attribute-condition "$condition"
  )
  if [[ -z "$existing" ]]; then
    gcloud iam workload-identity-pools providers create-oidc "$provider" \
      "${in_provider[@]}" "${settings[@]}"
  elif [[ -n "$surprises" ]]; then
    gcloud iam workload-identity-pools providers update-oidc "$provider" \
      "${in_provider[@]}" "${settings[@]}"
  else
    printf 'It is already what this script sets.\n'
  fi

  step '6. Permission to act as the service account'
  local pool_name
  pool_name=$(gcloud iam workload-identity-pools describe "$pool" \
    "${in_pool[@]}" --format 'value(name)')
  gcloud iam service-accounts add-iam-policy-binding "$email" \
    "${as_owner[@]}" --role roles/iam.workloadIdentityUser \
    --member "principalSet://iam.googleapis.com/$pool_name/attribute.repository_id/$repository_id" \
    --format none

  step '7. Repository variables'
  local provider_name
  provider_name=$(gcloud iam workload-identity-pools providers describe \
    "$provider" "${in_provider[@]}" --format 'value(name)')
  gh variable set GCP_WORKLOAD_IDENTITY_PROVIDER --repo "$repository" \
    --body "$provider_name"
  gh variable set GCP_SERVICE_ACCOUNT --repo "$repository" --body "$email"

  printf '\nDone. The deploy workflows of %s can publish to %s.\n' \
    "$repository" "$project"
}

# Sourcing the file only defines the functions above: that is how the tests
# reach the ones that decide, without running anything.
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
