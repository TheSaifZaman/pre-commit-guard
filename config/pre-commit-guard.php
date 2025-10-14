<?php

return [
    // Commands run on staged changes. Non-zero exit blocks commit.
    // Keep in sync with your app "format" / "analyse" composer scripts.

    'checks' => [
        'pint_dirty'   => 'vendor/bin/pint --dirty',
        'phpstan'      => 'vendor/bin/phpstan analyse',
    ],
];
