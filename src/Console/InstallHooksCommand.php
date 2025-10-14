<?php

namespace PreCommitGuard\Console;

use Illuminate\Console\Command;
use Symfony\Component\Process\Exception\ProcessFailedException;
use Symfony\Component\Process\Process;

class InstallHooksCommand extends Command
{
    protected $signature = 'precommit:install 
        {--force : Overwrite existing hook if it exists}
        {--hook=pre-commit : The git hook to install (default: pre-commit)}';

    protected $description = 'Install git hooks for pre-commit checking';

    public function handle(): int
    {
        $this->ensureGitRepositoryExists();

        $hookPath = $this->getHookPath();
        $stubPath = $this->getStubPath();

        if (!file_exists($stubPath)) {
            $this->publishStubs();

            if (!file_exists($stubPath)) {
                $this->error("Failed to find hook stub at: {$stubPath}");
                return self::FAILURE;
            }
        }

        if ($this->shouldSkipInstallation($hookPath)) {
            return self::SUCCESS;
        }

        return $this->installHook($stubPath, $hookPath);
    }

    protected function ensureGitRepositoryExists(): void
    {
        $gitDir = base_path('.git');
        if (!is_dir($gitDir)) {
            throw new \RuntimeException('Not a git repository. Run `git init` first.');
        }
    }

    protected function getHookPath(): string
    {
        $hookName = $this->option('hook');
        return base_path(".git/hooks/{$hookName}");
    }

    protected function getStubPath(): string
    {
        return base_path('vendor/bin/pre-commit-guard');
    }

    protected function publishStubs(): void
    {
        $this->info('Publishing pre-commit hook stubs...');

        $result = $this->call('vendor:publish', [
            '--tag' => 'pre-commit-guard',
            '--force' => true
        ]);

        if ($result !== self::SUCCESS) {
            throw new \RuntimeException('Failed to publish hook stubs');
        }
    }

    protected function shouldSkipInstallation(string $hookPath): bool
    {
        if (!file_exists($hookPath)) {
            return false;
        }

        if ($this->option('force')) {
            $this->warn("Overwriting existing hook at: {$hookPath}");
            return false;
        }

        $this->warn("Hook already exists at: {$hookPath}");
        $this->line('Use --force to overwrite');

        return true;
    }

    protected function installHook(string $source, string $destination): int
    {
        try {
            if (!@copy($source, $destination)) {
                throw new \RuntimeException("Failed to copy hook to {$destination}");
            }

            if (!@chmod($destination, 0755)) {
                throw new \RuntimeException("Failed to make hook executable: {$destination}");
            }

            $this->info("✓ Successfully installed pre-commit hook to: {$destination}");

            return self::SUCCESS;

        } catch (\Exception $e) {
            $this->error("Failed to install hook: " . $e->getMessage());
            $this->line("Try running with sudo or check directory permissions.");

            return self::FAILURE;
        }
    }
}
