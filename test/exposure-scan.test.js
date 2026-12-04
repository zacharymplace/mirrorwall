const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");

const { createFixtureRepo, writeFile, runMirrorwall, isoDatePlusDays } = require("./helpers/repo");

// All listener output below is synthetic. Never paste a real machine's output here.
const LSOF = `COMMAND PID USER FD TYPE DEVICE SIZE/OFF NODE NAME
exampled 100 demo 7u IPv4 0x1 0t0 TCP *:7000 (LISTEN)
exampled 100 demo 8u IPv6 0x2 0t0 TCP *:7000 (LISTEN)
devsrv 101 demo 9u IPv4 0x3 0t0 TCP 127.0.0.1:3000 (LISTEN)
`;

const NETSTAT_NEW = `Active Internet connections (including servers)
Proto Recv-Q Send-Q  Local Address          Foreign Address        (state)          rxbytes      txbytes  rhiwat  shiwat          process:pid    state  options
tcp4       0      0  *.7000                 *.*                    LISTEN                 0            0  131072  131072         exampled:100    00100 00000006
tcp6       0      0  *.7000                 *.*                    LISTEN                 0            0  131072  131072         exampled:100    00100 00000006
tcp4       0      0  127.0.0.1.3000         *.*                    LISTEN                 0            0  131072  131072           devsrv:101    00100 00000006
tcp4       0      0  *.22                   *.*                    LISTEN                 0            0  131072  131072          launchd:1      00180 00000006
tcp46      0      0  *.5555                 *.*                    LISTEN                 0            0  131072  131072 Example Helper D:200    00180 00000006
tcp6       0      0  ::1.8021               *.*                    LISTEN                 0            0  131072  131072          launchd:1      00180 00000006
tcp4       0      0  192.0.2.10.443         192.0.2.20.50000       ESTABLISHED            0            0  131072  131072           devsrv:101    00100 00000006
`;

const NETSTAT_OLD = `Active Internet connections (including servers)
Proto Recv-Q Send-Q  Local Address          Foreign Address        (state)     rhiwat shiwat    pid   epid state  options
tcp4       0      0  *.22                   *.*                    LISTEN      131072 131072      1      0 00100 00000006
`;

const SS = `LISTEN 0 4096 0.0.0.0:22 0.0.0.0:*
LISTEN 0 4096 [::]:22 [::]:*
LISTEN 0 4096 127.0.0.53%lo:53 0.0.0.0:*
LISTEN 0 511 *:7000 *:* users:(("exampled",pid=100,fd=7))
`;

// Stand in for the system tools so results do not depend on the machine running the tests.
function fakeTools(cwd, outputs) {
  for (const name of ["uname", "lsof", "netstat", "ss", "ps"]) {
    const output = outputs[name];
    const body = output === undefined ? "exit 1" : `cat <<'OUT'\n${output.trimEnd()}\nOUT`;
    writeFile(cwd, `fakebin/${name}`, `#!/bin/sh\n${body}\n`);
    fs.chmodSync(path.join(cwd, "fakebin", name), 0o755);
  }
  const bin = path.join(cwd, "fakebin");
  return {
    PATH: `${bin}:${process.env.PATH}`,
    MIRRORWALL_SYSTEM_PATH: bin,
    MIRRORWALL_NETSTAT: "",
    GITHUB_ACTIONS: "",
    RUNNER_ENVIRONMENT: "",
  };
}

function scan(outputs, allowlist) {
  const cwd = createFixtureRepo();
  if (allowlist) writeFile(cwd, "inventory/allowed-listeners.yaml", allowlist);
  const payload = JSON.parse(runMirrorwall(cwd, ["exposure:json"], fakeTools(cwd, outputs)));
  fs.rmSync(cwd, { recursive: true, force: true });
  return payload;
}

const onPort = (payload, port) => payload.findings.filter((f) => f.port === port);

test("macOS scan adds listeners owned by other users without double-counting your own", () => {
  const payload = scan({ uname: "Darwin", lsof: LSOF, netstat: NETSTAT_NEW });

  assert.equal(payload.coverage.complete, true);
  assert.deepEqual(payload.coverage.sources, ["lsof", "netstat"]);
  assert.equal(onPort(payload, 7000).length, 2);
  assert.equal(onPort(payload, 3000).length, 1);
  assert.equal(onPort(payload, 443).length, 0);

  const [ssh] = onPort(payload, 22);
  assert.deepEqual([ssh.process, ssh.pid, ssh.bind, ssh.risk], ["launchd", "1", "wildcard", "HIGH"]);

  const [spaced] = onPort(payload, 5555);
  assert.deepEqual([spaced.process, spaced.pid, spaced.risk], ["Example Helper D", "200", "REVIEW"]);

  assert.equal(onPort(payload, 8021)[0].bind, "loopback");
});

test("older netstat layouts with a pid column resolve the process name", () => {
  const payload = scan({ uname: "Darwin", netstat: NETSTAT_OLD, ps: "/sbin/launchd" });

  const [ssh] = onPort(payload, 22);
  assert.deepEqual([ssh.process, ssh.pid], ["launchd", "1"]);
});

test("Linux scan uses ss so root-owned listeners appear even without a process name", () => {
  const payload = scan({ uname: "Linux", lsof: LSOF, ss: SS });

  assert.equal(payload.coverage.complete, true);
  assert.equal(onPort(payload, 22).length, 2);
  assert.equal(onPort(payload, 22)[0].process, "unknown");
  assert.equal(onPort(payload, 53)[0].bind, "loopback");
  assert.equal(onPort(payload, 7000).length, 2);
});

