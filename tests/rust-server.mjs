// Test-only adapter. All authority and persistence are in the Rust executable.
import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { createInterface } from 'node:readline';
export async function startServer({ db = ':memory:', port = 0, host = '127.0.0.1', calendarRate = 1 } = {}) {
  const child = spawn('server-rs/target/release/harbor-server', [], {
    env: { ...process.env, HOST: host, PORT: String(port), DB_PATH: db, CALENDAR_RATE: String(calendarRate) },
    stdio: ['ignore', 'pipe', 'inherit'],
  });
  const lines = createInterface({ input: child.stdout });
  const ready = await Promise.race([
    once(lines, 'line'),
    once(child, 'exit').then(() => {
      throw new Error('Rust authority exited before ready');
    }),
  ]);
  const actual = Number(ready[0].split(':').at(-1));
  if (!actual) throw new Error('Missing port');
  return {
    port: actual,
    async close() {
      if (child.exitCode == null && child.signalCode == null) {
        const done = once(child, 'exit');
        child.kill();
        await done;
      }
      lines.close();
    },
  };
}
