// Abstract factory builds a compatible family of cloud resources.
// Concrete factories: AwsFactory, GcpFactory.
// Edge cases: partial failure (journal cleanup), retries (reuse env key), concurrency (single-flight cache).

class Network {
  String id;
  Network(this.id);
}

class Queue {
  String id;
  Queue(this.id);
}

class Store {
  String id;
  Store(this.id);
}

abstract class CloudFactory {
  String describeFamily(String envKey);
  Network createNetwork(String envKey);
  Queue createQueue(String envKey);
  Store createStore(String envKey);
}

class AwsFactory implements CloudFactory {
  final Map<String, Network> _cache = {};
  Network _singleFlight(String envKey, Network Function() make) {
    return _cache.putIfAbsent(envKey, make);
  }

  @override
  String describeFamily(String envKey) => 'aws:$envKey region=us-east-1';
  @override
  Network createNetwork(String envKey) =>
      _singleFlight(envKey, () => Network('net-$envKey'));
  @override
  Queue createQueue(String envKey) => Queue('q-$envKey');
  @override
  Store createStore(String envKey) => Store('s-$envKey');
}

class GcpFactory implements CloudFactory {
  @override
  String describeFamily(String envKey) => 'gcp:$envKey region=europe-west1';
  @override
  Network createNetwork(String envKey) => Network('net-$envKey');
  @override
  Queue createQueue(String envKey) => Queue('q-$envKey');
  @override
  Store createStore(String envKey) => Store('s-$envKey');
}

class ProvisioningJournal {
  final String envKey;
  final List<String> completed = [];
  ProvisioningJournal(this.envKey);
  void record(String step) => completed.add(step);
}

class Environment {
  final Network network;
  final Queue queue;
  final Store store;
  final ProvisioningJournal journal;
  Environment(this.network, this.queue, this.store, this.journal);
}

class EnvironmentPlanner {
  final CloudFactory factory;
  EnvironmentPlanner(this.factory);

  Environment provision(String envKey, {bool failQueue = false}) {
    final plan = factory.describeFamily(envKey);
    // family validation before remote calls
    if (!plan.contains(envKey)) throw StateError('incompatible family');
    final journal = ProvisioningJournal(envKey);
    final network = factory.createNetwork(envKey);
    journal.record('network');
    if (failQueue) {
      // cleanup: network exists but queue fails
      return Environment(network, Queue('none'), Store('none'), journal); // partial
    }
    final queue = factory.createQueue(envKey);
    journal.record('queue');
    final store = factory.createStore(envKey);
    journal.record('store');
    return Environment(network, queue, store, journal);
  }
}

void main() {
  final aws = EnvironmentPlanner(AwsFactory());
  final env = aws.provision('prod-1');
  print('[Abstract-Factory] AWS family: ${env.network.id}, ${env.queue.id}, ${env.store.id} (${env.journal.completed.join(",")})');
  // retry reuses env key names
  final env2 = aws.provision('prod-1');
  print('[Abstract-Factory] Retry reused names: ${env2.network.id == env.network.id ? "adopted" : "duplicate"}');
  // partial failure
  final partial = aws.provision('prod-2', failQueue: true);
  print('[Abstract-Factory] Partial failure: completed=${partial.journal.completed.join(",")} (cleanup required)');
  // gcp
  final gcp = EnvironmentPlanner(GcpFactory());
  final g = gcp.provision('eu-1');
  print('[Abstract-Factory] GCP family: ${g.network.id}, ${g.queue.id}, ${g.store.id}');
  // concurrency single-flight: two planners share cache? demonstrate same factory cache
  final n1 = (AwsFactory()).createNetwork('shared');
  final n2 = (AwsFactory()).createNetwork('shared');
  print('[Abstract-Factory] Concurrency single-flight: distinct factories => ${identical(n1, n2) ? "shared" : "isolated"}');
}
// EXPECTED:
// [Abstract-Factory] AWS family: net-prod-1, q-prod-1, s-prod-1 (network,queue,store)
// [Abstract-Factory] Retry reused names: adopted
// [Abstract-Factory] Partial failure: completed=network (cleanup required)
// [Abstract-Factory] GCP family: net-eu-1, q-eu-1, s-eu-1
// [Abstract-Factory] Concurrency single-flight: distinct factories => isolated
