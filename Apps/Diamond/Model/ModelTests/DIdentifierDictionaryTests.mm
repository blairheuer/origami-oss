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

#import <Model/DIdentifierMutableDictionary.h>
#import <Model/DIdentifierMutableDictionary+Private.h>

@interface DIdentifierDictionary_Tests : XCTestCase
@end

@implementation DIdentifierDictionary_Tests

- (void)testImmutableCopy
{
  DIdentifierMutableDictionary<NSString *> *original = [DIdentifierMutableDictionary new];

  [original setObject:@"One" forIdentifier:1];
  [original setObject:@"Two" forIdentifier:2];

  DIdentifierDictionary<NSString *> *immutableCopy = original.immutableCopy;

  // The copy has the same info
  XCTAssertEqual([original objectForIdentifier:1], [immutableCopy objectForIdentifier:1]);
  XCTAssertEqual([original objectForIdentifier:2], [immutableCopy objectForIdentifier:2]);

  // No copy has been made yet
  XCTAssertTrue([original _hasSharedStorage]);
  XCTAssertTrue([immutableCopy _hasSharedStorage]);
  XCTAssertFalse([original _hasEverCopiedStorage]);

  // Mutate the original
  [original setObject:@"Three" forIdentifier:3];
  XCTAssertEqual([original objectForIdentifier:3], @"Three");
  [original setObject:@"Two-Changed" forIdentifier:2];
  XCTAssertEqual([original objectForIdentifier:2], @"Two-Changed");

  // Make sure the changes don't show up in the immutable copy
  XCTAssertEqual([immutableCopy objectForIdentifier:2], @"Two");
  XCTAssertNil([immutableCopy objectForIdentifier:3]);

  // The debug method for detecting shared storage works
  XCTAssertFalse([original _hasSharedStorage]);
  XCTAssertFalse([immutableCopy _hasSharedStorage]);
  XCTAssertTrue([original _hasEverCopiedStorage]);
}

- (void)testTemporaryImmutableCopy
{
  DIdentifierMutableDictionary<NSString *> *original = [DIdentifierMutableDictionary new];

  [original setObject:@"One" forIdentifier:1];
  [original setObject:@"Two" forIdentifier:2];

  DIdentifierDictionary<NSString *> *immutableCopy = original.immutableCopy;

  // The copy has the same info
  XCTAssertEqual([original objectForIdentifier:1], [immutableCopy objectForIdentifier:1]);
  XCTAssertEqual([original objectForIdentifier:2], [immutableCopy objectForIdentifier:2]);

  // No copy has been made yet
  XCTAssertTrue([original _hasSharedStorage]);
  XCTAssertTrue([immutableCopy _hasSharedStorage]);
  XCTAssertFalse([original _hasEverCopiedStorage]);

  // Let the immutable copy be deallocated. Then we should be able to mutate the original without triggering any copy
  immutableCopy = nil; // Deallocated
  XCTAssertFalse([original _hasSharedStorage]);

  // Mutate the original
  [original setObject:@"Three" forIdentifier:3];
  XCTAssertEqual([original objectForIdentifier:3], @"Three");
  [original setObject:@"Two-Changed" forIdentifier:2];
  XCTAssertEqual([original objectForIdentifier:2], @"Two-Changed");

  // Even after a mutation the original never needed to copy storage
  XCTAssertFalse([original _hasEverCopiedStorage]);
  XCTAssertFalse([original _hasSharedStorage]);
}

