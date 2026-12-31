# Static website on Azure Storage with GitHub Actions

**Status:** `AI-generated · To verify`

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

_To fill in after the run._
