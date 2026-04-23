import http from 'k6/http';
import { check, sleep } from 'k6';

const BASE_URL = __ENV.BASE_URL || 'http://localhost:8080';
const WORKFLOW_COUNT = Number(__ENV.WORKFLOW_COUNT || 120);
const WAVES = Number(__ENV.WAVES || 3);
const PAUSE = Number(__ENV.PAUSE_BETWEEN_WAVES || 10);
const RUN_ID = __ENV.RUN_ID || `run-${Date.now()}`;

export const options = {
  scenarios: {
    fanin_waves: {
      executor: 'per-vu-iterations',
      vus: 1,
      iterations: WAVES,
      maxDuration: '30m',
    },
  },
  thresholds: {
    http_req_failed: ['rate<0.01'],
    checks: ['rate>0.99'],
  },
};

function makeRequest(i, wave) {
  const id = String(i).padStart(3, '0');
  return {
    method: 'POST',
    url: `${BASE_URL}/fanin${id}`,
    body: JSON.stringify({
      orderId: `${RUN_ID}-wave-${wave}-wf-${id}`,
      customerId: `customer-${id}`,
      amount: i,
      runId: RUN_ID,
      wave: wave,
      workflowId: `fanin${id}`
    }),
    params: {
      headers: { 'Content-Type': 'application/json' },
      timeout: '60s',
    },
  };
}

export default function () {
  const wave = __ITER + 1;
  const reqs = [];

  for (let i = 1; i <= WORKFLOW_COUNT; i++) {
    reqs.push(makeRequest(i, wave));
  }

  const responses = http.batch(reqs);

  for (const r of responses) {
    check(r, {
      'status is 2xx': (res) => res.status >= 200 && res.status < 300,
    });
  }

  if (wave < WAVES) {
    sleep(PAUSE);
  }
}
