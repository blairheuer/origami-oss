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

#import "DAdapterOperation.h"

#import <optional>

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/DAdapterOperation+Private.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

#pragma mark - Base Adapter

@implementation DBaseAdapterOperation {
  std::optional<NSUInteger> _expectedPreviousOperationCount;
  std::optional<NSUInteger> _expectedNextOperationCount;

  NSArray<__kindof NSOperation *> *_previousOperations;
  NSArray<__kindof NSOperation *> *_nextOperations;
}

- (NSUInteger)expectedPreviousOperationCount
{
  return _expectedPreviousOperationCount.value_or(0);
}

- (void)setExpectedPreviousOperationCount:(NSUInteger)expectedPreviousOperationCount
{
  _expectedPreviousOperationCount = expectedPreviousOperationCount;
}

- (NSUInteger)expectedNextOperationCount
{
  return _expectedNextOperationCount.value_or(0);
}

- (void)setExpectedNextOperationCount:(NSUInteger)expectedNextOperationCount
{
  _expectedNextOperationCount = expectedNextOperationCount;
}

- (NSArray<__kindof NSOperation *> *)previousOperations
{
  return _previousOperations;
}

- (void)setPreviousOperations:(NSArray<__kindof NSOperation *> *)previousOperations
{
  _previousOperations = [previousOperations copy];
}

- (NSArray<__kindof NSOperation *> *)nextOperations
{
  return _nextOperations;
}

- (void)setNextOperations:(NSArray<__kindof NSOperation *> *)nextOperations
{
  _nextOperations = [nextOperations copy];
}

- (void)main
{
  if (!_expectedPreviousOperationCount.has_value()) {
    DEReportMustFix(@"DBaseAdapterOperation subclass must specify expectedPreviousOperationCount in initializer.");
  } else if (!_expectedNextOperationCount.has_value()) {
    DEReportMustFix(@"DBaseAdapterOperation subclass must specify expectedNextOperationCount in initializer.");
  } else if (self.expectedPreviousOperationCount != NSUIntegerMax &&
             self.previousOperations.count != self.expectedPreviousOperationCount) {
    DEReportMustFix(
      @"DAdapterOperation does not have correct number of previous operations set for provided block; see DScheduleOperations().");
  } else if (self.nextOperations.count != self.expectedNextOperationCount) {
    DEReportMustFix(
      @"DAdapterOperation does not have correct number of next operations set for provided block; see DScheduleOperations().");
  } else {
    // Let the subclass call the provided block with previous and next operators.
    [self callAdapterBlock];
  }
}

- (void)callAdapterBlock
{
  NSAssert(0, @"Subclass needs to overwrite this method.");
}

@end

#pragma mark - Adapter with 1 Previous

@implementation DAdapterOperation {
  void (^_block)(id, id);
}

- (instancetype)initWithBlock:(void (^)(id prevOp, id nextOp))block
{
  self = [super init];
  if (self) {
    self.expectedPreviousOperationCount = 1;
    self.expectedNextOperationCount = 1;
    self->_block = [block copy];
  }
  return self;
}

+ (instancetype)newWithBlock:(void (^)(id prevOp, id nextOp))block
{
  return [[self alloc] initWithBlock:block];
}

- (void)callAdapterBlock
{
  DESafeCallBlock(_block, self.previousOperations[0], self.nextOperations.firstObject);
}

@end

#pragma mark - Adapter with 2 Previous

@implementation DAdapter2Operation {
  void (^_block)(id, id, id);
}

- (instancetype)initWithBlock:(void (^)(id prevOp1, id prevOp2, id nextOp))block
{
  self = [super init];
  if (self) {
    self.expectedPreviousOperationCount = 2;
    self.expectedNextOperationCount = 1;
    self->_block = [block copy];
  }
  return self;
}

+ (instancetype)newWithBlock:(void (^)(id prevOp1, id prevOp2, id nextOp))block
{
  return [[self alloc] initWithBlock:block];
}

- (void)callAdapterBlock
{
  DESafeCallBlock(_block, self.previousOperations[0], self.previousOperations[1], self.nextOperations.firstObject);
}

