<?php
/**
 * Shows two entries in RayDesk: "Called 2 times." and "Called 8 times.".
 *
 * Usage: php tests/send_count.php
 */
require './vendor/autoload.php';

$c1 = 0; 
$c2 = 0; 

foreach (range(1, 2) as $i) {
    ray()->count();
    foreach (range(1, 4) as $j) {
        ray()->count();
        $c2++;
    }
    $c1++;
}

echo "C1: $c1\n";
echo "C2: $c2\n";