test("scan reports incomplete coverage when the system view is unavailable", () => {
  const payload = scan({ uname: "Darwin", lsof: LSOF });

  assert.equal(payload.coverage.complete, false);
  assert.match(payload.coverage.warnings.join(" "), /other users/);
  assert.equal(payload.summary.total, 3);
});

test("scan says so when no listener source works at all", () => {
  const payload = scan({ uname: "Darwin" });

  assert.equal(payload.coverage.complete, false);
  assert.match(payload.coverage.warnings.join(" "), /saw nothing/);
});

test("allowlist entries apply to listeners found only in the system view", () => {
  const payload = scan(
    { uname: "Darwin", netstat: NETSTAT_NEW },
    `allowed_listeners:
  - id: example-ssh
    process: launchd
    port: 22
    bind: wildcard
    risk_override: REVIEW
`
  );

  const [ssh] = onPort(payload, 22);
  assert.deepEqual([ssh.allowed, ssh.allowlist_id, ssh.risk], [true, "example-ssh", "REVIEW"]);
});

test("a listing passed down by the caller is used when netstat itself returns nothing", () => {
  const cwd = createFixtureRepo();
  const env = { ...fakeTools(cwd, { uname: "Darwin", netstat: "" }), MIRRORWALL_NETSTAT: NETSTAT_NEW };

  const payload = JSON.parse(runMirrorwall(cwd, ["exposure:json"], env));

  assert.equal(payload.coverage.complete, true);
  assert.equal(onPort(payload, 22).length, 1);
  fs.rmSync(cwd, { recursive: true, force: true });
});

const CI_ALLOWLIST = (expires) => `ci_allowed_listeners:
  - id: example-ci-ssh
    process: launchd
    port: 22
    bind: wildcard
    risk_override: REVIEW
    expires: "${expires}"
`;

function ciScan(runnerEnv, expires = isoDatePlusDays(90)) {
  const cwd = createFixtureRepo();
  writeFile(cwd, "inventory/allowed-listeners.ci.yaml", CI_ALLOWLIST(expires));
  const env = { ...fakeTools(cwd, { uname: "Darwin", netstat: NETSTAT_NEW }), ...runnerEnv };
  const exposure = JSON.parse(runMirrorwall(cwd, ["exposure:json"], env));
  const expiry = JSON.parse(runMirrorwall(cwd, ["allowlist:expired"], env));
  fs.rmSync(cwd, { recursive: true, force: true });
  return { ssh: onPort(exposure, 22)[0], expiry: expiry.summary };
}

const HOSTED = { GITHUB_ACTIONS: "true", RUNNER_ENVIRONMENT: "github-hosted" };

test("CI-only allowlist entries apply on a GitHub-hosted runner", () => {
  const { ssh, expiry } = ciScan(HOSTED);

  assert.deepEqual([ssh.allowed, ssh.allowlist_id, ssh.risk], [true, "example-ci-ssh", "REVIEW"]);
  assert.equal(expiry.total_allowlisted, 1);
});

test("CI-only allowlist entries are ignored on your own machine and on self-hosted runners", () => {
  for (const runnerEnv of [{}, { GITHUB_ACTIONS: "true", RUNNER_ENVIRONMENT: "self-hosted" }, { GITHUB_ACTIONS: "true" }]) {
    const { ssh, expiry } = ciScan(runnerEnv);

    assert.deepEqual([ssh.allowed, ssh.risk], [false, "HIGH"]);
    assert.equal(expiry.total_allowlisted, 0);
  }
});

test("expired CI-only entries are reported on the hosted runner", () => {
  assert.equal(ciScan(HOSTED, isoDatePlusDays(-1)).expiry.expired, 1);
});

const LOCAL_ALLOWLIST = (expires) => `allowed_listeners:
  - id: example-local-service
    process: exampled
    port: "*"
    bind: wildcard
    risk_override: REVIEW
    expires: "${expires}"
`;

function localScan(expires) {
  const cwd = createFixtureRepo();
  writeFile(cwd, "inventory/allowed-listeners.yaml", "allowed_listeners:\n");
  writeFile(cwd, ".mirrorwall.local/allowed-listeners.yaml", LOCAL_ALLOWLIST(expires));
  const env = fakeTools(cwd, { uname: "Darwin", netstat: NETSTAT_NEW });
  const exposure = JSON.parse(runMirrorwall(cwd, ["exposure:json"], env));
  const expiry = JSON.parse(runMirrorwall(cwd, ["allowlist:expired"], env));
  fs.rmSync(cwd, { recursive: true, force: true });
  return { listeners: onPort(exposure, 7000), expiry: expiry.summary };
}

test("local-only allowlist entries apply alongside the committed allowlist", () => {
  const { listeners, expiry } = localScan(isoDatePlusDays(90));

  assert.deepEqual(listeners.map((f) => f.allowlist_id), ["example-local-service", "example-local-service"]);
  assert.equal(expiry.total_allowlisted, 1);
});

test("expired local-only entries are reported", () => {
  assert.equal(localScan(isoDatePlusDays(-1)).expiry.expired, 1);
});

test("risk:explain groups listeners from either source by process, pid and port", () => {
  const cwd = createFixtureRepo();
  const env = fakeTools(cwd, { uname: "Darwin", lsof: LSOF, netstat: NETSTAT_NEW });

  const output = runMirrorwall(cwd, ["risk:explain"], env);

  assert.match(output, /launchd:1:22/);
  assert.match(output, /exampled:100:7000/);
  assert.doesNotMatch(output, /tcp4:0:/);
  fs.rmSync(cwd, { recursive: true, force: true });
});
