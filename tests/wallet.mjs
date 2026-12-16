// Exercise the real GML snapshot and receipt functions with recorded draw and
// transport calls. Native layout and palette checks live in tests/gallery.sh.
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { source } from './gml.mjs';

const scripts = [
  source('multiplayer_client', ['wallet_sync']),
  source('head_up_display', ['coin_change', 'coin_hud']),
  source('satchel_and_wallet', ['wallet', 'use_label']),
];

function wallet() {
  const requests = [],
    sounds = [],
    labels = [];
  const text = (_x, _y, label) => labels.push(label);
  const client = {
    snap: undefined,
    panel: '',
    clock_s: 1,
    is_undefined: (value) => value === undefined,
    variable_struct_exists: Object.hasOwn,
    nh_send: (message) => requests.push(message.t),
    harbor_score: (event) => sounds.push(event),
    nh_card() {},
    nh_stamp() {},
    nh_inlay() {},
    nh_box() {},
    nh_text: text,
    nh_center: text,
    nh_item_stamp: String,
    nh_len: (s) => s.length * 6,
    HarborStamp: { Coin: 1 },
    yellow: 1,
    rose: 2,
    cream: 3,
    sea: 4,
    muted: 5,
    ink: 6,
    slate: 7,
    floor: Math.floor,
    min: Math.min,
    string: String,
    array_length: (list) => list.length,
  };
  for (const script of scripts) script.runInNewContext(client);
  function snapshot(coins) {
    const next = { coins, findPrice: 5 };
    client.nh_wallet_sync(next);
    client.snap = next;
    labels.length = 0;
  }
  return { client, requests, sounds, labels, snapshot };
}

test('coin HUD shows confirmed changes once and expires without restarting on fresh snapshots', () => {
  const { client, requests, sounds, labels, snapshot } = wallet();
  snapshot(15);
  client.nh_coin_hud();
  assert.deepEqual(labels, ['15']);
  snapshot(11);
  client.nh_coin_hud();
  assert.deepEqual(labels, ['11', '-4']);
  assert.deepEqual(sounds, []);
  snapshot(16);
  client.clock_s += 1;
  snapshot(16);
  client.nh_coin_hud();
  assert.deepEqual(labels, ['16', '+5']);
  client.clock_s += 1;
  snapshot(16);
  client.nh_coin_hud();
  assert.deepEqual(labels, ['16']);
  assert.deepEqual(sounds, ['coin']);
  assert.deepEqual(requests, []);
});

test('wallet refreshes only on changes while open and drops receipts when closed', () => {
  const { client, requests, labels, snapshot } = wallet();
  snapshot(15);
  client.panel = 'wallet';
  client.nh_wallet();
  assert.ok(labels.includes('Checking receipts...'));
  client.snap.receipts = [];
  snapshot(15);
  client.nh_wallet();
  assert.ok(labels.includes('No purchases or rewards yet'));
  snapshot(11);
  client.snap.receipts = [{ label: 'Miso bowl', delta: -4, balance: 11 }];
  snapshot(11);
  client.nh_wallet();
  assert.ok(labels.includes('Miso bowl') && labels.includes('-4') && labels.includes('11'));
  assert.deepEqual(requests, ['wallet']);
  client.panel = 'bag';
  snapshot(11);
  assert.equal('receipts' in client.snap, false);
  client.snap.findPrice = 7;
  assert.equal(client.nh_use_label('Rail pin'), 'Sell for 7 coins');
  delete client.snap.findPrice;
  assert.equal(client.nh_use_label('Rail pin'), 'Sell at a counter');
});
