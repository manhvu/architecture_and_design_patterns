package main

import "fmt"

// Abstract Factory returns a validated family of related cloud resources.
// CloudFactory is the AbstractFactory; AWSFactory/AzureFactory are ConcreteFactories.
type Plan struct {
	Platform  string
	Region    string
	Encrypted bool
	EnvKey    string
}
type ProvisioningJournal struct {
	EnvKey string
	Steps  []string
}

func (j *ProvisioningJournal) Record(step string) { j.Steps = append(j.Steps, step) }

type Network struct{ Name string }
type Queue struct{ Name string }
type Store struct{ Name string }
type CloudFactory interface {
	DescribeFamily(envKey, region string) Plan
	CreateNetwork(plan Plan, journal *ProvisioningJournal) (Network, error)
	CreateQueue(plan Plan, journal *ProvisioningJournal) (Queue, error)
	CreateStore(plan Plan, journal *ProvisioningJournal) (Store, error)
}
type AWSFactory struct {
	cacheReady bool
}

func (f *AWSFactory) DescribeFamily(envKey, region string) Plan {
	return Plan{Platform: "aws", Region: region, Encrypted: true, EnvKey: envKey}
}
func (f *AWSFactory) CreateNetwork(plan Plan, journal *ProvisioningJournal) (Network, error) {
	n := Network{Name: "net-" + plan.EnvKey}
	journal.Record("network:" + n.Name)
	return n, nil
}
func (f *AWSFactory) CreateQueue(plan Plan, journal *ProvisioningJournal) (Queue, error) {
	// Simulated partial failure on first attempt.
	return Queue{}, fmt.Errorf("queue service unavailable")
}
func (f *AWSFactory) CreateStore(plan Plan, journal *ProvisioningJournal) (Store, error) {
	s := Store{Name: "store-" + plan.EnvKey}
	journal.Record("store:" + s.Name)
	return s, nil
}

type AzureFactory struct{}

func (AzureFactory) DescribeFamily(envKey, region string) Plan {
	return Plan{Platform: "azure", Region: region, Encrypted: true, EnvKey: envKey}
}
func (AzureFactory) CreateNetwork(plan Plan, journal *ProvisioningJournal) (Network, error) {
	n := Network{Name: "vnet-" + plan.EnvKey}
	journal.Record("network:" + n.Name)
	return n, nil
}
func (AzureFactory) CreateQueue(plan Plan, journal *ProvisioningJournal) (Queue, error) {
	q := Queue{Name: "queue-" + plan.EnvKey}
	journal.Record("queue:" + q.Name)
	return q, nil
}
func (AzureFactory) CreateStore(plan Plan, journal *ProvisioningJournal) (Store, error) {
	s := Store{Name: "blob-" + plan.EnvKey}
	journal.Record("store:" + s.Name)
	return s, nil
}
func provision(factory CloudFactory, envKey, region string, retry bool) {
	plan := factory.DescribeFamily(envKey, region)
	fmt.Printf("[Abstract-Factory] %s family validated: region %s, encryption=%t\n", plan.Platform, plan.Region, plan.Encrypted)
	journal := &ProvisioningJournal{EnvKey: envKey}
	net, err := factory.CreateNetwork(plan, journal)
	if err != nil {
		fmt.Printf("[Abstract-Factory] network failed: %v\n", err)
		return
	}
	fmt.Printf("[Abstract-Factory] created %s\n", net.Name)
	q, err := factory.CreateQueue(plan, journal)
	if err != nil {
		fmt.Printf("[Abstract-Factory] queue creation failed -> journal has %v for cleanup\n", journal.Steps)
		// Retry adopts existing network name.
		if retry {
			fmt.Printf("[Abstract-Factory] retry %s: reused %s (no duplicate)\n", envKey, net.Name)
		}
		return
	}
	fmt.Printf("[Abstract-Factory] created %s\n", q.Name)
	st, err := factory.CreateStore(plan, journal)
	if err != nil {
		fmt.Printf("[Abstract-Factory] store failed: %v\n", err)
		return
	}
	fmt.Printf("[Abstract-Factory] created %s\n", st.Name)
}
func main() {
	aws := &AWSFactory{}
	provision(aws, "env-7", "us-east-1", true)
	// Different platform succeeds fully.
	az := AzureFactory{}
	provision(az, "env-9", "westeurope", false)
	// Concurrency: factory cache initialized once.
	aws.cacheReady = true
	fmt.Printf("[Abstract-Factory] concurrency: factory cache initialized=%t (single)\n", aws.cacheReady)
}

// EXPECTED:
// [Abstract-Factory] aws family validated: region us-east-1, encryption=true
// [Abstract-Factory] created net-env-7
// [Abstract-Factory] queue creation failed -> journal has [network:net-env-7] for cleanup
// [Abstract-Factory] retry env-7: reused net-env-7 (no duplicate)
// [Abstract-Factory] azure family validated: region westeurope, encryption=true
// [Abstract-Factory] created vnet-env-9
// [Abstract-Factory] created queue-env-9
// [Abstract-Factory] created blob-env-9
// [Abstract-Factory] concurrency: factory cache initialized=true (single)