- (void)testLazyCopyInitialization
{
  DIdentifierMutableDictionary<NSString *> *original = [DIdentifierMutableDictionary new];
  [original setObject:@"One" forIdentifier:1];
  [original setObject:@"Two" forIdentifier:2];

  // Create a new mutable dictionary based on the old one. They should share storage for now
  DIdentifierMutableDictionary<NSString *> *newMutable = [DIdentifierMutableDictionary new];
  [newMutable
    addEntriesFrom:original.immutableCopy]; // This just uses the same storage, rather than copying immediately
  XCTAssertFalse([original _hasEverCopiedStorage]);
  XCTAssertFalse([newMutable _hasEverCopiedStorage]);

  // The copy has the same info
  XCTAssertEqual([original objectForIdentifier:1], [newMutable objectForIdentifier:1]);
  XCTAssertEqual([original objectForIdentifier:2], [newMutable objectForIdentifier:2]);

  // They are sharing the same storage
  XCTAssertTrue([original _hasSharedStorage]);
  XCTAssertTrue([newMutable _hasSharedStorage]);

  // Mutating the the second one doesn't show changes in the original
  [newMutable setObject:@"Three" forIdentifier:3];
  XCTAssertEqual([newMutable objectForIdentifier:3], @"Three");
  XCTAssertNil([original objectForIdentifier:3]);

  // They are no longer sharing the same storage
  XCTAssertFalse([original _hasSharedStorage]);
  XCTAssertFalse([newMutable _hasSharedStorage]);
  XCTAssertTrue([newMutable _hasEverCopiedStorage]);
}

- (void)testTransferOfOwnership
{
  DIdentifierMutableDictionary<NSString *> *original = [DIdentifierMutableDictionary new];
  [original setObject:@"One" forIdentifier:1];
  [original setObject:@"Two" forIdentifier:2];

  // Create a new mutable dictionary based on the old one. They should share storage for now
  DIdentifierMutableDictionary<NSString *> *newMutable = [DIdentifierMutableDictionary new];
  [newMutable
    addEntriesFromNSDictionary:original
                                 .immutableCopy]; // This just uses the same storage, rather than copying immediately
  XCTAssertFalse([original _hasEverCopiedStorage]);
  XCTAssertFalse([newMutable _hasEverCopiedStorage]);

  // The copy has the same info
  XCTAssertEqual([original objectForIdentifier:1], [newMutable objectForIdentifier:1]);
  XCTAssertEqual([original objectForIdentifier:2], [newMutable objectForIdentifier:2]);

  // They are sharing the same storage
  XCTAssertTrue([original _hasSharedStorage]);
  XCTAssertTrue([newMutable _hasSharedStorage]);

  // Now, we allow the original one to deallocate. Now the new one should have the previously-shared storage on its own
  original = nil; // Deallocate

  XCTAssertFalse([newMutable _hasSharedStorage]);

  // Mutating the the second one
  [newMutable setObject:@"Three" forIdentifier:3];
  XCTAssertEqual([newMutable objectForIdentifier:3], @"Three");

  // The second one never copied storage
  XCTAssertFalse([newMutable _hasEverCopiedStorage]);
}

- (void)testMutableCopyOf
{
  DIdentifierMutableDictionary<NSString *> *original = [DIdentifierMutableDictionary new];
  original[1] = @"One";
  original[5] = @"Five";

  DIdentifierDictionary<NSString *> *immutable = original.immutableCopy;
  XCTAssertFalse([original _hasEverCopiedStorage]);

  // Allow the original to be released, leaving only the immutableCopy
  original = nil; // deallocate

  // Create a new mutable dictionary based on the old one. They should share storage for now
  DIdentifierMutableDictionary<NSString *> *newMutable = [DIdentifierMutableDictionary mutableCopyOf:immutable];
  XCTAssertFalse([newMutable _hasEverCopiedStorage]);

  // The copy has the same info
  XCTAssertEqual(immutable[1], newMutable[1]);
  XCTAssertEqual(immutable[5], newMutable[5]);

  // They are sharing the same storage
  XCTAssertTrue([immutable _hasSharedStorage]);
  XCTAssertTrue([newMutable _hasSharedStorage]);

  // Now, allow the immutable copy to deallocate. Now the new mutable one should have the previously-shared storage on its own
  immutable = nil; // Deallocate

  XCTAssertFalse([newMutable _hasSharedStorage]);

  // Mutating the the second one
  newMutable[7] = @"Seven";
  XCTAssertEqual([newMutable objectForIdentifier:7], @"Seven");

  // The second one never copied storage
  XCTAssertFalse([newMutable _hasEverCopiedStorage]);
}

