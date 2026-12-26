<?php
declare(strict_types=1);

/**
 * Sends every form of ray()->image().
 *
 * Usage: php tests/send_images.php [url-or-path ...]
 */
require_once('./vendor/autoload.php');


// 1x1 PNG
$pixel = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFBQIAX8jx0gAAAABJRU5ErkJggg==';

$images = array_slice($argv, 1) ?: [
    'https://picsum.photos/200/300',
    'data:image/png;base64,' . $pixel,
    $pixel,
];

foreach ($images as $image) {
    ray()->image($image);
}
