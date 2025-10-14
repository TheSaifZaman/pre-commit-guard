#!/bin/sh

# Laravel Pre-commit Hook - DEV ONLY
# This script runs before each commit to ensure code quality
# Only runs in development environments

ERROR_LOG="precommit_errors.txt"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Remove previous error log if it exists
[ -f "$ERROR_LOG" ] && rm -f "$ERROR_LOG"

# Check if we're in a development environment
check_environment() {
    if [ "$APP_ENV" = "production" ] || [ "$NODE_ENV" = "production" ]; then
        echo "${YELLOW}⚠️  Production environment detected. Skipping pre-commit hooks.${NC}"
        exit 0
    fi

    if [ "$CI" = "true" ] || [ -n "$GITHUB_ACTIONS" ] || [ -n "$TRAVIS" ] || [ -n "$JENKINS_URL" ] || [ -n "$GITLAB_CI" ]; then
        echo "${YELLOW}⚠️  CI environment detected. Skipping pre-commit hooks.${NC}"
        exit 0
    fi

    if [ ! -f ".env" ] && [ ! -f ".env.local" ]; then
        echo "${YELLOW}⚠️  No .env file found. Assuming production environment. Skipping hooks.${NC}"
        exit 0
    fi

    if [ -f ".env" ]; then
        APP_ENV_FROM_FILE=$(grep "^APP_ENV=" .env | cut -d '=' -f2 | tr -d '"' | tr -d "'")
        if [ "$APP_ENV_FROM_FILE" = "production" ]; then
            echo "${YELLOW}⚠️  APP_ENV=production detected. Skipping pre-commit hooks.${NC}"
            exit 0
        fi
    fi
}

check_environment

echo "${BLUE}🔍 [DEV] Running pre-commit checks...${NC}"

STAGED_FILES=$(git diff --cached --name-only --diff-filter=ACM | grep '\.php$' || true)

if [ -z "$STAGED_FILES" ]; then
    echo "${YELLOW}No PHP files staged for commit.${NC}"
    exit 0
fi

echo "${BLUE}Found staged PHP files:${NC}"
echo "$STAGED_FILES"

if [ ! -f "./vendor/bin/pint" ]; then
    echo "${RED}❌ Laravel Pint not found. Please run: composer require --dev laravel/pint${NC}"
    exit 1
fi

echo "${BLUE}📝 Checking code formatting with Laravel Pint...${NC}"

# Run Laravel Pint test, save output and errors
./vendor/bin/pint --test --dirty > "$ERROR_LOG" 2>&1
PINT_EXIT_CODE=$?

if [ $PINT_EXIT_CODE -ne 0 ]; then
    echo "${YELLOW}⚠️  Code style issues found! Auto-fixing...${NC}"

    # Auto-fix and append output to log
    ./vendor/bin/pint --dirty >> "$ERROR_LOG" 2>&1

    CHANGES_AFTER_FIX=$(git diff --name-only | grep '\.php$' || true)

    if [ -n "$CHANGES_AFTER_FIX" ]; then
        echo "${RED}❌ Code has been formatted but changes are not staged!${NC}"
        echo "${YELLOW}Please review the changes and add them to your commit:${NC}"
        echo "${YELLOW}  git add . && git commit${NC}"
        echo "${RED}See details in $ERROR_LOG${NC}"
        exit 1
    fi

    echo "${GREEN}✅ Code formatting issues fixed automatically!${NC}"
fi

if [ -f "./vendor/bin/phpstan" ]; then
    echo "${BLUE}🔬 Running static analysis with PHPStan/Larastan...${NC}"

    PHPSTAN_CONFIG="phpstan.neon"
    TEMP_CONFIG=false

    if [ -f "./extension.neon" ] && [ ! -f "$PHPSTAN_CONFIG" ]; then
        echo "${BLUE}📋 Creating temporary Larastan configuration...${NC}"
        cat > "$PHPSTAN_CONFIG" << 'EOF'
includes:
    - ./extension.neon

parameters:
    paths:
        - app/
        - config/
        - database/
        - routes/
        - tests/

    level: 5

    ignoreErrors:
        - '#PHPDoc tag @var#'

    excludePaths:
        - ./*/*/FileToBeExcluded.php

    checkMissingIterableValueType: false
EOF
        TEMP_CONFIG=true
    fi

    # Run PHPStan, append all output to log file
    git diff --cached --name-only --diff-filter=ACM | grep -E '\.php$' | xargs -r ./vendor/bin/phpstan analyse --no-progress --error-format=table --memory-limit=2G >> "$ERROR_LOG" 2>&1
    PHPSTAN_EXIT_CODE=$?

    if [ "$TEMP_CONFIG" = true ]; then
        rm -f "$PHPSTAN_CONFIG"
        echo "${BLUE}🧹 Cleaned up temporary configuration${NC}"
    fi

    if [ $PHPSTAN_EXIT_CODE -ne 0 ]; then
        echo "${RED}❌ Static analysis failed! Please fix the issues above.${NC}"
        echo "${YELLOW}💡 Tips:${NC}"
        echo "${YELLOW}   - Fix type hints and docblocks${NC}"
        echo "${YELLOW}   - Handle nullable values properly${NC}"
        echo "${YELLOW}   - Use proper return types${NC}"
        echo "${YELLOW}   - Run: composer run analyse${NC}"
        echo "${RED}See details in $ERROR_LOG${NC}"
        exit 1
    fi

    echo "${GREEN}✅ Static analysis passed!${NC}"
else
    echo "${YELLOW}⚠️  PHPStan not found. Install with: composer require --dev phpstan/phpstan nunomaduro/larastan${NC}"
fi

echo "${GREEN}🎉 All pre-commit checks passed! Proceeding with commit...${NC}"
exit 0