- (void)testMutableCopyOfNil
{
  DIdentifierMutableDictionary<NSString *> *mutableCopyOfNothing = [DIdentifierMutableDictionary mutableCopyOf:nil];
  XCTAssertEqual(mutableCopyOfNothing.count, 0);

  mutableCopyOfNothing[1] = @"One";
  mutableCopyOfNothing[5] = @"Five";

  XCTAssertEqual([mutableCopyOfNothing objectForIdentifier:5], @"Five");
  XCTAssertEqual(mutableCopyOfNothing.count, 2);
}

- (void)testIsEqualEquality
{
  NSArray<NSString *> *arrayOne = @[ @"one", @"two", @"three" ];

  // This is constructed awkardly to make absolutely certain that the compiler didn't actually use the exact same pointer to these constant strings
  NSMutableArray<NSString *> *arrayTwo = [NSMutableArray array];
  [arrayTwo addObject:@"one"];
  [arrayTwo addObject:[@"t" stringByAppendingString:@"wo"]];
  [arrayTwo addObject:[NSString stringWithFormat:@"%@", @"three"]];

  // These two arrays are definitely not pointer equal, but they should be NSObject isEqual equal
  XCTAssertFalse(arrayOne == arrayTwo);
  XCTAssertTrue([arrayOne isEqual:arrayTwo]);

  DIdentifierDictionary<NSArray *> *dictionaryOne = [DIdentifierDictionary newWithSingleValue:arrayOne forIdentifier:7];
  DIdentifierDictionary<NSArray *> *dictionaryTwo = [DIdentifierDictionary newWithSingleValue:arrayTwo forIdentifier:7];

  XCTAssertTrue([dictionaryOne isEqual:dictionaryTwo]);
}

- (void)testIsEqualNotQuiteEqual
{
  NSArray<NSString *> *arrayOne = @[ @"one", @"two", @"three" ];
  NSArray<NSString *> *arrayTwo = @[ @"one", @"two", @"notThree" ];
  XCTAssertFalse([arrayOne isEqual:arrayTwo]);

  DIdentifierDictionary<NSArray *> *dictionaryOne = [DIdentifierDictionary newWithSingleValue:arrayOne forIdentifier:7];
  DIdentifierDictionary<NSArray *> *dictionaryTwo = [DIdentifierDictionary newWithSingleValue:arrayTwo forIdentifier:7];

  XCTAssertFalse([dictionaryOne isEqual:dictionaryTwo]);
}

- (void)testSettingNilRemovesTheEntry
{
  DIdentifierMutableDictionary<NSString *> *dict = [DIdentifierMutableDictionary new];

  [dict setObject:@"One" forIdentifier:1];
  [dict setObject:@"Two" forIdentifier:2];

  XCTAssertEqual(2, dict.count);
  XCTAssertEqualObjects(@"Two", dict[2]);

  dict[2] = nil;

  XCTAssertEqual(1, dict.count);
  XCTAssertNil(dict[2]);
}

- (void)testMutableCopyWithZone
{
  DIdentifierMutableDictionary<NSString *> *const dict1 = [DIdentifierMutableDictionary new];
  dict1[1] = @"One";
  dict1[2] = @"Two";

  DIdentifierMutableDictionary<NSString *> *const dict2 = [dict1 copy];
  // Add to the copy.
  dict2[3] = @"Three";
  dict2[4] = @"Four";

  // Remove from original.
  dict1[2] = nil;

  XCTAssertEqual(1, dict1.count);
  XCTAssertEqualObjects(@"One", dict1[1]);
  XCTAssertFalse([dict1 _hasEverCopiedStorage]); // dict2 makes a copy before we need to

  XCTAssertEqual(4, dict2.count);
  XCTAssertEqualObjects(@"One", dict2[1]);
  XCTAssertEqualObjects(@"Two", dict2[2]);
  XCTAssertEqualObjects(@"Three", dict2[3]);
  XCTAssertEqualObjects(@"Four", dict2[4]);
  XCTAssertTrue([dict2 _hasEverCopiedStorage]); // dict2 makes the copy to mutate
}

@end
