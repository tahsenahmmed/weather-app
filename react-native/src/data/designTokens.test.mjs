import test from 'node:test';
import assert from 'node:assert/strict';
import { spacing, radii, typeScale, layout } from '../theme/designTokens.ts';

test('shared spacing scale is ordered and based on a four-point grid', () => {
  assert.deepEqual(Object.values(spacing), [4, 8, 12, 16, 20, 24]);
});

test('shared shape tokens define consistent opaque card radii', () => {
  assert.equal(radii.sm, 12);
  assert.equal(radii.md, 16);
  assert.equal(radii.lg, 20);
  assert.equal(radii.xl, 26);
});

test('type scale keeps display and body hierarchy distinct', () => {
  assert.ok(typeScale.display > typeScale.headline);
  assert.ok(typeScale.headline > typeScale.title);
  assert.ok(typeScale.title > typeScale.body);
  assert.ok(typeScale.body > typeScale.caption);
});

test('interactive controls use at least a 48dp minimum target', () => {
  assert.equal(layout.minimumTouchTarget, 48);
});
