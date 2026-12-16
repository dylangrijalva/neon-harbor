// Execute the game's lobby, sign-in and profile code. Replace the native INI,
// browser and WebSocket boundary so credentials never leave this test.
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { source } from './gml.mjs';

const scripts = [
  source('discord_sign_in'),
  source('input_and_menus', ['menu', 'leave', 'lobby_options', 'lobby_choose']),
  source('multiplayer_client', ['save', 'message', 'toast', 'endpoint', 'switch_server']),
];

const guest = { username: 'Pip', token: '1'.repeat(64), look: Array(11).fill(1) };
const authorize = { t: 'discord_authorize', clientId: '123456789123456789', state: 'ac'.repeat(32) };
const signed = {
  t: 'discord_signed_in',
  token: '2'.repeat(64),
  name: 'Rio',
  look: [5, 4, 3, 2, 1, 0, 1, 2, 3, 4, 5],
};

function game(server = 'play.example.org:443') {
  const packets = [],
    opened = [],
    writes = [];
  const write = (section, key, value) => writes.push({ section, key, value });
  const client = {
    ...structuredClone(guest),
    server,
    test_mode: '',
    panel: 'lobby',
    clock_s: 1,
    joining: false,
    my_id: -1,
    room_code: 'public',
    voice_enabled: false,
    profile_file: 'fixture.ini',
    keys: [],
    mix_levels: [],
    quality: 2,
    favorite: 0,
    reduce_flash: true,
    zoom: 1,
    HarborStamp: {},
    vk_f2: 113,
    is_undefined: (value) => value === undefined,
    is_struct: (value) => !!value && typeof value === 'object' && !Array.isArray(value),
    is_string: (value) => typeof value === 'string',
    // GameMaker's is_numeric includes booleans, which are invalid sprite indices.
    is_numeric: (value) => typeof value === 'number' || typeof value === 'boolean',
    is_bool: (value) => typeof value === 'boolean',
    is_array: Array.isArray,
    array_length: (value) => value.length,
    array_copy_look: (value) => [...value],
    variable_struct_exists: Object.hasOwn,
    string_digits: (s) => s.replace(/\D/g, ''),
    string_copy: (s, index, count) => s.slice(index - 1, index - 1 + count),
    string_length: (s) => [...s].length,
    string_char_at: (s, index) => s[index - 1],
    string_pos: (part, s) => s.indexOf(part) + 1,
    string_split: (s, separator) => s.split(separator),
    string_replace_all: (s, from, to) => s.replaceAll(from, to),
    string_lower: (s) => s.toLowerCase(),
    string_trim: (s) => s.trim(),
    string: String,
    real: Number,
    floor: Math.floor,
    json_stringify: JSON.stringify,
    ini_open() {},
    ini_close() {},
    ini_write_real: write,
    ini_write_string: write,
    ini_read_string: (_section, _key, fallback) => fallback,
    harbor_score() {},
    nh_phone_reset() {},
    nh_voice_stop() {},
    nh_pressed: (key) => key === client.vk_f2 && !!client.clipboard,
    clipboard_get_text: () => client.clipboard,
    nh_connect: () => {
      client.connected = true;
      client.nh_discord_handshake();
    },
    nh_close: () => {
      client.connected = false;
    },
    nh_send: (packet) => packets.push(structuredClone(packet)),
    url_open: (url) => opened.push(new URL(url)),
  };
  for (const script of scripts) script.runInNewContext(client);
  client.nh_discord_init();
  function chooseDiscord() {
    const choices = client.nh_lobby_options();
    const index = choices.findIndex((entry) => entry.action === 'discord');
    assert.notEqual(index, -1);
    assert.equal(
      choices[index].label,
      client.nh_discord_active() ? 'Sign out of Discord' : 'Sign in with Discord',
    );
    client.nh_lobby_choose(index);
  }
  function advance(stage) {
    chooseDiscord();
    if (stage === 'connecting') return;
    client.nh_message(authorize);
    if (stage === 'browser') return;
    client.nh_message({ t: 'discord_ready' });
    if (stage === 'code') return;
    client.keyboard_string = '00123456';
    client.nh_discord_controls(true, false);
    if (stage === 'checking') return;
    client.nh_message(signed);
  }
  return { client, opened, packets, writes, chooseDiscord, advance };
}

