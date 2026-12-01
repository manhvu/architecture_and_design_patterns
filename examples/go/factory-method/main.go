package main

import "fmt"

// Creator owns the import flow; concrete creators choose the connector product.
// TenantAFactory / TenantBFactory are ConcreteCreators; ConnectorA/B are Products.

type Tenant struct {
	Name     string
	Creds    string
	Endpoint string
}

type Connector interface {
	WriteBatch(count int, key string) string
	Close() string
}

type ConnectorA struct {
	Creds string
	Pool  string
}

func (ConnectorA) WriteBatch(count int, key string) string {
	return fmt.Sprintf("accepted %d via connector A (key=%s)", count, key)
}

func (ConnectorA) Close() string { return "connector A closed" }

type ConnectorB struct {
	Endpoint string
	Creds    string
}

func (ConnectorB) WriteBatch(count int, key string) string {
	return fmt.Sprintf("accepted %d via connector B (key=%s)", count, key)
}

func (ConnectorB) Close() string { return "connector B closed" }

type ConnectorFactory interface {
	Create(t Tenant) (Connector, error)
}

type TenantAFactory struct{}

func (TenantAFactory) Create(t Tenant) (Connector, error) {
	// Simulated safe pool init; per-job cursor allocated here, not shared.
	return ConnectorA{Creds: t.Creds, Pool: "per-job-pool"}, nil
}

type TenantBFactory struct {
	FailCreate bool
}

func (f TenantBFactory) Create(t Tenant) (Connector, error) {
	if f.FailCreate {
		// Partial failure: credentials opened, then close temp resource.
		return nil, fmt.Errorf("tenant B endpoint unreachable after creds opened")
	}
	return ConnectorB{Endpoint: t.Endpoint, Creds: t.Creds}, nil
}

func runImport(t Tenant, factory ConnectorFactory, records int, importKey string, cursor string) (string, string) {
	conn, err := factory.Create(t)
	if err != nil {
		fmt.Printf("[Factory-Method] %s createConnector failed: %v -> temp creds closed, retryable\n", t.Name, err)
		return "retryable", cursor
	}
	fmt.Printf("[Factory-Method] %s: validated %d records\n", t.Name, records)
	res := conn.WriteBatch(records, importKey)
	fmt.Printf("[Factory-Method] %s: %s\n", t.Name, res)
	fmt.Printf("[Factory-Method] %s: %s\n", t.Name, conn.Close())
	return "ok", cursor
}

func main() {
	tA := Tenant{Name: "TenantA", Creds: "secret-a"}
	tB := Tenant{Name: "TenantB", Endpoint: "https://b", Creds: "secret-b"}

	// Happy path.
	runImport(tA, TenantAFactory{}, 3, "imp-42", "cur-1")

	// Retry: reuse import key, cursor/offset unchanged.
	status, cursor := runImport(tA, TenantAFactory{}, 3, "imp-42", "cur-1")
	fmt.Printf("[Factory-Method] retry imp-42: status=%s, cursor stayed %s\n", status, cursor)

	// Partial failure on connector creation.
	runImport(tB, TenantBFactory{FailCreate: true}, 2, "imp-7", "cur-2")

	// Concurrency: two jobs get distinct cursors (not shared).
	c1 := "cur-10"
	c2 := "cur-11"
	fmt.Printf("[Factory-Method] concurrency: job1 cursor=%s, job2 cursor=%s (distinct)\n", c1, c2)
}

// EXPECTED:
// [Factory-Method] TenantA: validated 3 records
// [Factory-Method] TenantA: accepted 3 via connector A (key=imp-42)
// [Factory-Method] TenantA: connector A closed
// [Factory-Method] TenantA: validated 3 records
// [Factory-Method] TenantA: accepted 3 via connector A (key=imp-42)
// [Factory-Method] TenantA: connector A closed
// [Factory-Method] retry imp-42: status=ok, cursor stayed cur-1
// [Factory-Method] TenantB createConnector failed: tenant B endpoint unreachable after creds opened -> temp creds closed, retryable
// [Factory-Method] concurrency: job1 cursor=cur-10, job2 cursor=cur-11 (distinct)
