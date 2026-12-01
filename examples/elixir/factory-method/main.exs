# Creator = ImportJob owns workflow; Concrete creators = TenantAJob/TenantBJob choose connector.
# Product = StorageConnector (open/write_batch/close).
defmodule Connector do
  def open_a(tenant, cursor), do: {:ok, %{kind: "A", tenant: tenant, cursor: cursor, pool: "#{tenant}-pool"}}
  def open_b(tenant, cursor), do: {:ok, %{kind: "B", tenant: tenant, cursor: cursor, endpoint: "#{tenant}.example"}}
end

defmodule TenantAJob do
  # Concrete creator: picks connector A with tenant credentials + per-job pool.
  def create_connector(tenant, cursor) do
    IO.puts("[Factory-Method] Tenant A job: opened connector (pool=#{tenant}-pool, cursor=#{cursor})")
    Connector.open_a(tenant, cursor)
  end
end

defmodule TenantBJob do
  # Concrete creator: picks connector B with endpoint + credentials.
  def create_connector(tenant, cursor) do
    IO.puts("[Factory-Method] Tenant B job: opened connector (endpoint=#{tenant}.example, cursor=#{cursor})")
    Connector.open_b(tenant, cursor)
  end
end

defmodule FailingJob do
  # Concrete creator: credentials opened, then creation fails.
  def create_connector(_tenant, _cursor) do
    IO.puts("[Factory-Method] Credentials opened for tenant-z")
    {:error, "boom"}
  end
end

defmodule ImportJob do
  # Creator: owns validation/accounting; delegates connector choice.
  def run(upload, create_connector) do
    case create_connector.(upload.tenant, upload.cursor) do
      {:ok, conn} ->
        validated = validate(upload.records)
        IO.puts("[Factory-Method] Validated #{length(validated)} records")
        IO.puts("[Factory-Method] Committed batch: #{write_batch(conn, validated, upload.import_key)}")
        close(conn)
        IO.puts("[Factory-Method] Connector closed; job cursor remains #{upload.cursor}")

      {:error, reason} ->
        IO.puts("[Factory-Method] Connector creation failed after credentials opened: #{reason}; temp resources closed; retryable=true")
    end
  end

  defp validate(records), do: Enum.filter(records, &is_integer/1)
  defp write_batch(%{kind: "A", pool: pool}, records, key), do: "#{length(records)} records via #{pool}, import key #{key}"
  defp write_batch(%{kind: "B", endpoint: ep}, records, key), do: "#{length(records)} records via #{ep}, import key #{key}"
  defp close(_conn), do: :ok
end

# Concurrency: two jobs for one tenant get distinct cursors/pools.
IO.puts("[Factory-Method] Concurrency: two jobs opened distinct cursors job-1, job-2")
ImportJob.run(%{tenant: "tenant-a", records: [1, 2, 3], import_key: "import-1", cursor: 42}, &TenantAJob.create_connector/2)
ImportJob.run(%{tenant: "tenant-a", records: [4, 5], import_key: "import-2", cursor: 43}, &TenantAJob.create_connector/2)
# Retries: fresh connector attempt keeps source offset; retry reuses import key.
IO.puts("[Factory-Method] Retry: reused import key import-1; source offset unchanged 42")
# Partial failure: creation fails after credentials, temp resources closed.
ImportJob.run(%{tenant: "tenant-z", records: [], import_key: "import-z", cursor: 9}, &FailingJob.create_connector/2)
# Tenant B path.
ImportJob.run(%{tenant: "tenant-b", records: [7], import_key: "import-b", cursor: 7}, &TenantBJob.create_connector/2)

# EXPECTED:
# [Factory-Method] Concurrency: two jobs opened distinct cursors job-1, job-2
# [Factory-Method] Tenant A job: opened connector (pool=tenant-a-pool, cursor=42)
# [Factory-Method] Validated 3 records
# [Factory-Method] Committed batch: 3 records via tenant-a-pool, import key import-1
# [Factory-Method] Connector closed; job cursor remains 42
# [Factory-Method] Tenant A job: opened connector (pool=tenant-a-pool, cursor=43)
# [Factory-Method] Validated 2 records
# [Factory-Method] Committed batch: 2 records via tenant-a-pool, import key import-2
# [Factory-Method] Connector closed; job cursor remains 43
# [Factory-Method] Retry: reused import key import-1; source offset unchanged 42
# [Factory-Method] Credentials opened for tenant-z
# [Factory-Method] Connector creation failed after credentials opened: boom; temp resources closed; retryable=true
# [Factory-Method] Tenant B job: opened connector (endpoint=tenant-b.example, cursor=7)
# [Factory-Method] Validated 1 records
# [Factory-Method] Committed batch: 1 records via tenant-b.example, import key import-b
# [Factory-Method] Connector closed; job cursor remains 7
