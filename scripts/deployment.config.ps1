# =============================================================================
# Club Management System - deployment settings
# -----------------------------------------------------------------------------
# This is the ONLY file you normally need to edit to change how deployment
# works. Every deployment script (deploy-xampp, publish-github, deploy-all)
# reads these values, so paths and commands live in one place.
#
# The defaults below match this project and a standard XAMPP installation.
# Keep the file free of secrets: no passwords, tokens or keys belong here.
# =============================================================================

$DeploymentConfig = @{
    # Folder that contains backend\, frontend\, scripts\ and this repository.
    # Empty ('') means "the folder above scripts\", which is correct when you
    # run the scripts from inside the project.
    ProjectRoot        = ''

    # XAMPP document root and the folder the application is published into.
    # The site is then reachable at http://localhost/<AppFolderName>/
    XamppHtdocsPath    = 'C:\xampp\htdocs'
    AppFolderName      = 'club-management'

    # Where the local FastAPI backend listens. Apache proxies /api here.
    BackendHost        = '127.0.0.1'
    BackendPort        = 8000

    # GitHub remote and branch that publish-github.ps1 pushes to.
    GitHubRemote       = 'origin'
    GitHubBranch       = 'main'

    # Frontend commands (run inside frontend\). Change only if package.json
    # scripts change.
    InstallCommand     = 'npm ci --no-audit --no-fund'
    TypecheckCommand   = 'npm run typecheck'
    TestCommand        = 'npm run test'
    BuildCommand       = 'npm run build'

    # Arguments passed to the project's backend interpreter, e.g.
    #   <backend\.venv\Scripts\python.exe> -m pytest -q
    BackendTestCommand = '-m pytest -q'
    SkipBackendTests   = $false

    # Backups of the previously deployed build. MUST stay outside the deployed
    # application folder so a failed deployment can always be undone.
    BackupRoot         = 'C:\xampp\backups\club-management'

    # How many historical backups to keep. Old ones are pruned only after a
    # successful deployment.
    KeepBackups        = 5
}

# Default project root: the folder that contains scripts\.
if ([string]::IsNullOrWhiteSpace($DeploymentConfig.ProjectRoot)) {
    $DeploymentConfig.ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
}

# The caller receives this hashtable.
$DeploymentConfig