@end

#pragma mark - Adapter with 3 Previous

@implementation DAdapter3Operation {
  void (^_block)(id, id, id, id);
}

- (instancetype)initWithBlock:(void (^)(id prevOp1, id prevOp2, id prevOp3, id nextOp))block
{
  self = [super init];
  if (self) {
    self.expectedPreviousOperationCount = 3;
    self.expectedNextOperationCount = 1;
    self->_block = [block copy];
  }
  return self;
}

+ (instancetype)newWithBlock:(void (^)(id prevOp1, id prevOp2, id prevOp3, id nextOp))block
{
  return [[self alloc] initWithBlock:block];
}

- (void)callAdapterBlock
{
  DESafeCallBlock(_block,
                  self.previousOperations[0],
                  self.previousOperations[1],
                  self.previousOperations[2],
                  self.nextOperations.firstObject);
}

@end

#pragma mark - Adapter with 4 Previous

@implementation DAdapter4Operation {
  void (^_block)(id, id, id, id, id);
}

- (instancetype)initWithBlock:(void (^)(id prevOp1, id prevOp2, id prevOp3, id prevOp4, id nextOp))block
{
  self = [super init];
  if (self) {
    self.expectedPreviousOperationCount = 4;
    self.expectedNextOperationCount = 1;
    self->_block = [block copy];
  }
  return self;
}

+ (instancetype)newWithBlock:(void (^)(id prevOp1, id prevOp2, id prevOp3, id prevOp4, id nextOp))block
{
  return [[self alloc] initWithBlock:block];
}

- (void)callAdapterBlock
{
  DESafeCallBlock(_block,
                  self.previousOperations[0],
                  self.previousOperations[1],
                  self.previousOperations[2],
                  self.previousOperations[3],
                  self.nextOperations.firstObject);
}

@end

#pragma mark - Adapter with 5 Previous

@implementation DAdapter5Operation {
  void (^_block)(id, id, id, id, id, id);
}

- (instancetype)initWithBlock:(void (^)(id prevOp1, id prevOp2, id prevOp3, id prevOp4, id prevOp5, id nextOp))block
{
  self = [super init];
  if (self) {
    self.expectedPreviousOperationCount = 5;
    self.expectedNextOperationCount = 1;
    self->_block = [block copy];
  }
  return self;
}

+ (instancetype)newWithBlock:(void (^)(id prevOp1, id prevOp2, id prevOp3, id prevOp4, id prevOp5, id nextOp))block
{
  return [[self alloc] initWithBlock:block];
}

- (void)callAdapterBlock
{
  DESafeCallBlock(_block,
                  self.previousOperations[0],
                  self.previousOperations[1],
                  self.previousOperations[2],
                  self.previousOperations[3],
                  self.previousOperations[4],
                  self.nextOperations.firstObject);
}

@end

#pragma mark - Adapter with N Previous

@implementation DAdapterNOperation {
  void (^_block)(NSArray<id> *, id);
}

- (instancetype)initWithBlock:(void (^)(NSArray<id> *prevOps, id nextOp))block
{
  self = [super init];
  if (self) {
    self.expectedPreviousOperationCount = NSUIntegerMax;
    self.expectedNextOperationCount = 1;
    self->_block = [block copy];
  }
  return self;
}

+ (instancetype)newWithBlock:(void (^)(NSArray<id> *prevOps, id nextOp))block
{
  return [[self alloc] initWithBlock:block];
}

- (void)callAdapterBlock
{
  DESafeCallBlock(_block, self.previousOperations, self.nextOperations.firstObject);
}

@end

#pragma mark - Final with 1 Previous

@implementation DFinalOperation {
  void (^_block)(id);
}

- (instancetype)initWithBlock:(void (^)(id prevOp))block
{
  self = [super init];
  if (self) {
    self.expectedPreviousOperationCount = 1;
    self.expectedNextOperationCount = 0;
    self->_block = [block copy];
  }
  return self;
}

+ (instancetype)newWithBlock:(void (^)(id prevOp))block
{
  return [[self alloc] initWithBlock:block];
}