function assertGuest(client) {
  assert.equal(client.panel, 'lobby');
  assert.equal(client.nh_discord_active(), false);
  assert.equal(client.username, guest.username);
  assert.equal(client.token, guest.token);
  assert.deepEqual(client.look, guest.look);
}

test('the lobby derives a minimal Discord authorization URL from a trusted transport', () => {
  for (const [server, origin] of [
    ['game.example.org:443', 'https://game.example.org'],
    ['127.0.0.1:8787', 'http://127.0.0.1:8787'],
    ['localhost:80', 'http://localhost'],
  ]) {
    const { client, packets, opened, chooseDiscord } = game(server);
    chooseDiscord();
    const redirect = origin + '/auth/discord/callback';
    assert.deepEqual(packets, [{ t: 'discord_start', v: 1, redirect }]);
    client.nh_message({ ...authorize, url: 'https://other.example/', scope: 'email' });
    assert.equal(opened.length, 1);
    const [url] = opened;
    assert.equal(url.origin + url.pathname, 'https://discord.com/oauth2/authorize');
    assert.equal(url.searchParams.size, 6);
    assert.deepEqual(Object.fromEntries(url.searchParams), {
      response_type: 'code',
      scope: 'identify',
      prompt: 'consent',
      client_id: authorize.clientId,
      state: authorize.state,
      redirect_uri: redirect,
    });
    assert.equal(url.hash, '');
  }
  const { client, packets, chooseDiscord } = game('game.example.org:8787');
  chooseDiscord();
  assertGuest(client);
  assert.deepEqual(packets, []);
  assert.equal(client.nh_switch_server('host/?scope=email:443'), false);
});

test('malformed, unsolicited or out-of-order replies never open a URL or authorize a traveler', () => {
  const unsolicited = game();
  unsolicited.client.nh_message(authorize);
  unsolicited.client.nh_message(signed);
  assertGuest(unsolicited.client);
  assert.deepEqual(unsolicited.opened, []);
  assert.deepEqual(unsolicited.writes, []);
  for (const packet of [
    null,
    {},
    { t: 42 },
    { t: 'error', text: {} },
    { t: 'discord_ready' },
    signed,
    { t: 'discord_authorize' },
    { ...authorize, clientId: 42 },
    { ...authorize, clientId: '0' },
    { ...authorize, clientId: '1&scope=email' },
    { ...authorize, clientId: '9'.repeat(21) },
    { ...authorize, state: 'bad' },
    { ...authorize, state: 'c'.repeat(62) + '&x' },
  ]) {
    const { client, opened, writes, chooseDiscord } = game();
    chooseDiscord();
    client.nh_message(packet);
    assertGuest(client);
    assert.equal(typeof client.notice, 'string');
    assert.deepEqual(opened, []);
    assert.deepEqual(writes, []);
  }
});

test('PIN entry keeps leading zeros, waits for eight digits and submits only once', () => {
  const { client, packets, advance } = game();
  advance('code');
  client.keyboard_string = '12';
  client.nh_discord_controls(true, false);
  assert.equal(packets.length, 1);
  client.clipboard = '00 12-34 56';
  client.nh_discord_controls(true, false);
  client.nh_discord_controls(true, false);
  assert.deepEqual(packets.slice(1), [{ t: 'discord_finish', pin: '00123456' }]);
  assert.equal(client.keyboard_string, '');
  assert.equal(client.discord_stage, 'checking');
});

