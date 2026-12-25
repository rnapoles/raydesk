<?php
/**
 * End-to-end demo using the Ray PHP library.
 *
 * Usage: RAY_AUTOLOAD=/path/to/project/vendor/autoload.php php tests/send_demo.php [--pause]
 */
require getenv('RAY_AUTOLOAD') ?: __DIR__ . '/../vendor/autoload.php';

use Spatie\Ray\Payloads\Payload;

ray('Hello from PHP — ação, ñ, 日本')->color('green')->label('greeting');
ray(['id' => 7, 'name' => 'Ada', 'tags' => ['a', 'b'], 'active' => true])->label('array');
ray((object) ['total' => 19.9, 'note' => null])->color('purple');
ray()->table(['PHP' => PHP_VERSION, 'OS' => PHP_OS], 'Environment');
ray()->json('{"status":"ok","items":[1,2,3]}');
ray()->text("plain <text>\nsecond line")->color('orange');
ray()->html('<h3>Rich <font color="#4f46e5">HTML</font></h3><ul><li>one</li></ul>');
function inspectStack(): void
{
    ray()->trace();
    ray()->caller();
}
inspectStack();
ray()->exception(new RuntimeException('Something went wrong'))->color('red');
ray()->measure('work');
usleep(2000);
ray()->measure('work');

function laravelStyle(string $type, array $content): Payload
{
    return new class($type, $content) extends Payload {
        public function __construct(private string $type, private array $content) {}
        public function getType(): string { return $this->type; }
        public function getContent(): array { return $this->content; }
    };
}

ray()->sendRequest(laravelStyle('executed_query', [
    'sql' => 'select * from users where id = ?', 'bindings' => [7],
    'connection_name' => 'mysql', 'time' => 1.3,
]));
ray()->sendRequest(laravelStyle('mailable', [
    'subject' => 'Welcome', 'from' => 'app@example.com', 'to' => 'ada@example.com',
    'html' => '<h2>Welcome aboard</h2><p>Glad to have you.</p>',
]));
ray()->sendRequest(laravelStyle('event', ['name' => 'UserRegistered', 'event' => 'UserRegistered {id: 7}']));

ray()->newScreen('Jobs');
ray('queued job')->color('blue');

if (in_array('--pause', $argv, true)) {
    ray()->pause();
    ray('resumed');
}
