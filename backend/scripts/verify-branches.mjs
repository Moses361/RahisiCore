import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';

const BASE_URL = 'http://localhost:3000';

const email = process.env.RAHISI_EMAIL;
const password = process.env.RAHISI_PASSWORD;

if (!email || !password) {
  console.error('Missing RAHISI_EMAIL or RAHISI_PASSWORD.');
  process.exit(1);
}

let token;
let businessId;
let branchId;
let passed = 0;

async function request(method, path, body, expectedStatus) {
  const response = await fetch(`${BASE_URL}${path}`, {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    ...(body ? { body: JSON.stringify(body) } : {}),
  });

  let data;
  try {
    data = await response.json();
  } catch {
    data = null;
  }

  if (response.status !== expectedStatus) {
    throw new Error(
      `${method} ${path}: expected ${expectedStatus}, received ${response.status}.`
    );
  }

  return data;
}

async function test(name, callback) {
  try {
    await callback();
    passed++;
    console.log(`PASS  ${name}`);
  } catch (error) {
    console.error(`FAIL  ${name}: ${error.message}`);
    throw error;
  }
}

try {
  console.log('\n========== RAHISICORE BRANCH API TESTS ==========\n');

  await test('Authentication', async () => {
    const result = await request(
      'POST',
      '/auth/login',
      { email, password },
      201
    );

    assert.ok(result.accessToken, 'Access token missing.');
    token = result.accessToken;
  });

  const unique = randomUUID().slice(0, 8);
  const business = await request(
    'POST',
    '/businesses',
    {
      name: `Branch Test ${unique}`,
      slug: `branch-test-${unique}`,
      industry: 'GENERAL',
    },
    201
  );

  businessId = business.id;
  assert.ok(businessId, 'Business ID missing.');
  console.log('PASS  Dedicated test business created');
  passed++;

  const base = `/businesses/${businessId}/branches`;

  await test('Create branch', async () => {
    const result = await request(
      'POST',
      base,
      { name: 'Main Branch', code: 'MAIN' },
      201
    );

    assert.ok(result.id, 'Branch ID missing.');
    branchId = result.id;
  });

  await test('List branches', async () => {
    const result = await request('GET', base, undefined, 200);
    assert.ok(Array.isArray(result));
    assert.ok(result.some(branch => branch.id === branchId));
  });

  await test('Get branch by ID', async () => {
    const result = await request('GET', `${base}/${branchId}`, undefined, 200);
    assert.equal(result.id, branchId);
  });

  await test('Update branch', async () => {
    const result = await request(
      'PATCH',
      `${base}/${branchId}`,
      { name: 'Updated Main Branch', code: 'MAIN-UPDATED' },
      200
    );

    assert.equal(result.name, 'Updated Main Branch');
    assert.equal(result.code, 'MAIN-UPDATED');
  });

  await test('Reject duplicate branch code', async () => {
    await request(
      'POST',
      base,
      { name: 'Duplicate Branch', code: 'MAIN-UPDATED' },
      409
    );
  });

  await test('Deactivate branch', async () => {
    const result = await request(
      'PATCH',
      `${base}/${branchId}/status`,
      { isActive: false },
      200
    );

    assert.equal(result.isActive, false);
  });

  await test('Reactivate branch', async () => {
    const result = await request(
      'PATCH',
      `${base}/${branchId}/status`,
      { isActive: true },
      200
    );

    assert.equal(result.isActive, true);
  });

  console.log('\n========== RESULTS ==========');
  console.log(`Passed: ${passed}`);
  console.log('Failed: 0');
  console.log(`Test business ID: ${businessId}`);
  console.log(`Test branch ID: ${branchId}`);
  console.log('\nBranch API verification completed.');
} catch (error) {
  console.error('\nAPI verification stopped:', error.message);
  console.error(`Tests passed before failure: ${passed}`);
  process.exitCode = 1;
}
