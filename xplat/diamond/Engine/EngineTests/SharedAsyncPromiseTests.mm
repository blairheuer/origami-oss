/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#import <XCTest/XCTest.h>

#include <diamond/foundation/types.h>
#include "../Engine/promise/SharedAsyncPromise.h"
#include "../Engine/promise/SharedAsyncPromiseKey.h"
#include "../Engine/promise/SharedAsyncPromiseStore.h"

// Define a test promise and promise key that can be used in these tests.
namespace diamond::engine {
class TestSharedAsyncPromiseKey final : public SharedAsyncPromiseKey {
 public:
  TestSharedAsyncPromiseKey(const NSUInteger instanceID);
  ~TestSharedAsyncPromiseKey() override = default;

#pragma mark - SharedAsyncPromiseKey
  bool operator==(const SharedAsyncPromiseKey& other) const override;

 private:
  const NSUInteger identifier_;
};

TestSharedAsyncPromiseKey::TestSharedAsyncPromiseKey(
    const NSUInteger identifier)
    : identifier_(identifier) {}

bool TestSharedAsyncPromiseKey::operator==(
    const SharedAsyncPromiseKey& otherBase) const {
  const TestSharedAsyncPromiseKey* const other =
      dynamic_cast<const TestSharedAsyncPromiseKey*>(&otherBase);
  if (other == nullptr) {
    return false;
  }

  return identifier_ == other->identifier_;
}

class TestSharedAsyncPromise final : public SharedAsyncPromise {
 public:
  TestSharedAsyncPromise(
      const std::shared_ptr<const SharedAsyncPromiseKey>& key);
  ~TestSharedAsyncPromise() override = default;

  NSUInteger initializeCount(void) const;

  void testResolving(const SharedAsyncPromiseState& state);

#pragma mark - SharedAsyncPromise
  void initialize(void) override;

 private:
  NSUInteger initializeCount_ = 0;
};

TestSharedAsyncPromise::TestSharedAsyncPromise(
    const std::shared_ptr<const SharedAsyncPromiseKey>& key)
    : SharedAsyncPromise(key) {}

NSUInteger TestSharedAsyncPromise::initializeCount(void) const {
  return initializeCount_;
}

void TestSharedAsyncPromise::testResolving(
    const SharedAsyncPromiseState& state) {
  resolveWithState(state);
}

void TestSharedAsyncPromise::initialize(void) {
  initializeCount_++;
}
} // namespace diamond::engine

@interface SharedAsyncPromiseTests : XCTestCase
@end

using namespace diamond::engine;

@implementation SharedAsyncPromiseTests

// Convenience method to get the test promise from the store for the key.
static std::shared_ptr<TestSharedAsyncPromise> testPromiseForKey(
    const std::shared_ptr<SharedAsyncPromiseStore>& store,
    const std::shared_ptr<SharedAsyncPromiseKey>& key) {
  return std::dynamic_pointer_cast<TestSharedAsyncPromise>(store->promiseForKey(
      key, [](const std::shared_ptr<const SharedAsyncPromiseKey>& innerKey) {
        return std::make_shared<TestSharedAsyncPromise>(innerKey);
      }));
}

/// Requesting a promise with the same key should result in returning
/// the same promise when any of the promises are retained.
- (void)testSamePromise {
  const auto store = std::make_shared<SharedAsyncPromiseStore>();

  // Use the same key for all promises.
  const auto key = std::make_shared<TestSharedAsyncPromiseKey>(1);

  // Grab a promise for our key.
  const auto promise1 = testPromiseForKey(store, key);
  XCTAssertNotEqual(
      promise1, nullptr, @"Store failed to create a new promise.");
  XCTAssertEqual(
      promise1->state(),
      SharedAsyncPromiseState::PENDING,
      @"Promise should start as pending.");
  XCTAssertTrue(
      *(promise1->key()) == *(key),
      @"Returned promise should have the provided key.");
  XCTAssertEqual(
      promise1.use_count(),
      1,
      @"We should have the only strong reference to this promise.");
  XCTAssertEqual(
      promise1->initializeCount(),
      1,
      @"Promise should be initialized exactly once.");

  // Grab another promise for our key, should be the same promise.
  const auto promise2 = testPromiseForKey(store, key);
  XCTAssertNotEqual(
      promise2, nullptr, @"Store failed to return existing promise.");
  XCTAssertEqual(
      promise1.get(), promise2.get(), @"Our promises should be the same.");
  XCTAssertTrue(
      *(promise2->key()) == *(key),
      @"Returned promise should have the provided key.");
  XCTAssertEqual(
      promise2.use_count(),
      2,
      @"We should now have two strong reference to this promise.");
  XCTAssertEqual(
      promise2->initializeCount(),
      1,
      @"Promise should be initialized exactly once.");
}

