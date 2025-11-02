// Simple test file for demonstration
console.log('Running tests...');

// Test 1: Basic assertion
const assert = (condition, message) => {
  if (!condition) {
    throw new Error(message || 'Assertion failed');
  }
  console.log('✓ Test passed:', message);
};

// Test application logic
try {
  assert(true, 'Basic assertion works');
  assert(1 + 1 === 2, 'Math operations work');
  assert(typeof require('./index.js') === 'object', 'App exports correctly');

  console.log('\n✓ All tests passed!');
  process.exit(0);
} catch (error) {
  console.error('\n✗ Test failed:', error.message);
  process.exit(1);
}
