<?php

declare(strict_types=1);

use Iris\Server;

if((int) ini_get("zend.assertions") !== 1){
	throw new RuntimeException("Run with -d zend.assertions=1");
}

function nextEvent(Server $server) : array{
	for($i = 0; $i < 100; ++$i){
		$event = $server->next();
		if($event !== null){
			return $event;
		}
		Server::wait($server->fd(), 10);
		$server->poll();
	}
	throw new RuntimeException("Iris event timed out");
}

foreach([["relative", 0, 1], ["127.0.0.1", 443, 1], ["/tmp/socket", 0, -1], ["/tmp/socket", 0, 1, "ca"]] as $args){
	try{
		new Server(...$args);
		throw new RuntimeException("Accepted invalid configuration");
	}catch(ValueError){}
}

$dir = sys_get_temp_dir() . "/iris-" . bin2hex(random_bytes(8));
mkdir($dir, 0700);
try{
	$server = new Server("$dir/socket", 0, 1);
	assert(!(new ReflectionObject($server))->isCloneable());
	try{
		serialize($server);
		throw new RuntimeException("Unexpected serialization");
	}catch(Exception $e){
		assert(str_contains($e->getMessage(), "not allowed"));
	}
	try{
		new Server("$dir/socket", 0, 1);
		throw new RuntimeException("Duplicated listener");
	}catch(Exception $e){
		assert($e->getCode() < 0);
	}
	$last = null;
	for($i = 0; $i < 32; ++$i){
		$peer = stream_socket_client("unix://$dir/socket");
		stream_set_timeout($peer, 1);
		$preface = "IRIS\x01\x01\x00\x00" . pack("N", 2 << 20);
		fwrite($peer, substr($preface, 0, 3));
		assert(Server::wait($server->fd(), 100));
		$server->poll();
		assert($server->next() === null);
		fwrite($peer, substr($preface, 3) . pack("N", 3) . "a\0b");
		[$kind, $id] = nextEvent($server);
		assert($kind === 1 && $last !== $id);
		assert(nextEvent($server) === [2, $id, "a\0b"]);
		assert($server->send($id, "xyz") === 1);
		assert($server->acknowledged($id) === 0);
		$server->flush();
		assert(stream_get_contents($peer, 19) === $preface . pack("N", 3) . "xyz");
		fwrite($peer, pack("NJ", 0x03000008, 1) . pack("N", 0));
		assert(nextEvent($server) === [2, $id, ""]);
		assert($server->acknowledged($id) === 1);
		if($i === 0){
			$large = str_repeat("a", 16384);
			$wire = pack("N", strlen($large)) . $large . pack("N", 1) . "b";
			assert(fwrite($peer, $wire) === strlen($wire));
			$event = nextEvent($server);
			assert(nextEvent($server) === [2, $id, "b"]);
			assert($event === [2, $id, $large]);
			$chunk = str_repeat("x", 2 << 20);
			try{
				$server->send($id, $chunk . "x");
				throw new RuntimeException("Accepted oversized message");
			}catch(Exception $e){
				assert($e->getCode() === -7);
			}
			try{
				for($j = 0; $j < 8; ++$j){
					$server->send($id, $chunk);
				}
				throw new RuntimeException("Expected backpressure");
			}catch(Exception $e){
				assert($e->getCode() === -4);
			}
		}
		$server->close($id, false);
		assert(nextEvent($server)[0] === 3);
		assert($server->next() === null);
		$server->close($id, false);
		try{
			$server->send($id, "stale");
			throw new RuntimeException("Accepted stale handle");
		}catch(Exception $e){
			assert($e->getCode() === -2);
		}
		$last = $id;
		fclose($peer);
	}
	$server->shutdown();
	$server->shutdown();
	assert(!file_exists("$dir/socket"));
	$server = new Server("$dir/socket", 0, 1);
	$server->shutdown();
}finally{
	unset($server);
	if(file_exists("$dir/socket.lock")){
		unlink("$dir/socket.lock");
	}
	rmdir($dir);
}
echo "Iris extension tests passed\n";