/// Requesting a promise with a different key should result in returning
/// a different promise.
- (void)testDifferentPromise {
  const auto store = std::make_shared<SharedAsyncPromiseStore>();

  // Grab a promise for our key.
  const auto key1 = std::make_shared<TestSharedAsyncPromiseKey>(1);
  const auto promise1 = testPromiseForKey(store, key1);
  XCTAssertNotEqual(
      promise1, nullptr, @"Store failed to create a new promise.");
  XCTAssertEqual(
      promise1->state(),
      SharedAsyncPromiseState::PENDING,
      @"Promise should start as pending.");
  XCTAssertTrue(
      *(promise1->key()) == *(key1),
      @"Returned promise should have the provided key.");
  XCTAssertEqual(
      promise1.use_count(),
      1,
      @"We should have the only strong reference to this promise.");
  XCTAssertEqual(
      promise1->initializeCount(),
      1,
      @"Promise should be initialized exactly once.");

  // Grab another promise with another key, should be a different promise.
  const auto key2 = std::make_shared<TestSharedAsyncPromiseKey>(2);
  const auto promise2 = testPromiseForKey(store, key2);
  XCTAssertNotEqual(
      promise2, nullptr, @"Store failed to return existing promise.");
  XCTAssertEqual(
      promise2->state(),
      SharedAsyncPromiseState::PENDING,
      @"Promise should start as pending.");
  XCTAssertNotEqual(
      promise1.get(), promise2.get(), @"Our promises should be different.");
  XCTAssertTrue(
      *(promise2->key()) == *(key2),
      @"Returned promise should have the provided key.");
  XCTAssertEqual(
      promise2.use_count(),
      1,
      @"We should have the only strong reference to this promise.");
  XCTAssertEqual(
      promise1.use_count(),
      1,
      @"We should still have the only strong reference to the other promise.");
  XCTAssertEqual(
      promise2->initializeCount(),
      1,
      @"Promise should be initialized exactly once.");
}

/// Cancelling a promise should result in a new promise being returned
/// on subsequent requests for promises from the store.
- (void)testCancelPromise {
  const auto store = std::make_shared<SharedAsyncPromiseStore>();

  // Grab promises for our key.
  const auto key = std::make_shared<TestSharedAsyncPromiseKey>(1);
  const auto promise1 = testPromiseForKey(store, key);
  const auto promise2 = testPromiseForKey(store, key);

  // Cancel the first promise.
  promise1->cancel();
  XCTAssertEqual(
      promise1->state(),
      SharedAsyncPromiseState::CANCELLED,
      @"State should be cancelled after cancelling.");
  XCTAssertEqual(
      promise2->state(),
      SharedAsyncPromiseState::CANCELLED,
      @"State should be cancelled after cancelling.");

  // Grab a new promise with same key, should be different.
  const auto promise3 = testPromiseForKey(store, key);
  XCTAssertNotEqual(
      promise3, nullptr, @"Store failed to create a new promise after cancel.");
  XCTAssertEqual(
      promise3->state(),
      SharedAsyncPromiseState::PENDING,
      @"Promise should start as pending.");
  XCTAssertNotEqual(
      promise3.get(),
      promise1.get(),
      @"Should not be the same as the cancelled promise.");
  XCTAssertTrue(
      *(promise3->key()) == *(key),
      @"Returned promise should have the provided key.");
  XCTAssertEqual(
      promise3.use_count(),
      1,
      @"We should have the only strong reference to this promise.");
}

/// If nothing has a strong pointer to a promise, the store should not
/// return it for any subsequent calls for the same key, but instead
/// return a new promise. This is how promises are kept around until no
/// one else needs them but released when done.
- (void)testReleasePromise {
  const auto store = std::make_shared<SharedAsyncPromiseStore>();

  // Grab a promise and resolve it.
  const auto key = std::make_shared<TestSharedAsyncPromiseKey>(1);
  auto promise1 = testPromiseForKey(store, key);
  XCTAssertNotEqual(
      promise1, nullptr, @"Store failed to create a new promise.");
  promise1->testResolving(SharedAsyncPromiseState::COMPLETED);
  XCTAssertEqual(
      promise1->state(),
      SharedAsyncPromiseState::COMPLETED,
      @"State should be completed.");

  // Grab another promise and confirm it is the same one.
  auto promise2 = testPromiseForKey(store, key);
  XCTAssertNotEqual(
      promise2, nullptr, @"Store failed to return existing promise.");
  XCTAssertEqual(
      promise1.get(), promise2.get(), @"Our promises should be the same.");
  XCTAssertEqual(
      promise1->state(),
      SharedAsyncPromiseState::COMPLETED,
      @"State should be completed.");

  // Free both existing promises, grab another one, and confirm it is not
  // completed.
  promise1 = nullptr;
  promise2 = nullptr;
  const auto promise3 = testPromiseForKey(store, key);
  XCTAssertNotEqual(
      promise3, nullptr, @"Store failed to return existing promise.");
  XCTAssertEqual(
      promise3->state(),
      SharedAsyncPromiseState::PENDING,
      @"State should be pending.");
}

@end
