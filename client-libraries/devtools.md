---
title: Clients Libraries and Developer Tools
---
<!--
Copyright (c) 2005-2026 Broadcom. All Rights Reserved. The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.

All rights reserved. This program and the accompanying materials
are made available under the terms of the under the Apache License,
Version 2.0 (the "License”); you may not use this file except in compliance
with the License. You may obtain a copy of the License at

https://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.
-->

# Clients Libraries and Developer Tools

## Overview {#overview}

RabbitMQ is [officially supported](/docs/platforms) on a number of
operating systems and has several official client libraries. In addition, the RabbitMQ community
has created numerous clients, adaptors and tools that we list here for
your convenience.

Please [contact us](/contact) with suggestions for things you
would like to see added to this list.

*Note:* items with a check mark (&#x2713;) are officially supported by Team RabbitMQ and VMware.

## Choosing an AMQP Client Library {#choosing-amqp-client}

For new applications, the RabbitMQ team recommends using an [AMQP 1.0 client library](./amqp-client-libraries)
over an AMQP 0.9.1 client library.
See [AMQP 1.0 vs. AMQP 0.9.1](/docs/amqp#amqp-10-vs-amqp-091) for a comparison of the protocols.

The AMQP 0.9.1 client libraries supported by the RabbitMQ team continue to receive bug fixes and security fixes.
When a requested feature is already available in AMQP 1.0 and the corresponding AMQP 1.0 client library,
or a limitation inherent to AMQP 0.9.1 is already addressed by AMQP 1.0,
the supported path is to adopt an AMQP 1.0 client library.

## Management Tools

### Built-in

 * [Core CLI tools](/docs/cli/): `rabbitmqctl`, `rabbitmq-diagnostics`, `rabbitmq-upgrade`, `rabbitmq-queues`, and so on

### HTTP API

 * [`rabbitmqadmin` v2](/docs/management-cli/): an HTTP API-based management tool developed by the Team RabbitMQ

## Load Testing and Workload Simulation {#workload-simulation}

 * &#x2713; [PerfTest](https://perftest.rabbitmq.com/) for publishing and consuming over AMQP 0.9.1
 * &#x2713; [Stream PerfTest](https://github.com/rabbitmq/rabbitmq-stream-perf-test) for publishing
   and consuming over the [Stream Protocol](/docs/protocols#rabbitmq-streams)
 * &#x2713; [OMQ](https://github.com/rabbitmq/omq) for publishing and consuming over AMQP 1.0, AMQP 0.9.1, STOMP, and MQTT 3.1/3.1.1/5.0

## Java and Spring {#java-dev}

### Java
 * &#x2713; [RabbitMQ AMQP 1.0 Java client](https://github.com/rabbitmq/rabbitmq-amqp-java-client) and the [AMQP 1.0 client library guide](./amqp-client-libraries)
 * &#x2713; [RabbitMQ Stream Java client](https://github.com/rabbitmq/rabbitmq-stream-java-client)
 * &#x2713; [RabbitMQ JMS client](./jms-client)
 * &#x2713; [RabbitMQ AMQP 0.9.1 Java client](./java-client) and its [developer guide](./java-api-guide)

### Spring Framework

 * &#x2713; [Spring AMQP project for Java](https://spring.io/projects/spring-amqp)
 * &#x2713; [Spring Cloud Data Flow](https://dataflow.spring.io/)
 * &#x2713; [Spring Integration](http://docs.spring.io/spring-integration/reference/amqp.html)


## .NET {#dotnet-dev}

Client libraries:

 * &#x2713; [RabbitMQ AMQP 1.0 .NET client](https://github.com/rabbitmq/rabbitmq-amqp-dotnet-client) and the [AMQP 1.0 client library guide](./amqp-client-libraries)
 * &#x2713; [RabbitMQ Stream .NET client](https://github.com/rabbitmq/rabbitmq-stream-dotnet-client)
 * &#x2713; [RabbitMQ AMQP 0.9.1 .NET client](./dotnet) (supports .NET Core and .NET 4.6.1+)

Higher level frameworks:

 * [NServiceBus](http://particular.net/nservicebus), the most popular open-source service bus for .NET.
 * [Brighter](https://www.goparamore.io/), a Command Processor & Dispatcher implementation with support for task queues
 * [Cambion](https://cambion.whitestone.no/), an MIT licensed open-source distributed application framework for .NET
 * [EasyNetQ](http://easynetq.com), an easy to use, opinionated .NET API for RabbitMQ
 * [MassTransit](https://masstransit.io/), an open-source distributed application framework for .NET.
 * [Rebus](https://rebus.fm/what-is-rebus/), an MIT licensed open-source service bus for .NET.

Miscellaneous projects:

 * [RabbitMQTools](https://github.com/mariuszwojcik/RabbitMQTools), PowerShell module containing cmdlets to manage RabbitMQ


## Ruby {#ruby-dev}

 * &#x2713; [Bunny](http://rubybunny.info), a dead easy to use RabbitMQ Ruby client
 * [AMQP::Client](https://github.com/cloudamqp/amqp-client.rb), a lightweight and high performance AMQP Ruby client
 * [March Hare](http://rubymarchhare.info), a JRuby RabbitMQ client
 * [Sneakers](http://jondot.github.io/sneakers/), a fast background processing framework for Ruby and RabbitMQ
 * [Hutch](https://github.com/ruby-amqp/hutch), a conventions-based framework for writing (Ruby) services that communicate over RabbitMQ.
 * [Ruby RabbitMQ HTTP API client](https://github.com/ruby-amqp/rabbitmq_http_api_client)
 * [Ruby RabbitMQ clients blog](http://blog.rubyrabbitmq.info)
 * [Ruby RabbitMQ clients mailing list](http://groups.google.com/group/ruby-amqp/)


## Python {#python-dev}

 * &#x2713; [RabbitMQ AMQP 1.0 Python client](https://github.com/rabbitmq/rabbitmq-amqp-python-client/) and the [AMQP 1.0 client library guide](./amqp-client-libraries),
 * &#x2713; [pika](http://pypi.python.org/pypi/pika), a pure-Python AMQP 0-9-1 client ([source code](https://github.com/pika/pika),
   [API reference](http://readthedocs.org/docs/pika/en/latest/index.html))
 * &#x2713; [rstream](https://github.com/rabbitmq-community/rstream): RabbitMQ Stream Python client
 * [rbfly](https://gitlab.com/wrobell/rbfly): RabbitMQ Stream Python client
 * [aio-pika](https://github.com/mosquito/aio-pika), a pure-Python AMQP 0-9-1 client built for Python 3 and asyncio ([source code](https://github.com/mosquito/aio-pika),
   [API reference](https://aio-pika.readthedocs.org/))
 * [aioamqp](https://pypi.org/project/aioamqp/), a pure-Python AMQP 0-9-1 library using asyncio ([source code](https://github.com/Polyconseil/aioamqp),
   [docs](https://aioamqp.readthedocs.io/en/latest/))
 * [FastStream](https://pypi.org/project/faststream/), a powerful and easy-to-use Python library for building asynchronous services that interact with event streams. ([source code](https://github.com/ag2ai/FastStream), [docs](https://faststream.ag2.ai/latest/))
 * [amqp-client-python](https://pypi.org/project/amqp-client-python/), Client with high level of abstraction for manipulation of messages in the event bus RabbitMQ. ([source code](https://github.com/nutes-uepb/amqp-client-python), [docs](https://nutes-uepb.github.io/amqp-client-python/))
 * [Repid](https://pypi.org/project/repid/), a simple, fast, and extensible async task queue framework, with built-in AsyncAPI 3.0 schema generation and AMQP 1.0 client implementation. ([source code](https://github.com/aleksul/repid), [docs](https://repid.aleksul.space))

Miscellaneous projects:

 * [Celery](http://docs.celeryproject.org/en/latest/), a distributed task queue for Django and pure Python


## PHP {#php-dev}

 * &#x2713; [php-amqplib](https://github.com/php-amqplib/php-amqplib) a pure PHP, fully featured RabbitMQ client
 * [RabbitMqBundle](https://github.com/php-amqplib/rabbitmqbundle) incorporates RabbitMQ messaging with the Symfony2 web framework
 * [PECL AMQP library](http://pecl.php.net/package/amqp) built on top of the [RabbitMQ C client](https://github.com/alanxz/rabbitmq-c)
 * [Thumper](https://github.com/php-amqplib/Thumper) a library of messaging patterns
 * [Rabbit RS](https://github.com/Goopil/php-rabbit-rs) a RabbitMQ transport for PHP and Laravel built on a native Rust runtime
 * [CAMQP](http://www.yiiframework.com/extension/amqp/) an extension for the Yii framework providing a gateway for RabbitMQ messaging
 * [AMQP Interop](https://github.com/queue-interop/queue-interop#amqp-interop) is a set of unified AMQP 0-9-1 interfaces in PHP and their implementations
 * [Bowler](https://github.com/Vinelab/bowler) is a RabbitMQ client abstraction for Laravel


## JavaScript and Node {#node-dev}

 * [amqplib](https://github.com/amqp-node/amqplib): RabbitMQ (AMQP 0-9-1) client for Node.js
 * [amqp-client](https://github.com/cloudamqp/amqp-client.js): High performance client for both NodeJS and browsers (WebSocket), written in TypeScript
 * [rabbit.js](https://github.com/squaremo/rabbit.js): message patterns in node.js using RabbitMQ
 * [rabbitmq-stream-js-client](https://github.com/coders51/rabbitmq-stream-js-client): RabbitMQ Stream NodeJS client
 * [amqp-stats](https://github.com/timisbusy/node-amqp-stats): a node.js interface for RabbitMQ management statistics
 * [Rascal](https://github.com/onebeyond/rascal): a config driven wrapper for [amqp.node](https://github.com/amqp-node/amqplib) supporting multi-host connections,
   automatic error recovery, redelivery flood protection, transparent encryption and channel pooling.
 * [node-rabbitmq-client](https://github.com/cody-greene/node-rabbitmq-client): RabbitMQ (AMQP 0-9-1) client library with auto-reconnect, zero dependencies, TypeScript support, and Promise-based API.
 * [ComQ](https://github.com/toa-io/comq): Production grade RPC and pub/sub.
 * [Rabbit Relay](https://github.com/bitspacerlabs/rabbit-relay): a TypeScript-first RabbitMQ framework for Node.js built on top of [amqplib](https://github.com/amqp-node/amqplib), with typed/versioned events, publisher confirms, bounded retries and dead-letter queues, RPC, reconnect recovery, topology planning/validation/diff CLI, and OpenTelemetry.


## Go {#go-dev}

 * &#x2713; [RabbitMQ AMQP 1.0 Go client](https://github.com/rabbitmq/rabbitmq-amqp-go-client) and the [AMQP 1.0 client library guide](./amqp-client-libraries)
 * &#x2713; [RabbitMQ Stream Go client](https://github.com/rabbitmq/rabbitmq-stream-go-client)
 * &#x2713; [RabbitMQ AMQP 0.9.1 Go client](https://github.com/rabbitmq/amqp091-go)
 * Rabbit Hole, [RabbitMQ HTTP API client for Go](https://github.com/michaelklishin/rabbit-hole)


## iOS and Android {#ios-android}

 * &#x2713; [Swift 6 AMQP 0-9-1 client](https://github.com/michaelklishin/bunny-swift) from the RabbitMQ team
 * &#x2713; [Swift 6 client for the RabbitMQ HTTP API](https://github.com/michaelklishin/rabbitmq-http-api-client-swift) from the RabbitMQ team

## Swift {#swift-dev}

 * &#x2713; [Swift 6 AMQP 0-9-1 client](https://github.com/michaelklishin/bunny-swift) from the RabbitMQ team
 * &#x2713; [Swift 6 client for the RabbitMQ HTTP API](https://github.com/michaelklishin/rabbitmq-http-api-client-swift) from the RabbitMQ team


## Rust {#rust-dev}

 * [amqprs](https://github.com/gftea/amqprs), async Rust client, easy-to-use APIs, lock-free, tokio-based
 * &#x2713; [RabbitMQ Stream Rust client](https://github.com/rabbitmq/rabbitmq-stream-rust-client)
 * [Lapin](https://github.com/amqp-rs/lapin), a mature Rust client
 * [amiquip](https://crates.io/crates/amiquip), a RabbitMQ client written in pure Rust

## Crystal {#crystal-dev}

 * [amqp-client](https://github.com/cloudamqp/amqp-client.cr), an AMQP 0-9-1 client for Crystal

## Julia {#julia-dev}

 * [AMQPClient.jl](https://github.com/JuliaComputing/AMQPClient.jl), an AMQP 0-9-1 client for Julia

## Other JVM Languages {#alt-jvm-dev}

### Scala

 * [Lepus](https://github.com/hnaderi/lepus): a purely functional, non-blocking RabbitMQ client for Scala, Scala.js and Scala Native
 * [Op-Rabbit](https://github.com/SpinGo/op-rabbit), an opinionated Akka-based RabbitMQ client for Scala
 * [RabbitMQ module for Play Framework](https://www.playframework.com/modules/rabbitmq-0.0.9/home)
 * [Lift RabbitMQ module](https://github.com/liftmodules/amqp)

### Groovy and Grails

 * [Grails RabbitMQ plugin](https://github.com/budjb/grails-rabbitmq-native)
 * [Grails with RabbitMQ for messaging](https://guides.grails.org/grails-rabbitmq/guide/index.html)
 * [Green Bunny, Groovy RabbitMQ client](https://github.com/michaelklishin/green_bunny) inspired by Bunny

### Clojure

 * [Langohr, a Clojure RabbitMQ client built on top of the official Java one](https://github.com/michaelklishin/langohr)
 * [Bunnicula, Component based framework for Clojure built on top of the official Java one](https://github.com/nomnom-insights/nomnom.bunnicula)

### JRuby

 * [March Hare, a JRuby RabbitMQ client](http://rubymarchhare.info)

### Kotlin

 * [Kourier, a Kotlin AMQP 0.9.1 client](https://kourier.dev)

## C and C++ {#c-dev}

 * [rmqcpp](https://github.com/bloomberg/rmqcpp), a modern async-capable, testable client for C++ that follows the best practices
 * [amqpcpp](https://github.com/akalend/amqpcpp), a C++ message library for RabbitMQ
 * [AMQP-CPP](https://github.com/CopernicaMarketingSoftware/AMQP-CPP), a C++ RabbitMQ client
 * [Hareflow](https://github.com/coveooss/hareflow), a RabbitMQ stream client for C++
 * [RabbitMQ C client](https://github.com/alanxz/rabbitmq-c)
 * [RabbitMQ C stream client](https://github.com/GianfrancoGGL/rabbitmq-stream-c-client)


## Monitoring {#monitoring-tools}

 * See [Monitoring](/docs/monitoring) and [Prometheus](/docs/prometheus) guides.
 * [SolidPing](https://github.com/fclairamb/solidping): an opinionated open source, self-hosted uptime monitor that relies on the RabbitMQ HTTP API


## Visualisation {#viz}

 * [RabbitGUI](https://rabbitgui.com), a tool for vizualizing and managing dead letter queues.
 * [Warren](https://warrenops.io), a Web UI for browsing dead-lettered messages
 * [LibreDB Studio](https://github.com/libredb/libredb-studio), an open source web database IDE that browses virtual hosts, queues, exchanges and streams over the HTTP API and reads stream messages without consuming them (RabbitMQ 4.2 and later)


## Unity 3D {#unity-dev}

 * [Unity 3D RabbitMQ Client](https://github.com/meverett/Unity3D.Amqp)


## Erlang {#erlang-dev}

 * &#x2713; [RabbitMQ AMQP 1.0 Erlang client](https://github.com/rabbitmq/rabbitmq-server/tree/main/deps/rabbitmq_amqp_client#readme)
 * &#x2713; [RabbitMQ AMQP 0.9.1 Erlang client](./erlang-client-user-guide)
 * [RabbitMQ Stream Erlang client](https://gitlab.com/evnu/lake)
 * [bunny_farm](https://github.com/muxspace/bunny_farm), a simplifying wrapper for the Erlang client
 * [RabbitMQ Messaging Patterns](https://github.com/videlalvaro/rmq_patterns), a library of messaging patterns implemented in Erlang


## Haskell {#haskell-dev}

 * A [RabbitMQ client for Haskell](https://github.com/hreinhardt/amqp)


## OCaml {#ocaml-dev}

 * A [RabbitMQ client for OCaml](https://github.com/andersfugmann/amqp-client)


## Provisioning (Docker, Kurtosis, etc) {#operations}

* [RabbitMQ Docker image](https://hub.docker.com/_/rabbitmq/)
* [Kurtosis Starlark package](https://github.com/kurtosis-tech/rabbitmq-package)

## Database Integration {#database-integration}

* [Oracle Stored Procedures for RabbitMQ](https://github.com/pmq/rabbitmq-oracle-stored-procedures) integration.
* [RabbitMQ component for SQL Server Integration Services (SSIS)](https://github.com/kzhen/SSISRabbitMQ).
* [RabbitMQ Riak Exchange](https://github.com/jbrisbin/riak-exchange): a custom exchange type for RabbitMQ that uses Riak as a backing store.
* [Riak RabbitMQ postcommit Hook](https://github.com/jbrisbin/riak-rabbitmq-commit-hooks): a postcommit hook for Riak that sends any modified entries to RabbitMQ.

## CLI Tools {#rabbitmq-cli}

 * &#x2713; [RabbitMQ CLI tools](/docs/cli)
 * &#x2713; [rabbitmqadmin](/docs/management-cli), a command line tool that targets RabbitMQ HTTP API
 * [amqp-utils](https://github.com/dougbarth/amqp-utils), command line utils for interacting with an AMQP based queue (in Ruby)
 * [rabtap](https://github.com/jandelgado/rabtap), RabbitMQ wire tap and swiss army knife command line tool (in go)


## 3rd party plugins {#community-plugins}

 * [RabbitMQ Global Fanout Exchange](https://github.com/videlalvaro/rabbitmq-global-fanout-exchange): a custom exchange type that fans out messages
   to every queue in the broker no matter what the   bindings or vhosts.
 * [SMTP gateway for RabbitMQ](https://github.com/gotthardp/rabbitmq-email)


## Perl {#perl-dev}

 * [RabbitFoot](https://github.com/cooldaemon/RabbitFoot), an asynchronous and multi-channel RabbitMQ client using Coro and AnyEvent::RabbitMQ
 * [AnyEvent::RabbitMQ](https://github.com/cooldaemon/AnyEvent-RabbitMQ), an asynchronous and multi-channel RabbitMQ client


## OCaml {#ocaml-dev}

 * [NetAMQP](http://projects.camlcity.org/projects/netamqp.html), a native AMQP 0-9-1 client for Ocaml tested against RabbitMQ


## Common Lisp {#lisp-dev}

 * [cl-rabbit](https://github.com/lokedhs/cl-rabbit) a Common Lisp client library for RabbitMQ


## COBOL {#cobol-dev}

 * [Using rabbitmq-c From COBOL](https://assortedrambles.blogspot.com/2013/04/using-rabbitmq-from-cobol_9584.html)


## Traffic Capture and Protocol Analysis {#protocol-analysis}

 * [Wireshark](/amqp-wireshark) is the world's foremost
   network protocol analyzer

## Specialized Proxies

 * [AMQProxy](https://github.com/cloudamqp/amqproxy): an AMQP 0-9-1 proxy, with connection and channel pooling/reusing
 * [Arke](https://github.com/sassoftware/arke/): a gRPC proxy that can publish to and consume from RabbitMQ over AMQP 0-9-1

## Miscellaneous {#miscellaneous}

 * [bevis](https://github.com/bkjones/bevis): a syslog listener that forwards messages over RabbitMQ
 * [flume-amqp-plugin](https://github.com/stampy88/flume-amqp-plugin):
   a plugin for [Flume](https://github.com/cloudera/flume/wiki) (a Hadoop data loader) that allows you to use a RabbitMQ node as a data source.
 * [Delphi/Free Pascal RabbitMQ Client](http://www.habarisoft.com/habari_rabbitmq.html)
 * [amqpcat](https://github.com/cloudamqp/amqpcat): a netcat-like CLI tool for producing and consuming AMQP 0-9-1 messages
 * [XMPP adaptor](https://github.com/ericliang/rabbitmq-xmpp)
 * [WhatsApp gateway for RabbitMQ](https://arabybot.com/integrations/rabbitmq?lang=en): consumes a queue and sends each message on WhatsApp ([source](https://github.com/arabybot/rabbitmq-whatsapp))
