# Pre-Commit Guard

A Laravel package that helps enforce code quality checks before commits using Git hooks.

## Installation

### 1. Require the Package

```bash
# For development (using path/VCS)
composer config repositories.pre-commit-guard '{"type":"path","url":"../pre-commit-guard","options":{"symlink": true}}'
composer require --dev nocturnal/pre-commit-guard nunomaduro/larastan
```

### 2. Remove Ad-Hoc Hook Installer (if any)

If you currently use custom hook installation scripts like:

- `post-install-cmd: ["@setup-dev-hooks"]`
- `"setup-dev-hooks": ["@php install-dev-hooks.php"]`

You can remove them as this package provides a more robust solution.

### 3. Publish and Install Hooks

```bash
php artisan vendor:publish --tag=pre-commit-guard --force
php artisan precommit:install --force
```

## Usage

After installation, the Git pre-commit hook will automatically run Pint and PHPStan checks when you make a commit. The commit will be blocked if any of these checks fail.

## Configuration

### Presets

- Pint configuration and rules are included in the stubs and will be inherited by consuming projects.
- PHPStan configuration is also included in the stubs for consistent code quality checks.

Your existing Pint preset and rules will be preserved when installing this package.
