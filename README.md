# ext-iris

A PHP 8.4 extension for 64-bit Linux. Zig 0.17 and [phpz](https://github.com/happystraw/phpz) expose a server-side event loop using the Iris v1 C ABI. The extension links libiris.a, including its private TLS implementation.

## Build and test

Build [iris-zig](https://github.com/TrixNEW/iris-zig) at revision `eae001130a300e4ba956af91c838b9eca18649a3` in a sibling checkout for the measured TLS and buffer changes. The earlier `56f7b52` C ABI is still supported. Use the same PHP headers and thread-safety setting as the target runtime.

```sh
(cd ../iris-zig && zig build -Doptimize=ReleaseSafe)
zig build install test -Doptimize=ReleaseSafe \
  -Dphp-include-dir="$(php-config --include-dir)" -Dphp="$(command -v php)"
php -n -d extension="$PWD/zig-out/modules/iris.so" --ri iris
```

Set `-Diris-prefix=/path/to/prefix` to use another installation containing `include/iris.h` and `lib/libiris.a`. Load the resulting module with `extension=iris.so`. After changing [the API stub](iris.stub.php), regenerate the header using PHP 8.4's `php build/gen_stub.php /path/to/iris.stub.php`.

## Server API

Use one owner thread for each `Iris\Server`. Port zero requires an absolute Unix socket path under a private directory and accepts the same effective UID. A nonzero port requires a numeric bind address, PEM trust roots, certificate chain, private key and the authorized client's SHA-256 SPKI digest (64 hex digits). TCP always uses mutual TLS.

Call `poll()` without blocking, drain `next()` until null, then `flush()`. Each event contains a kind, connection handle and value.

| Kind | Meaning | Value |
| --- | --- | --- |
| 1 | Opened | 0 |
| 2 | Message | Binary string, at most 2 MiB |
| 3 | Closed | Iris close reason |
| 4 | Writable | 0 |

Use `Server::wait($fd, $timeoutMs)` on the descriptor from `fd()` to integrate with an external sleeper. Respect `timeoutMs()` (negative means no deadline). The wait accepts 0 to 1000 ms. Stop and join any waiter before shutdown, destruction or replacing the server. Never close the borrowed descriptor.

`send()` returns a sequence scoped to the current handle. Exception code -4 means the message was refused. Bound pending data and retry in order on writable. Other negative codes are Iris ABI failures. `acknowledged()` returns cumulative peer transport delivery, with no application commit guarantee. Never replay ambiguous sends on reconnect. `close($id, true)` starts a graceful drain while polling continues. `shutdown()` releases the loop immediately. TLS closes at the traffic-key limit, requiring a new connection and fresh application authentication.
