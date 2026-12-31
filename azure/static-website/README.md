# Static website on Azure Storage with GitHub Actions

**Status:** `AI-generated · Verified`

## Goal

Publish a static site with a custom 404 page from a storage account, deployed by GitHub Actions using OIDC (no stored secrets).

## Steps

1. `az login`, then `.\setup.ps1 -StorageAccount <name>`.
2. Create the GitHub environment `production` (branch `main` only) and add the printed variables.
3. Merge to `main`. The workflow `deploy-static-site.yml` uploads `site/` to `$web` and runs a smoke test.
4. To update the site, change `site/` through a pull request.

## Cleanup

```powershell
az storage blob service-properties update --account-name <name> --static-website false --auth-mode key
az identity delete -g <resource-group> -n id-github-static-site
```

Then delete the role assignment on the storage account and the `production` environment in GitHub.

## What I learned

## What I learned

- A storage account serves a static site from the `$web` container, with a custom 404 page.
- GitHub Actions signs in to Azure with OIDC, so no secrets are stored.
- New repositories use immutable OIDC subjects with numeric owner and repository IDs.
- The deploy identity has a data role on one storage account only.
- A smoke test after the upload checks the home page and the 404 response.
