<?php

namespace PreCommitGuard;

final class Scripts
{
    public static function postInstall(): void
    {
        $installPath = __DIR__ . '/../../bin/install-hooks';
        if (!file_exists($installPath)) {
            error_log('Pre-commit guard: Install hook script not found at ' . $installPath);
            return;
        }

        try {
            $command = 'php ' . escapeshellarg($installPath);
            $output = [];
            $returnVar = 0;
            
            exec($command, $output, $returnVar);
            
            if ($returnVar !== 0) {
                error_log('Pre-commit guard: Failed to install hooks. Output: ' . implode("\n", $output));
            }
        } catch (\Throwable $e) {
            error_log('Pre-commit guard: ' . $e->getMessage());
        }
    }
}
