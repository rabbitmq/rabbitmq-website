---
title: MQTT Plugin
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

import Tabs from '@theme/Tabs';
import TabItem from '@theme/TabItem';

# MQTT Plugin

## Overview {#overview}

RabbitMQ supports MQTT versions
[3.1](https://public.dhe.ibm.com/software/dw/webservices/ws-mqtt/mqtt-v3r1.html),
[3.1.1](https://docs.oasis-open.org/mqtt/mqtt/v3.1.1/os/mqtt-v3.1.1-os.html), and
[5.0](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html)
via a plugin that ships in the core distribution.

This guide covers the following topics:

 * [How to enable the plugin](#enabling-plugin)
 * [Supported MQTT features](#features) and [limitations](#limitations)
 * [MQTT plugin implementation overview](#implementation)
 * The [QoS 0 registry](#qos0-subscriptions) and the [MQTT QoS 0 queue type](#qos0-queue-type)
 * When (not) to use [quorum queues](#quorum-queues)
 * [Users and authentication](#authentication) and [remote connections](#local-vs-remote)
 * [Key configurable settings](#config) of the plugin
 * [TLS support](#tls)
 * [Virtual hosts](#virtual-hosts)
 * [Metrics](#metrics)
 * [Performance and scalability check list](#scalability)
 * [Proxy protocol](#proxy-protocol)
 * [Sparkplug support](#sparkplug-support)

## Enabling the Plugin {#enabling-plugin}

The MQTT plugin is included in the RabbitMQ distribution. Before clients can successfully
connect, it must be enabled on all cluster nodes using [rabbitmq-plugins](./man/rabbitmq-plugins.8):

```bash
rabbitmq-plugins enable rabbitmq_mqtt
```

## Supported MQTT features {#features}

RabbitMQ supports most MQTT 5.0 features including the following:

* [QoS 0 (at most once)](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901235) and [QoS 1 (at least once)](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901236) publish & subscribe
* TLS, OAuth 2.0
* [Clean](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901039) and non-clean sessions
* [Message Expiry Interval](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901112)
* [Subscription Identifier](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901166) and [Subscription Options](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901169)
* [Will messages](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901040) including [Will Delay Interval](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901062)
* [Request / Response](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901253) including interoperability with other protocols such as AMQP 0.9.1 and AMQP 1.0
* [Topic Alias](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901113)
* [Retained](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901104) messages with the limitations described in section [Retained Messages and Stores](#retained)
* [MQTT over a WebSocket](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901285) via the [RabbitMQ Web MQTT Plugin](./web-mqtt)

The [MQTT 5.0 blog post](/blog/2023/07/21/mqtt5) provides a complete list of supported MQTT 5.0 features including their usage and implementation details.

MQTT clients can interoperate with other protocols.
For example, MQTT publishers can send messages to AMQP 0.9.1 or AMQP 1.0 consumers if these consumers consume from a queue
that is bound to the MQTT [topic exchange](/tutorials/amqp-concepts#exchange-topic) (configured via `mqtt.exchange` and defaulting to `amq.topic`).
Likewise an AMQP 0.9.1, AMQP 1.0, or STOMP publisher can send messages to an MQTT subscriber if the publisher publishes to the MQTT topic exchange.

## How the MQTT plugin works {#implementation}

RabbitMQ MQTT plugin targets MQTT 3.1, 3.1.1, and 5.0 supporting a broad range
of MQTT clients. It also makes it possible for MQTT clients to interoperate
with [AMQP 0-9-1, AMQP 1.0, and STOMP](./protocols) clients.
There is also support for multi-tenancy.

### Mapping MQTT to the AMQP 0.9.1 model

RabbitMQ core implements the AMQP 0.9.1 model.
The plugin builds on top of the AMQP 0.9.1 entities: [exchanges](/tutorials/amqp-concepts#exchanges), [queues](./queues), and bindings.
Messages published to MQTT topics are routed by an AMQP 0.9.1 topic exchange.
MQTT subscribers consume from queues bound to the topic exchange, with one exception:
QoS 0 subscriptions of sessions that last only as long as the network connection are kept in memory by the [QoS 0 registry](#qos0-subscriptions),
without a queue metadata record and without bindings in the [metadata store](./metadata-store).

The MQTT plugin creates at most two queues per MQTT session:

* A queue for the QoS 1 subscriptions of the session.
* A queue for the QoS 0 subscriptions of the session, if the session outlasts the network connection,
or in the cases listed in section [MQTT QoS 0 Queue Type](#qos0-queue-type).

An MQTT client that never sends a [SUBSCRIBE](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901161) packet, and only publishes messages, has no queues.

When listing queues you will observe the queue naming pattern `mqtt-subscription-<MQTT client ID>qos[0|1]` where `<MQTT client ID>` is the MQTT [client identifier](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901059) and `[0|1]` is either `0` for a QoS 0 subscription or `1` for a QoS 1 subscription.
Having a separate queue per MQTT subscriber allows every MQTT subscriber to receive its own copy of the application message.

The plugin creates queues transparently for MQTT subscribing clients.
The MQTT specification does not define the concept of queues and MQTT clients are not aware that these queues exist.
A queue is an implementation detail of how RabbitMQ implements the MQTT protocol.

### Queue Types

An MQTT client can publish a message to any queue type.
For that to work, a [classic queue](./classic-queues), [quorum queue](./quorum-queues), or [stream](./streams) must be bound to the topic exchange with a binding key matching the topic of the [PUBLISH](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901100) packet.

The MQTT plugin creates classic queues, quorum queues, or [MQTT QoS 0 queues](#qos0-queue-type) for MQTT subscribers.
By default, the plugin creates classic queues.

The plugin can be configured to create quorum queues (instead of classic queues) for subscribers whose MQTT session lasts longer than their MQTT network connection.
This is explained in section [Quorum Queues](#quorum-queues).

QoS 0 subscriptions of sessions that last only as long as the MQTT network connection are usually kept in the [QoS 0 registry](#qos0-subscriptions).
They still use the MQTT QoS 0 queue type, but the plugin creates no queue metadata record for them.

### [Queue Properties](./queues#properties) and [Arguments](./queues#optional-arguments)

Since RabbitMQ 3.12 all queues created by the MQTT plugin

* are [durable](./queues#durability), i.e. queue metadata is stored on disk.
* are [exclusive](./queues#exclusive-queues) if the MQTT session lasts as long as the MQTT network connection.
In that case, RabbitMQ will delete all state for the MQTT client - including its queue - when the network connection (and session) ends.
Only the subscribing MQTT client can consume from its queue.
* are not `auto-delete`. For example, if an MQTT client subscribes to a topic and subsequently unsubscribes, the queue will not be deleted.
However, the queue will be deleted when the MQTT session ends.
* have a [Queue TTL](./ttl#queue-ttl) set (queue argument `x-expires`) if the MQTT session expires eventually (i.e. session expiry is not disabled by the RabbitMQ operator, see below) and outlasts the MQTT network connection.
The Queue TTL (in milliseconds) is determined by the minimum of the [Session Expiry Interval](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901048) (in seconds) requested by the MQTT client in the [CONNECT](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901033) packet and the server side configured `mqtt.max_session_expiry_interval_seconds`.

The default value for `mqtt.max_session_expiry_interval_seconds` is 86400 (1 day).
A RabbitMQ operator can force all MQTT sessions to end as soon as their network connections end by setting this parameter to `0`.

A RabbitMQ operator can allow MQTT sessions to last forever by setting this parameter to `infinity`.
This carries a risk: short-lived clients that don't use clean sessions can leave queues and messages behind, which will consume resources and require manual cleanup.

RabbitMQ deletes any state for the MQTT client when the MQTT session ends.
This state includes the client's queue(s) including QoS 0 and QoS 1 messages and the queue bindings (i.e. the client's subscriptions).

### Topic level separator and wildcards

The MQTT protocol specification defines slash ("/") as [topic level separator](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901243) whereas
AMQP 0-9-1 defines a dot (".") as topic level separator. This plugin translates patterns under the hood
to bridge the two.

For example, MQTT topic `cities/london` becomes AMQP 0.9.1 topic `cities.london` and vice versa.
Therefore, when an MQTT client publishes a message with topic `cities/london`, if an AMQP 0.9.1 client wants to receive that message, it should create a binding from its queue
to the topic exchange with binding key `cities.london`.

Vice versa, when an AMQP 0.9.1 client publishes a message with topic `cities.london`, if an MQTT client wants to receive that message, it should create an MQTT subscription with topic filter `cities/london`.

This has one important limitation: MQTT topics that have dots in them won't work as expected and are to be avoided, the same goes for AMQP 0-9-1 routing and binding keys that contains slashes.

Furthermore, MQTT defines the plus sign ("+") as [single-level wildcard](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901245) whereas AMQP 0.9.1
defines the asterisk sign ("*") to match a single word:

| MQTT | AMQP 0.9.1 | Description |
|---|---|---|
| / (slash) | . (dot) | topic level separator |
| + (plus) | * (asterisk) | single-level wildcard (match a single word) |
| # (hash) | # (hash) | multi-level wildcard (match zero or more words) |

Because of this translation, the asterisk ("*") in an MQTT topic filter acts as a single-level wildcard,
and topic filters that translate to the same binding key, such as `cities/*` and `cities/+` or
`cities.london` and `cities/london`, are treated as the same subscription.

## QoS 0 Registry {#qos0-subscriptions}

The **QoS 0 registry** keeps a subscription in memory, without a queue metadata record and without bindings in the [metadata store](./metadata-store), if both of the following conditions are met:

1. The MQTT client subscribes with QoS 0.
2. The MQTT 5.0 client connects with a [Session Expiry Interval](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901048) of 0, or the MQTT 3.1 or 3.1.1 client connects with CleanSession set to 1.

The second condition means that the MQTT session lasts only as long as the network connection.
Many IoT devices subscribe this way, for example to receive commands from backend applications on a topic of their own.

### How It Works {#qos0-registry}

Each node runs its own QoS 0 registry, a process that keeps the QoS 0 subscriptions of the connections on that node in memory.
The registries tell each other which topic filters have subscribers on which node, but not which connections subscribed.
Nothing is written to the metadata store or to disk.
Messages are still delivered by the [MQTT QoS 0 queue type](#qos0-queue-type) to the mailbox of the MQTT connection process of the subscriber,
so metrics of these subscriptions, such as `rabbitmq_global_messages_delivered_total`, have label `queue_type="rabbit_mqtt_qos0_queue"`.

This makes a difference when many devices reconnect at the same time, for example when a node fails, during a rolling upgrade, or when a load balancer moves connections:

* A queue metadata record and its bindings cost several writes to the metadata store per device on connect, subscribe and disconnect, and a majority of nodes has to agree on each of them.
  In contrast, a subscription in the registry costs a few in-memory operations on the node of the device, plus a message to the other nodes when a node gets its first subscriber for a topic filter or loses its last one.
  Using the registry, devices can therefore subscribe again as fast as the nodes accept their connections.
* The queue metadata records and bindings of a failed node stay in the metadata store until that node restarts.
  In contrast, with the registry, when a node fails, the other nodes drop the subscriptions of its connections right away.

Publishers of all protocols reach these subscribers through the MQTT topic exchange, just like they reach queues bound to it.
A publisher sends a message directly to the matching subscribers on its own node, and one copy to each other node that has matching subscribers, where a **relay** process delivers it to the subscribers on that node.

After the SUBACK, publishers on the node of the subscriber route messages to the new subscription right away, and publishers on other nodes shortly after.
This is a similar "eventual consistency" semantic as for bindings in the metadata store.

Each node routes messages only to the topic filters that it has received from the other nodes.
When a node detects that another node is down or unreachable, it drops the topic filters of that node, and receives them again after the node reconnects.
In the meantime, a message whose only matching subscribers are on that node is [unroutable](./publishers#unroutable).
A node that starts waits for at most 15 seconds to receive the topic filters of the other nodes before it accepts client connections.

### Differences From Queue Metadata Records {#qos0-registry-differences}

Because subscriptions in the registry have no queue metadata record and no bindings in the metadata store:

* They are not listed by `rabbitmqctl list_queues` and `rabbitmqctl list_bindings`, nor as queues and bindings in the management UI and the HTTP API.
  The page of an MQTT connection in the management UI and the `GET /api/connections/{name}/mqtt` HTTP API endpoint show the subscriptions of that connection.
  The management UI also shows the number of these subscriptions on the page of each node and on the Overview page
* Cluster-wide queue limits don't apply. Use `mqtt.max_subscriptions_per_session` instead, see [Subscription Limits](#subscription-limits)
* Permissions are checked as if the client declared, bound and consumed from a queue named `mqtt-subscription-<MQTT client ID>qos0`, so existing [permissions](#authorization-and-queue-permissions) keep working
* In MQTT 5.0, if the only subscription that matches a QoS 1 PUBLISH is the publisher's own subscription with No Local set, the PUBACK reason code is Success (`0x00`) instead of No matching subscribers (`0x10`).
  The MQTT 5.0 specification allows both

### Operations {#qos0-registry-operations}

* The registry is used once the `rabbitmq_5.0.0` [feature flag](./feature-flags) is enabled.
  Clients that subscribed with QoS 0 before the flag was enabled keep their queue metadata record `mqtt-subscription-<MQTT client ID>qos0` and its bindings until they disconnect
* The MQTT plugin must be enabled on all cluster nodes, and `mqtt.exchange` must be the same on all nodes
* The MQTT exchange must not be auto-delete, and must not be deleted while clients are subscribed
* Apply [federation](./federated-exchanges) policies to the MQTT exchange before clients connect.
  Exchange federation learns from the bindings of an exchange which messages to fetch from the upstream, so QoS 0 subscriptions to an exchange with a federation policy use [queue metadata records and bindings](#qos0-queue-type) instead of the registry.
  If a federation policy is applied to an exchange that already has subscriptions in the registry, their clients are disconnected within 30 seconds and use queue metadata records when they reconnect.
  A federated exchange that is bound to the MQTT exchange works with the registry

If the registry doesn't work for a use case, it can be turned off in [`rabbitmq.conf`](./configure#config-file):

```ini
mqtt.qos0_registry = false
```

### MQTT QoS 0 Queue Type {#qos0-queue-type}

The MQTT QoS 0 queue type delivers the messages of QoS 0 subscriptions of clean sessions, whether the subscriptions are in the [registry](#qos0-registry) or not.

Instead of using the registry, the plugin creates a queue metadata record of this queue type for the client, named `mqtt-subscription-<MQTT client ID>qos0`,
and stores it with its bindings in the metadata store like the records of other queues, in the following cases:

* The `rabbitmq_5.0.0` feature flag is not enabled
* The MQTT exchange has a federation policy
* `mqtt.qos0_registry` is set to `false`

The MQTT QoS 0 queue type can be thought of as a “pseudo” or “virtual” queue:
It is very different from the other queue types (classic queues, quorum queues, and streams) in the sense that this queue type is neither a separate Erlang process nor does it store messages on disk.
Instead, this queue type is a subset of the Erlang process mailbox.
MQTT messages are directly sent to the MQTT connection process of the subscribing client.
In other words, MQTT messages are sent to any “online” MQTT subscribers.

It is more accurate to think of the queue being "skipped".
The fact that sending messages directly to the MQTT connection process is implemented as a queue type is to simplify routing of messages and protocol interoperability,
such that messages can not only be sent from the MQTT publishing connection process, but also from AMQP 1.0, AMQP 0.9.1, or STOMP publishers.

The [Native MQTT](/blog/2023/03/21/native-mqtt#new-mqtt-qos-0-queue-type) blog post describes the MQTT QoS 0 queue type in more detail.

### Overload Protection {#overload-protection}

QoS 0 messages for clean MQTT sessions have no flow control, with or without the registry.
MQTT messages might therefore arrive faster in the target MQTT connection process mailbox than being delivered from the target MQTT connection process to the MQTT subscribing client.
This can happen when the network connection between MQTT subscribing client and RabbitMQ is poor or in a large fan-in scenario where many publishers overload a single MQTT subscribing client.

To protect against high [memory usage](./memory-use) due to MQTT QoS 0 messages piling up in the MQTT connection process mailbox, RabbitMQ intentionally drops QoS 0 messages for a subscriber if both conditions are true:

1. the number of messages in the MQTT connection process mailbox exceeds the configured `mqtt.mailbox_soft_limit` (defaults to 200), and
1. the socket sending to the MQTT client is busy (not sending fast enough due to TCP backpressure).

Note that there can be other messages in the process mailbox (e.g. applications messages sent from the MQTT subscribing client to RabbitMQ or confirmations from another queue type to the MQTT connection process) which are obviously not dropped.
However, these other messages also contribute to the `mqtt.mailbox_soft_limit`.

Setting `mqtt.mailbox_soft_limit` to 0 disables this mechanism.
Setting `mqtt.mailbox_soft_limit` to a very high value decreases the likelihood of intentionally dropping QoS 0 messages while increasing the risk of causing a cluster wide memory alarm
(especially if the message payloads are large or if there are many overloaded subscribers).

The `mqtt.mailbox_soft_limit` can be thought of a [queue length limit](./maxlength) (although not precisely because, as mentioned previously, the Erlang process mailbox can contain other messages than MQTT application messages).
This is why the configuration key `mqtt.mailbox_soft_limit` contains the word `soft`.
The described overload protection mechanism corresponds roughly to [overflow behaviour](./maxlength#overflow-behaviour) `drop-head` that exists in classic queues and quorum queues.

For subscriptions in the [registry](#qos0-registry), messages from publishers on other nodes are delivered by **relay** processes on the node of the subscriber.
Each node runs a pool of relay processes, and a publisher always uses the same relay process on a given node.
A relay process estimates how long it takes to deliver the messages in its mailbox.
When that's longer than `mqtt.qos0_relay_max_wait_ms`, or when its mailbox holds more than half of `mqtt.qos0_relay_mailbox_hard_limit` messages,
it drops the messages of the publishers that took at least their fair share of its time, and keeps delivering the messages of the other publishers.
Above `mqtt.qos0_relay_mailbox_hard_limit` messages, it drops all messages.

```ini
# twice the number of schedulers by default, at most 1024
mqtt.qos0_relay_pool_size = 16
# 1000 milliseconds by default, 0 disables this limit
mqtt.qos0_relay_max_wait_ms = 1000
# 100,000 messages by default, 0 disables this limit
mqtt.qos0_relay_mailbox_hard_limit = 100000
```

To make sure that RabbitMQ never drops QoS 0 messages intentionally, set `mqtt.mailbox_soft_limit`, `mqtt.qos0_relay_max_wait_ms` and `mqtt.qos0_relay_mailbox_hard_limit` to `0`. However, this is not recommended since this risks RabbitMQ nodes running out of memory.

The following Prometheus metric reported by a given RabbitMQ node shows how many QoS 0 messages its MQTT connections and relay processes dropped in total during the lifetime of that node:
```bash
rabbitmq_global_messages_dead_lettered_maxlen_total{queue_type="rabbit_mqtt_qos0_queue",dead_letter_strategy="disabled"} 0
```
## Using Quorum Queues {#quorum-queues}

Using the `mqtt.durable_queue_type` option, it is possible to opt in to use [quorum queues](./quorum-queues) for subscribers whose MQTT session lasts longer than their MQTT network connection.

:::warning

This value must only be enabled for new clusters before any clients declare durable subscriptions.
Since a queue type cannot be changed after declaration, if the value of this setting is changed for an existing cluster, clients with an existing durable state would run into a queue type mismatch error and fail to subscribe.

:::

Below is a [rabbitmq.conf](./configure#config-file) example that opts in to use quorum queues:

```ini
# must ONLY be enabled for new clusters before any clients declare durable subscriptions
mqtt.durable_queue_type = quorum
```

Currently, this setting applies to **all** MQTT clients that:

1. subscribe with QoS 1, and
2. connected with a [Session Expiry Interval](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901048) greater than 0 (MQTT 5.0) or set CleanSession to 0 (MQTT 3.1.1)

The second condition means that the MQTT session outlasts the MQTT network connection.

While quorum queues are designed for data safety and predictable efficient recovery
from replica failures, they also have downsides. A quorum queue by definition requires
at least three replicas in the cluster. Therefore quorum queues take longer to declare
and delete, and are not a good fit for environments with [high client connection churn](./networking#dealing-with-high-connection-churn) or
environments with many (hundreds of thousands) MQTT subscribers.

Quorum queues are a great fit for a few (hundreds) longer lived clients that actually care a great deal about data safety.


## Users and Access {#authentication}

MQTT clients will be able to connect provided that they have a set of credentials for an existing user with the appropriate permissions.

For an MQTT connection to succeed, it must successfully authenticate and the user must
have the [appropriate permissions](./access-control) to the virtual host used by the
plugin (see below).

MQTT clients can (and usually do) specify a set of credentials when they connect. The credentials
can be a username and password pair, or a x.509 certificate (see below).

The plugin supports anonymous authentication but its use is highly discouraged and it is a subject
to certain limitations (listed below) enforced for a reasonable level of security
by default.

Users and their permissions can be managed using [rabbitmqctl](./cli), [management UI](./management)
or [HTTP API](./management#http-api).

For example, the following commands create a new user for MQTT connections with full access
to the default [virtual host](./vhosts) used by this plugin:

```bash
# username and password are both "mqtt-test"
rabbitmqctl add_user mqtt-test mqtt-test
rabbitmqctl set_permissions -p "/" mqtt-test ".*" ".*" ".*"
rabbitmqctl set_user_tags mqtt-test management
```

Note that colons may not appear in usernames.

### Local vs. Remote Client Connections {#local-vs-remote}

When an MQTT client provides no login credentials, the plugin uses the
`guest` account by default which will not allow non-`localhost`
connections. When connecting from a remote host, here are the options
that make sure remote clients can successfully connect:

 * Create one or more new user(s), grant them full permissions to the virtual host used by the MQTT plugin and make clients
   that connect from remote hosts use those credentials. This is the recommended option.
 * Set `anonymous_login_user` and `anonymous_login_pass` to a non-`guest` user who has the
[appropriate permissions](./access-control).


### Anonymous Connections {#anonymous-connections}

MQTT supports optional authentication (clients may provide no credentials).
Therefore a default set of credentials is used for anonymous connections.

The `anonymous_login_user` and `anonymous_login_pass` configuration keys are used to specify
the credentials:

```ini
anonymous_login_user = some-user
anonymous_login_pass = s3kRe7
```

It is possible to disable anonymous connections:

```ini
mqtt.allow_anonymous = false
anonymous_login_user = none
```

If the `mqtt.allow_anonymous` key is set to `false` then clients **must** provide credentials.

The use of anonymous connections is highly discouraged and it is a subject
to certain limitations (see above) enforced for a reasonable level of security
by default.

### Authorization and Queue Permissions {#authorization-and-queue-permissions}

RabbitMQ implements MQTT subscriptions by using queues with the queue naming pattern `mqtt-subscription-<MQTT client ID>qos[0|1]` where `<MQTT client ID>` is the MQTT [client identifier](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901059) and `[0|1]` is either `0` for a QoS 0 subscription or `1` for a QoS 1 subscription.
Subscriptions in the [QoS 0 registry](#qos0-subscriptions) have no queue metadata record,
but their permissions are checked as if they used a queue with this name.

Because MQTT as a protocol does not have the concept of "queues", users coming from other MQTT brokers might wrongly assume that [Topic Permissions](./access-control#topic-authorisation) are the *only* authorization boundary they need to configure.
However, in RabbitMQ it's recommended to configure variable substitution in permissions so that MQTT clients can strictly only subscribe to their own session queues. For example, restricting queue read access to `^mqtt-subscription-{username}qos.*` or `^mqtt-subscription-{client_id}qos.*`.

Therefore, [topic authorisation](./access-control#topic-authorisation) should be used in combination with [permissions](./access-control#authorisation) on exchanges and queues.

## Plugin Configuration {#config}

Here is a sample [configuration](./configure#config-file) that demonstrates a number of MQTT plugin settings:

```ini
mqtt.listeners.tcp.default = 1883
## Default MQTT with TLS port is 8883
# mqtt.listeners.ssl.default = 8883

# anonymous connections, if allowed, will use the default
# credentials specified here
mqtt.allow_anonymous  = true

mqtt.vhost            = /
mqtt.exchange         = amq.topic
mqtt.prefetch         = 10
# 24 hours by default
mqtt.max_session_expiry_interval_seconds = 86400
```

### Connection Limit {#connection-limit}

Set `mqtt.max_connections` to limit concurrent MQTT connections per node.
The default is `infinity` (no limit).

### Subscription Limits {#subscription-limits}

A topic filter can have at most 32 topic levels by default, and can be at most 255 bytes long.
With [Sparkplug support](#sparkplug-support) enabled, Sparkplug topic filters can be at most 253 bytes long.
A topic filter above either limit fails with reason code `0x8F` (Topic Filter invalid) in MQTT 5.0 and `0x80` (Failure) in MQTT 3.1 and 3.1.1.
The connection stays open.

`mqtt.max_subscriptions_per_session` limits the number of subscriptions of a session. It is not set by default.
A SUBSCRIBE for another topic filter fails with reason code `0x97` (Quota exceeded) in MQTT 5.0 and `0x80` (Failure) in MQTT 3.1 and 3.1.1.
The connection stays open.

A SUBSCRIBE or UNSUBSCRIBE packet can contain at most 512 topic filters by default.
The connection of a client that sends more is closed.

```ini
mqtt.max_topic_filter_levels = 32
# not set by default
mqtt.max_subscriptions_per_session = 1000
mqtt.max_topic_filters_per_packet = 512
```

### TCP Listeners {#tcp-listeners}

When no configuration is specified the MQTT plugin will listen on
all interfaces on port 1883 and have a default user login/passcode
of `guest`/`guest`.

To change the listener port, edit your
[Configuration file](./configure#configuration-files),
to contain a `tcp_listeners` variable for the `rabbitmq_mqtt` application.

For example, a minimalistic configuration file which changes the listener
port to 12345 would look like:

```ini
mqtt.listeners.tcp.1 = 12345
```

while one which changes the listener to listen only on localhost (for
both IPv4 and IPv6) would look like:

```ini
mqtt.listeners.tcp.1 = 127.0.0.1:1883
mqtt.listeners.tcp.2 = ::1:1883
```

### TCP Listener Options {#listener-opts}

The plugin supports TCP listener option configuration.

The settings use a common prefix, `mqtt.tcp_listen_options`, and control
things such as TCP buffer sizes, inbound TCP connection queue length, whether [TCP keepalives](./heartbeats#tcp-keepalives)
are enabled and so on. See the [Networking guide](./networking) for details.

```ini
mqtt.listeners.tcp.1 = 127.0.0.1:1883
mqtt.listeners.tcp.2 = ::1:1883

mqtt.tcp_listen_options.backlog = 4096
mqtt.tcp_listen_options.buffer  = 131072
mqtt.tcp_listen_options.recbuf  = 131072
mqtt.tcp_listen_options.sndbuf  = 131072

mqtt.tcp_listen_options.keepalive = true
mqtt.tcp_listen_options.nodelay   = true

mqtt.tcp_listen_options.exit_on_close = true
mqtt.tcp_listen_options.send_timeout  = 120
```

### TLS Support {#tls}

To use TLS for MQTT connections, [TLS must be configured](./ssl) in the broker. To enable
TLS-enabled MQTT connections, add a TLS listener for MQTT using the `mqtt.listeners.ssl.*` configuration keys.

The plugin will use core RabbitMQ server
certificates and key (just like AMQP 0-9-1 and AMQP 1.0 listeners do):

```ini
ssl_options.cacertfile = /path/to/ca_certificate.pem
ssl_options.certfile   = /path/to/server_certificate.pem
ssl_options.keyfile    = /path/to/server_key.pem
ssl_options.verify     = verify_peer
ssl_options.fail_if_no_peer_cert  = true

# default TLS-enabled port for MQTT connections
mqtt.listeners.ssl.default = 8883
mqtt.listeners.tcp.default = 1883
```

Note that RabbitMQ rejects SSLv3 connections by default because that protocol
is known to be compromised.

See the [TLS configuration guide](./ssl) for details.

### Virtual Hosts {#virtual-hosts}

RabbitMQ is a multi-tenant system at the core and every connection belongs
to a virtual host. Some messaging protocols have the concept of vhosts,
others don't. MQTT falls into the latter category. Therefore the MQTT plugin
needs to provide a way to map connections to vhosts.

The `vhost` option controls which RabbitMQ vhost the adapter connects to
by default. The `vhost`
configuration is only consulted if no vhost is provided during connection establishment.
There are several (optional) ways to specify the vhost the client will
connect to.

#### Port to Virtual Host Mapping

First way is mapping MQTT plugin (TCP or TLS) listener ports to vhosts. The mapping
is specified thanks to the `mqtt_port_to_vhost_mapping` [global runtime parameter](./parameters).
Let's take the following plugin configuration:

```ini
mqtt.listeners.tcp.1 = 1883
mqtt.listeners.tcp.2 = 1884

mqtt.listeners.ssl.1 = 8883
mqtt.listeners.ssl.2 = 8884

# (other TLS settings are omitted for brevity)

mqtt.vhost            = /
```

Note the plugin listens on ports 1883, 1884, 8883, and 8884. Imagine you
want clients connecting to ports 1883 and 8883 to connect to the `vhost1` virtual
host, and clients connecting to ports 1884 and 8884 to connect to the `vhost2`
virtual host. A port-to-vhost mapping can be created by setting the
`mqtt_port_to_vhost_mapping` global parameter with `rabbitmqctl`:

<Tabs groupId="examples">
<TabItem value="bash" label="bash" default>
```bash
rabbitmqctl set_global_parameter mqtt_port_to_vhost_mapping \
    '{"1883":"vhost1", "8883":"vhost1", "1884":"vhost2", "8884":"vhost2"}'
```
</TabItem>
<TabItem value="PowerShell" label="PowerShell">
```PowerShell
rabbitmqctl.bat set_global_parameter mqtt_port_to_vhost_mapping ^
    "{""1883"":""vhost1"", ""8883"":""vhost1"", ""1884"":""vhost2"", ""8884"":""vhost2""}"
```
</TabItem>
<TabItem value="HTTP API" label="HTTP API">
```ini
PUT /api/global-parameters/mqtt_port_to_vhost_mapping
# => {"value": {"1883":"vhost1", "8883":"vhost1", "1884":"vhost2", "8884":"vhost2"}}
```
</TabItem>
</Tabs>

If there's no mapping for a given port (because the port cannot be found in
the `mqtt_port_to_vhost_mapping` global parameter JSON document or if the global parameter
isn't set at all), the plugin will try to extract the virtual host from the username
(see below) and will ultimately use the `vhost` plugin config option.

The broker queries the `mqtt_port_to_vhost_mapping` global parameter value at connection time.
If the value changes, connected clients are not notified or disconnected. They need
to reconnect to switch to a new virtual host.

#### Virtual Host as Part of Username

Another and more specific way to specify a vhost while connecting is to prepend the vhost
to the username and to separate with a colon.

For example, connecting with

```ini
/:guest
```

is equivalent to the default vhost and username, while

```
mqtt-vhost:mqtt-username
```

means connecting to the vhost `mqtt-vhost` with username `mqtt-username`.

Specifying the virtual host in the username takes precedence over the port-to-vhost
mapping specified with the `mqtt_port_to_vhost_mapping` global parameter.


### Authentication with TLS/x509 client certificates {#tls-certificate-authentication}

The plugin can authenticate TLS-enabled connections by extracting
a name from the client's TLS (x509) certificate, without using a password.

For safety the server must be [configured with the TLS options](#tls)
`fail_if_no_peer_cert` set to `true` and `verify` set to `verify_peer`, to
force all TLS clients to have a verifiable client certificate.

To switch this feature on, set `ssl_cert_login` to `true` for the
`rabbitmq_mqtt` application. For example:

```ini
mqtt.ssl_cert_login = true
```

By default this will set the username to an RFC4514-ish string form of
the certificate's subject's Distinguished Name, similar to that
produced by OpenSSL's "-nameopt RFC2253" option.

To use the Common Name instead, add:

```ini
ssl_cert_login_from = common_name
```

to your configuration.

Note that:

* The authenticated user must exist in the configured authentication / authorisation backend(s).
* Clients **must not** supply username and password.

You can optionally specify a virtual host for a client certificate by using the `mqtt_default_vhosts`
[global runtime parameter](./parameters). The value of this global parameter must contain a JSON document that
maps certificates' subject's Distinguished Name to their target virtual host. Let's see how to
map 2 certificates, `O=client,CN=guest` and `O=client,CN=rabbit`, to the `vhost1` and `vhost2`
virtual hosts, respectively.

Global parameters can be set up with using the following methods:

<Tabs groupId="examples">
<TabItem value="bash" label="bash" default>
```bash
rabbitmqctl set_global_parameter mqtt_default_vhosts \
    '{"O=client,CN=guest": "vhost1", "O=client,CN=rabbit": "vhost2"}'
```
</TabItem>
<TabItem value="PowerShell" label="PowerShell">
```PowerShell
rabbitmqctl set_global_parameter mqtt_default_vhosts ^
    "{""O=client,CN=guest"": ""vhost1"", ""O=client,CN=rabbit"": ""vhost2""}"
```
</TabItem>
<TabItem value="HTTP API" label="HTTP API">
```bash
PUT /api/global-parameters/mqtt_default_vhosts
# => {"value": {"O=client,CN=guest": "vhost1", "O=client,CN=rabbit": "vhost2"}}
```
</TabItem>
</Tabs>


Note that:

* If the virtual host for a certificate cannot be found (because the certificate
subject's DN cannot be found in the `mqtt_default_vhosts` global parameter JSON
document or if the global parameter isn't set at all), the virtual host specified
by the `vhost` plugin config option will be used.
* The broker queries the `mqtt_default_vhosts` global parameter value at connection time.
If the value changes, connected clients are not notified or disconnected. They need
to reconnect to switch to a new virtual host.
* The certificate-to-vhost mapping with the `mqtt_default_vhosts` global parameter
is considered more specific than the port-to-vhost mapping with the `mqtt_port_to_vhost_mapping`
global parameter and so takes precedence over it.

#### Usage of client_id Extraction from Client Certificates for Authentication

Nodes can be configured to verify that the `client_id` set on the MQTT connection matches the `client_id` found in the client's certificate.

If they match, RabbitMQ proceeds with the user's authentication by passing the user's identity along with the `client_id` to the configured authentication backend(s).
Some authentication backends, like the `rabbitmq_auth_backend_http`, may use `client_id` credential in addition to `username` to make authentication and/or authorization decisions.
If the `client_id`(s) did not match, RabbitMQ closes the connection with the reason code `2`, meaning, "the client identifier is not allowed by the server".

In order to do so, RabbitMQ must first be instructed how to fetch the `client_id` from the certificate. This is done with the `mqtt.ssl_cert_client_id_from` configuration key.
The acceptable values are:

 * `distinguished_name`: this is the DN, or [distinguished name](https://en.wikipedia.org/wiki/X.509), of the certificate
 * `subject_alternative_name`: the Subject Alternative Name or SAN, which comes from a certificate's extensions section
    Because different ypes of Subject Alternative Names exist, the type may need to be specified as well

If `mqtt.ssl_cert_client_id_from` is set to `subject_alternative_name`, the type of alternative name can be configured using `mqtt.ssl_cert_login_san_type`. The default type, used if the setting
is omitted, is `dns`. The acceptable values are:

 * `dns`
 * `ip`
 * `email`
 * `uri`
 * `other_name`

A certificate can contain multiple SAN fields of the same type, for example, two alternative DNS names. If this is the case, use the `mqtt.ssl_cert_login_san_index` configuration key
to specify the index to be used. By default, RabbitMQ will pick the first value, that is, the default value of `mqtt.ssl_cert_login_san_index` is `0`.

Below an example where the username is extracted from the certificate's distinguished name and the `client_id` is extracted from
the first SAN (Subject Alternative Name) of type `uri`:

```ini
ssl_cert_login_from = distinguished_name
mqtt.ssl_cert_client_id_from = subject_alternative_name
mqtt.ssl_cert_login_san_type = uri
```

### [Flow Control](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901251) {#flow}

The `prefetch` option controls the maximum number of unacknowledged PUBLISH packets with QoS=1 that will be delivered.
This option is interpreted in the same way as [consumer prefetch](./consumer-prefetch).

An MQTT 5.0 client can define a lower number by setting [Receive Maximum](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901049) in the `CONNECT` packet.

### Handling Unauthorized Operations {#unauthorized-operations}

The MQTT 5.0 specification is not definitive about what should happen when a client attempts an operation it is not authorized to perform (for example, subscribing to a topic it has no permissions for).

The `mqtt.disconnect_on_unauthorized` configuration key controls this behavior:

```ini
## When true (default), the connection is closed on unauthorized operations.
## When false, the connection is maintained and the server responds with
## appropriate reason codes (e.g. Not Authorized in the SUBACK or PUBACK frame).
# mqtt.disconnect_on_unauthorized = true
```

The default value is `true`, reflecting the behavior the MQTT plugin has had since its inception.


## Custom Exchanges {#custom-exchanges}

The `exchange` option determines which exchange messages from MQTT clients are published to.
The exchange must be created before clients publish any messages. The exchange is expected to be a [topic exchange](/tutorials/amqp-concepts#exchange-topic).

The default topic exchange `amq.topic` is pre-declared: It therefore exists when RabbitMQ is started.


## Retained Messages and Stores {#retained}

The plugin supports retained messages with the limitations described in this section.
The message store implementation is pluggable and the plugin ships with two implementation out of the box:

 * [ETS](https://www.erlang.org/doc/man/ets.html)-based (in memory), implemented in module <code>rabbit_mqtt_retained_msg_store_ets</code>
 * [DETS](https://www.erlang.org/doc/man/dets.html)-based (on disk), implemented in module <code>rabbit_mqtt_retained_msg_store_dets</code>

Both implementations have limitations and trade-offs.
With the first one, the maximum number of messages that can be retained is limited by RAM.
With the second one, there is a limit of 2 GB per vhost. Both are **node-local**:
Retained messages are neither replicated to nor queried from remote cluster nodes.

An example that works is the following: An MQTT Client publishes a retained message to node A with topic `topic/1`.
Thereafter another client subscribes with topic filter `topic/1` on node A.
The new subscriber will receive the retained message.

However, if a client publishes a retained message on node A and another client subsequently subscribes on node B,
that subscribing client will not receive any retained message stored on node A.

Furthermore, if the topic filter contains wildcards (the [multi-level wildcard character](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901244) “#” or the [single-level wildcard character](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901245) “+”), no retained messages are sent.

To configure the store, use the <code>mqtt.retained_message_store</code> configuration key:

```ini
## use DETS (disk-based) store for retained messages
mqtt.retained_message_store = rabbit_mqtt_retained_msg_store_dets
## only used by DETS store (in milliseconds)
mqtt.retained_message_store_dets_sync_interval = 2000
```

The value must be a module that implements the store:

 * <code>rabbit_mqtt_retained_msg_store_ets</code> for RAM-based
 * <code>rabbit_mqtt_retained_msg_store_dets</code> for disk-based (This is the default value.)

These implementations are suitable for development but sometimes won't be for production needs.
The MQTT specification does not define consistency or replication requirements for retained
message stores, therefore RabbitMQ allows for custom ones to meet the consistency and
availability needs of a particular environment. For example, stores based on [Riak](http://basho.com/riak/)
and [Cassandra](http://cassandra.apache.org/) would be suitable for most production environments as
those data stores provide [tunable consistency](https://github.com/basho/basho_docs/blob/master/content/riak/kv/2.2.3/using/reference/strong-consistency.md).

Message stores must implement the <code>rabbit_mqtt_retained_msg_store</code> behaviour.

## Metrics {#metrics}

### Prometheus

This plugin emits the Prometheus metrics listed in [Global Counters](https://github.com/rabbitmq/rabbitmq-server/blob/main/deps/rabbitmq_prometheus/metrics.md#global-counters).

The values for Prometheus label `protocol` are `mqtt310`, `mqtt311`, and `mqtt50` depending on whether the MQTT client uses MQTT 3.1, MQTT 3.1.1, or MQTT 5.0.

The values for Prometheus label `queue_type` are `rabbit_classic_queue`, `rabbit_quorum_queue`, and `rabbit_mqtt_qos0_queue` depending on the queue type the MQTT client consumes from.
(Note that MQTT clients never consume from [streams](./streams) directly although they can publish messages to streams.)

The following metrics, with label `queue_type="rabbit_mqtt_qos0_queue"`, are about the [registry](#qos0-registry):

* `rabbitmq_global_mqtt_qos0_subscriptions`: the number of subscriptions in the registry of the node
* `rabbitmq_global_mqtt_qos0_relay_messages_received_total`: messages that the relay processes of the node received from other nodes
* `rabbitmq_global_mqtt_qos0_relay_messages_dropped_total`: messages that overloaded relay processes dropped, with label `reason` set to `fair` or `hard_limit`

### RabbitMQ Management API

The Management API delivers metrics for MQTT Connections (e.g. network traffic from / to client) and for Classic Queues and Quorum Queues (e.g. how many messages they contain).
However, Management API metrics that are tied to AMQP 0.9.1 [channels](./channels), e.g message rates, are not available since 3.12.

The `GET /api/connections/{name}/mqtt` endpoint and the page of an MQTT connection in the management UI show the session of that connection,
including its subscriptions and the number of QoS 0 messages dropped for it.
This information is read from the connection when it's requested.

## Performance and Scalability Check List {#scalability}

MQTT is the standard protocol for the Internet of Things (IoT).
A common IoT workload is that many MQTT devices publish sensor data periodically to the MQTT broker.
There could be hundreds of thousands, sometimes even millions of IoT devices that connect to the MQTT broker.
The blog post [Native MQTT](/blog/2023/03/21/native-mqtt) demonstrates performance benchmarks of such workloads.

This section aims at providing a non-exhaustive checklist with tips and tricks to configure RabbitMQ as an efficient MQTT broker that supports many client connections:

1. Set `management_agent.disable_metrics_collector = true` to disable metrics collection in the [Management plugin](./management).
The RabbitMQ Management plugin has not been designed for excessive metrics collection.
In fact, metrics delivery via the management API is [deprecated](/blog/2021/08/21/4.0-deprecation-announcements#disable-metrics-delivery-via-the-management-api--ui). Instead, use a tool that has been designed for collecting and querying a huge number of metrics: Prometheus.
1. MQTT packets and subscriptions with QoS 0 provide much better performance than QoS 1.
Unlike AMQP 0.9.1 and AMQP 1.0, MQTT is not designed to maximise throughput: For example, there are no [multi-acks](./confirms#consumer-acks-multiple-parameter).
Every [PUBLISH](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901100) packet with QoS 1 needs to be acknowledged individually.
1. When connection rate (connections per second) is critical, such as during a reconnect storm, design applications to use **clean sessions with QoS 0 subscriptions** where possible.
   Use `CleanSession = 1` in MQTT 3.1 or 3.1.1, or a Session Expiry Interval of `0` (the default) in MQTT 5.0.
   Only QoS 0 subscriptions in sessions that expire on disconnect qualify for the [QoS 0 registry](#qos0-subscriptions).
   The registry keeps them in memory and speeds up resubscription by bypassing [Khepri](./metadata-store#khepri) writes for queue metadata and bindings.

   With a clean session, QoS 1 adds less than it seems: the session ends with the connection, so unacknowledged messages are lost when the connection drops.
   A backend application that needs to know whether a device carried out a command needs timeouts and retries anyway, and then QoS 0 is enough.
   The retries also cover QoS 0 messages that are dropped under [overload](#overload-protection).
   Two patterns work well:
   * [Request and response](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901253): the backend publishes a command with the MQTT 5.0 Response Topic and Correlation Data properties.
     The device carries out the command and publishes a reply with the same Correlation Data to the response topic.
     If no reply arrives within a timeout, the backend sends the command again, so commands should be idempotent or carry an ID that lets the device skip duplicates.
   * Desired and reported state: the backend stores the state it wants, for example `valve: open`, and publishes a short notification.
     The device applies that state and publishes the state it now has.
     A periodic check compares the two and notifies the device again if they differ, which also covers notifications sent while the device was disconnected.
1. Decrease TCP buffer sizes as described in section [TCP Listener Options](#listener-opts).
   This substantially reduces [memory usage](./memory-use) in environments with many concurrently connected clients.
1. Fewer topic levels (in an MQTT topic and MQTT topic filter) perform better than more topic levels.
For example, prefer to structure your topic as `city/name` instead of `continent/country/city/name`, if possible.
Each topic level of a topic filter can create its own entry in the routing tables of every node.
Therefore, subscriptions with fewer topic levels use less memory, and are created and deleted faster.
Also, routing messages with fewer topic levels is faster.
1. When connecting many clients, increase the maximum number of Erlang processes (e.g. `RABBITMQ_SERVER_ADDITIONAL_ERL_ARGS="+P 10000000`)
and the maximum number of open ports (e.g. `ERL_MAX_PORTS=10000000`).
1. In very large deployments, for example with millions of clients on nodes with 32 or more CPU cores, consider storing the message queues of Erlang processes off heap
   with the [`+hmqd` runtime flag](https://www.erlang.org/doc/apps/erts/erl_cmd.html#+hmqd), e.g. `RABBITMQ_SERVER_ADDITIONAL_ERL_ARGS="+P 10000000 +hmqd off_heap"`.
   During a reconnect storm, such as in a rolling upgrade, many connections send messages to the same few Erlang processes, for example to the one that tracks client IDs.
   With the default, `on_heap`, they all wait for the same lock, which can stall a node while its CPUs are mostly idle.

Consult the [Networking](./networking) and [Configuration](./configure) guides for more information.

## Proxy Protocol {#proxy-protocol}

The MQTT plugin supports the [proxy protocol](http://www.haproxy.org/download/3.1/doc/proxy-protocol.txt).
This feature is disabled by default, to enable it for MQTT clients:

```ini
mqtt.proxy_protocol = true
```

See the [Networking Guide](./networking#proxy-protocol) for more information
about the proxy protocol.

## Sparkplug Support {#sparkplug-support}

[Sparkplug](https://www.cirrus-link.com/mqtt-sparkplug-tahu/) is a specification
that provides guidance for the design of an MQTT system. In Sparkplug,
MQTT topics must start with `spAvM.N` or `spBvM.N`, where `M` and `N` are integers.
This unfortunately conflicts with the way the RabbitMQ MQTT plugin [translates MQTT
topics into AMQP 0.9.1 routing keys](#implementation).

To solve this, the `sparkplug` configuration entry can be set to `true`:

```ini
mqtt.sparkplug = true
```

When the Sparkplug support is enabled, the MQTT plugin will not translate the
`spAvM.N`/`spBvM.N` part of the names of topics.


## Limitations {#limitations}

The RabbitMQ MQTT plugin has currently the following limitations.

### QoS 2

[QoS 2: Exactly once delivery](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901237) is unsupported.

If an MQTT 3.1 or 3.1.1 client publishes a message with QoS 2, RabbitMQ will downgrade the QoS level to 1.
If an MQTT 5.0 client publishes a message with QoS 2, RabbitMQ will disconnect the client with reason code `155: QoS not supported`.

### Re-authentication

RabbitMQ does not support the MQTT 5.0 [AUTH](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901217) packet,
and therefore does not support [re-authentication](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901257).

While RabbitMQ supports OAuth 2.0 token renewal for AMQP 1.0, AMQP 0.9.1, and the RabbitMQ stream protocol, RabbitMQ does not support OAuth 2.0 token renewal for MQTT.
If a token expires, RabbitMQ will disconnect the MQTT client with reason code `160: Maximum connect time`.

### Shared Subscriptions
[Shared subscriptions](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901250) are unsupported.

### Overlapping Subscriptions

Overlapping subscriptions with different QoS levels can result in duplicate messages being delivered.
Applications need to account for this.
For example when the same MQTT client creates a QoS 0 subscription for topic filter `/sports/football/#` and a QoS 1 subscription for topic filter `/sports/#`, it will be delivered duplicate messages.

### Retained Message Stores

As described in [Retained Messages and Stores](#retained), retained messages are stored and queried only node local.
Furthermore, if the topic filter contains wildcards (the multi-level wildcard character “#” or the single-level wildcard character “+”), no retained messages are sent.

### Delayed and Retained Will Message
A [Will Message](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901040) that is both [delayed](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901062) and [retained](https://docs.oasis-open.org/mqtt/mqtt/v5.0/os/mqtt-v5.0-os.html#_Toc3901042) is not retained.