test('invalid session, saved name and sprite indices are rejected before any save', () => {
  for (const fields of [
    { token: undefined },
    { token: 'z'.repeat(64) },
    { token: 1 },
    { name: {} },
    { name: 'a'.repeat(19) },
    { look: [] },
    { look: 'wrong' },
    ...[-1, 6, 0.5, '1', true, undefined].map((slot) => ({ look: [...signed.look.slice(0, 10), slot] })),
  ]) {
    const { client, advance, writes } = game();
    advance('checking');
    client.nh_message({ ...signed, ...fields });
    assertGuest(client);
    assert.deepEqual(writes, []);
  }
});

test('cancel, timeout, denial and a late success leave the guest untouched', () => {
  for (const stage of ['connecting', 'browser', 'code', 'checking']) {
    for (const action of ['cancel', 'timeout', 'deny', 'late']) {
      const { client, advance, writes } = game();
      advance(stage);
      assert.equal(client.discord_stage, stage);
      if (action === 'timeout' || action === 'late') client.clock_s = client.discord_deadline;
      if (action === 'deny') client.nh_message({ t: 'error', text: 'Denied' });
      else if (action === 'late') client.nh_message(signed);
      else client.nh_discord_controls(false, action === 'cancel');
      assertGuest(client);
      assert.equal(client.connected, false);
      assert.equal(client.keyboard_string, '');
      assert.deepEqual(writes, []);
    }
  }
});

test('Discord profiles never overwrite the guest INI, even after a welcome or settings change', () => {
  const { client, writes, advance } = game();
  advance('signed');
  assert.equal(client.token, signed.token);
  assert.equal(client.username, signed.name);
  assert.deepEqual(client.look, signed.look);
  client.nh_message({ t: 'welcome', id: 7, room: 'public', v: 1, token: signed.token });
  client.zoom = 2;
  client.nh_save();
  assert.deepEqual(
    writes.filter(({ section }) => section !== 'settings'),
    [
      { section: 'profile', key: 'name', value: guest.username },
      { section: 'session', key: client.server, value: guest.token },
      { section: 'profile', key: 'look', value: JSON.stringify(guest.look) },
    ],
  );
  assert.ok(writes.some(({ key, value }) => key === 'zoom' && value === 2));
  assert.ok(!JSON.stringify(writes).includes(signed.token));
  assert.equal(client.nh_switch_server('other.example.org:443'), true);
  assert.equal(client.token, '');
  assert.equal(client.username, guest.username);
  assert.equal(client.nh_discord_active(), false);
});

test('a first-time account retains the chosen look and rejects expired or mismatched sessions', () => {
  for (const reply of [
    { t: 'error', reason: 'discord_expired', text: 'Please sign in again.' },
    { t: 'welcome', id: 7, room: 'public', v: 1, token: '3'.repeat(64) },
  ]) {
    const { client, advance } = game();
    advance('checking');
    // The native JSON parser converts null to undefined.
    client.nh_message({ ...signed, name: undefined, look: undefined });
    assert.equal(client.nh_discord_active(), true);
    assert.equal(client.username, guest.username);
    assert.deepEqual(client.look, guest.look);
    client.joining = true;
    client.nh_message(reply);
    assertGuest(client);
    assert.equal(client.joining, false);
  }
});

test('sign-out revokes only the current token and always returns to the guest', () => {
  for (const response of ['confirmed', 'timeout', 'malformed']) {
    const { client, packets, advance, chooseDiscord } = game();
    advance('signed');
    chooseDiscord();
    assert.deepEqual(packets.at(-1), { t: 'discord_signout', v: 1, token: signed.token });
    if (response === 'timeout') {
      client.clock_s = client.discord_deadline;
      client.nh_discord_controls(false, false);
    } else client.nh_message({ t: response === 'confirmed' ? 'discord_signed_out' : 'unknown' });
    assertGuest(client);
    assert.equal(client.notice.includes('unavailable'), response !== 'confirmed');
  }
});
