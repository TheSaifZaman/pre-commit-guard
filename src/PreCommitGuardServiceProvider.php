<?php

namespace PreCommitGuard;

use Illuminate\Support\ServiceProvider;
use PreCommitGuard\Console\InstallHooksCommand;

class PreCommitGuardServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->mergeConfigFrom(__DIR__.'/../config/pre-commit-guard.php', 'pre-commit-guard');
    }

    public function boot(): void
    {
        $this->publishes([
            __DIR__.'/../stubs/pre-commit.sh' => base_path('vendor/bin/pre-commit-guard'),
            __DIR__.'/../stubs/pint.json'     => base_path('pint.json'),
            __DIR__.'/../stubs/phpstan.neon'  => base_path('phpstan.neon'),
            __DIR__.'/../config/pre-commit-guard.php' => config_path('pre-commit-guard.php'),
        ], 'pre-commit-guard');

        if ($this->app->runningInConsole()) {
            $this->commands([InstallHooksCommand::class]);
        }
    }
}
