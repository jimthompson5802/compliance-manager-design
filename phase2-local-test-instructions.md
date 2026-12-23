# Run the Phase 2 CALM Hub compliance demo locally

Run `setup-demo-hub` from the Phase 2 architecture-as-code worktree, then open Hub through a local browser proxy that supplies the demo writer identity. Use two terminals.

## 1. Install the dependencies

Start Docker Desktop. From the architecture-as-code repository root, make sure JDK 21 and the Node version pinned in `.nvmrc` are active.

```sh
nvm use
node --version
java -version
docker compose version
npm ci
```

If `nvm use` says the pinned version is missing, run `nvm install` first. Skip `npm ci` if this worktree already has its dependencies installed.

## 2. Start Hub and the compliance extension

In **Terminal 1**, from the architecture-as-code repository root:

```sh
npm run setup-demo-hub --workspace calm-hub-extensions/compliance
```

Wait for `Demo Hub ready at http://127.0.0.1:8080`, then leave the terminal running. The script starts MongoDB, builds the Hub UI and the compliance sidecar, starts Hub in `proxy-auth`, and loads the demo users, architectures, STRIDE assessments, requirement schemas, and reviewed rule set. A temporary `no-auth` startup during setup is expected.

The demo uses Hub port `8080` and sidecar port `8095` by default. To start with no saved reports, prefix the command with `COMPLIANCE_HUB_DATABASE=calmComplianceDemoFresh`, using a database name you have not used before.

## 3. Give your browser the demo writer identity

In **Terminal 2**, run this loopback-only proxy. It forwards browser requests to Hub with the `Remote-User: compliance-writer` header.

```sh
node --input-type=module <<'NODE'
import http from 'node:http';

http.createServer((req, res) => {
  const upstream = http.request({
    hostname: '127.0.0.1',
    port: 8080,
    path: req.url,
    method: req.method,
    headers: { ...req.headers, 'remote-user': 'compliance-writer' },
  }, (hubResponse) => {
    res.writeHead(hubResponse.statusCode, hubResponse.headers);
    hubResponse.pipe(res);
  });

  upstream.on('error', () => res.writeHead(502).end('Cannot reach local CALM Hub'));
  req.pipe(upstream);
}).listen(8081, '127.0.0.1', () => {
  console.log('Open http://127.0.0.1:8081');
});
NODE
```

Leave it running and open **[http://127.0.0.1:8081](http://127.0.0.1:8081)** in your browser. If you set `COMPLIANCE_HUB_PORT` in step 2, use that same port in the proxy's `http.request` options.

## 4. Run the demo

1. Open **Submit Payment** in the `compliance-demo` namespace and select version **1.0.0** in the designer.
2. Open **Details & extensions → Compliance**. On a fresh database, the tab prompts you to run analysis. Open **Run compliance analysis** and click **Run analysis**.
3. Check the report for **six assessed threats**. Refresh the diagram and open **Threat findings** in the legend to see the amber findings. Run the analysis again to check that the findings do not duplicate.
4. Open **Record Audit Event 1.1.0** and run analysis there. Look for **Control declared** and the note that the analysis does not check configuration values.

If Hub or the extension fails to start, check `sandbox/compliance-demo-hub/proxy-auth.log` in the architecture-as-code worktree. If the page loads but the run form is missing, confirm you opened the browser proxy on `8081` and selected an exact architecture version.

## 5. Stop the demo

Press **Ctrl+C** in both terminals. Then stop MongoDB from the architecture-as-code repository root. This preserves the fixtures and saved reports for the next run.

```sh
docker compose -f calm-hub/local-dev/docker-compose.yml stop mongodb
```