- (void)callAdapterBlock
{
  DESafeCallBlock(_block, self.previousOperations[0]);
}

@end

#pragma mark - Final with 2 Previous

@implementation DFinal2Operation {
  void (^_block)(id, id);
}

- (instancetype)initWithBlock:(void (^)(id prevOp1, id prevOp2))block
{
  self = [super init];
  if (self) {
    self.expectedPreviousOperationCount = 2;
    self.expectedNextOperationCount = 0;
    self->_block = [block copy];
  }
  return self;
}

+ (instancetype)newWithBlock:(void (^)(id prevOp1, id prevOp2))block
{
  return [[self alloc] initWithBlock:block];
}

- (void)callAdapterBlock
{
  DESafeCallBlock(_block, self.previousOperations[0], self.previousOperations[1]);
}

@end

#pragma mark - Final with 3 Previous

@implementation DFinal3Operation {
  void (^_block)(id, id, id);
}

- (instancetype)initWithBlock:(void (^)(id prevOp1, id prevOp2, id prevOp3))block
{
  self = [super init];
  if (self) {
    self.expectedPreviousOperationCount = 3;
    self.expectedNextOperationCount = 0;
    self->_block = [block copy];
  }
  return self;
}

+ (instancetype)newWithBlock:(void (^)(id prevOp1, id prevOp2, id prevOp3))block
{
  return [[self alloc] initWithBlock:block];
}

- (void)callAdapterBlock
{
  DESafeCallBlock(_block, self.previousOperations[0], self.previousOperations[1], self.previousOperations[2]);
}

@end

#pragma mark - Final with 4 Previous

@implementation DFinal4Operation {
  void (^_block)(id, id, id, id);
}

- (instancetype)initWithBlock:(void (^)(id prevOp1, id prevOp2, id prevOp3, id prevOp4))block
{
  self = [super init];
  if (self) {
    self.expectedPreviousOperationCount = 4;
    self.expectedNextOperationCount = 0;
    self->_block = [block copy];
  }
  return self;
}

+ (instancetype)newWithBlock:(void (^)(id prevOp1, id prevOp2, id prevOp3, id prevOp4))block
{
  return [[self alloc] initWithBlock:block];
}

- (void)callAdapterBlock
{
  DESafeCallBlock(_block,
                  self.previousOperations[0],
                  self.previousOperations[1],
                  self.previousOperations[2],
                  self.previousOperations[3]);
}

@end

#pragma mark - Final with 5 Previous

@implementation DFinal5Operation {
  void (^_block)(id, id, id, id, id);
}

- (instancetype)initWithBlock:(void (^)(id prevOp1, id prevOp2, id prevOp3, id prevOp4, id prevOp5))block
{
  self = [super init];
  if (self) {
    self.expectedPreviousOperationCount = 5;
    self.expectedNextOperationCount = 0;
    self->_block = [block copy];
  }
  return self;
}

+ (instancetype)newWithBlock:(void (^)(id prevOp1, id prevOp2, id prevOp3, id prevOp4, id prevOp5))block
{
  return [[self alloc] initWithBlock:block];
}

- (void)callAdapterBlock
{
  DESafeCallBlock(_block,
                  self.previousOperations[0],
                  self.previousOperations[1],
                  self.previousOperations[2],
                  self.previousOperations[3],
                  self.previousOperations[4]);
}

@end

#pragma mark - Final with N Previous

@implementation DFinalNOperation {
  void (^_block)(NSArray<id> *);
}

- (instancetype)initWithBlock:(void (^)(NSArray<id> *prevOps))block
{
  self = [super init];
  if (self) {
    self.expectedPreviousOperationCount = NSUIntegerMax;
    self.expectedNextOperationCount = 0;
    self->_block = [block copy];
  }
  return self;
}

+ (instancetype)newWithBlock:(void (^)(NSArray<id> *prevOps))block
{
  return [[self alloc] initWithBlock:block];
}

- (void)callAdapterBlock
{
  DESafeCallBlock(_block, self.previousOperations);
}

@end

NS_ASSUME_NONNULL_END
