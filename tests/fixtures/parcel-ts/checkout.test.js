import assert from "node:assert/strict";
import test from "node:test";
import { checkout } from "./checkout.ts";

test("free shipping threshold", () => {
  assert.equal(checkout(4999), 5499);
  assert.equal(checkout(5000), 5000);
  assert.equal(checkout(5001), 5001);
});
