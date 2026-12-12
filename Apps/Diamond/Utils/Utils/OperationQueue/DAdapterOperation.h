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

#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/*
 This is a set of NSOperations that act as adapters between previous operations and next operations.
 With these, you can easily chain together operations without having to couple operations, making them
 more reusable.

 This includes the following adapter classes which you can use as a way to read
 from previous operation(s) and write to next operation(s):
   - DAdapterOperation (previous and next)
   - DAdapter2Operation (2 previous and next)
   - DAdapter3Operation (3 previous and next)
   - DAdapter4Operation (4 previous and next)
   - DAdapter5Operation (5 previous and next)
   - DAdapterNOperation (N previous in array and next)

 This is meant to be used with DScheduleOperations(), DSerialOperations(), and DConcurrentOperations()
 which will properly configure them to be passed in the previous operation(s) and next operation.

 For example, you could pass data between operations like:

 DScheduleOperations(
   DSerialOperations({
     [MyDataFetchingOperation new],
     [DAdapterOperation<MyDataFetchingOperation *, MyDataParsingOperation *> newWithBlock:^(MyDataFetchingOperation *_Nonnull prevOp, MyDataParsingOperation *_Nonnull nextOp) {
       nextOp.data = prevOp.data;
     }],
     [MyDataParsingOperation new],
   })
 );

 The default just adapts between previous and next, but the other variants will also pass in N previous operations.
 These N previous operations can be from previous serial or concurrent operations, but will be the last N in the
 order listed in the code (not necessarily to run as concurrent could run in any order).
 */

#pragma mark - Base Adapter

/**
 Abstract operation called with previous and next operation in order to adapt between them.
 */
@interface DBaseAdapterOperation<__covariant PrevOpType1,
                                 __covariant PrevOpType2,
                                 __covariant PrevOpType3,
                                 __covariant PrevOpType4,
                                 __covariant PrevOpType5,
                                 __covariant NextOpType> : NSOperation

@end

#pragma mark - Adapter with 1 Previous

D_FINAL_CLASS
@interface DAdapterOperation<__covariant PrevOpType, __covariant NextOpType>
  : DBaseAdapterOperation <PrevOpType,
                           NSOperation *, // unused
                           NSOperation *, // unused
                           NSOperation *, // unused
                           NSOperation *, // unused
                           NextOpType>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithBlock:(void (^)(PrevOpType prevOp, NextOpType nextOp))block NS_DESIGNATED_INITIALIZER;

+ (instancetype)newWithBlock:(void (^)(PrevOpType prevOp, NextOpType nextOp))block;

@end

#pragma mark - Adapter with 2 Previous

D_FINAL_CLASS
@interface DAdapter2Operation<__covariant PrevOpType1, __covariant PrevOpType2, __covariant NextOpType>
  : DBaseAdapterOperation <PrevOpType1,
                           PrevOpType2,
                           NSOperation *, // unused
                           NSOperation *, // unused
                           NSOperation *, // unused
                           NextOpType>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithBlock:(void (^)(PrevOpType1 prevOp1, PrevOpType2 prevOp2, NextOpType nextOp))block
  NS_DESIGNATED_INITIALIZER;

+ (instancetype)newWithBlock:(void (^)(PrevOpType1 prevOp1, PrevOpType2 prevOp2, NextOpType nextOp))block;

@end

#pragma mark - Adapter with 3 Previous

D_FINAL_CLASS
@interface DAdapter3Operation<__covariant PrevOpType1,
                              __covariant PrevOpType2,
                              __covariant PrevOpType3,
                              __covariant NextOpType> : DBaseAdapterOperation <PrevOpType1,
                                                                               PrevOpType2,
                                                                               PrevOpType3,
                                                                               NSOperation *, // unused
                                                                               NSOperation *, // unused
                                                                               NextOpType>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithBlock:
  (void (^)(PrevOpType1 prevOp1, PrevOpType2 prevOp2, PrevOpType3 prevOp3, NextOpType nextOp))block
  NS_DESIGNATED_INITIALIZER;

+ (instancetype)newWithBlock:
  (void (^)(PrevOpType1 prevOp1, PrevOpType2 prevOp2, PrevOpType3 prevOp3, NextOpType nextOp))block;

@end

#pragma mark - Adapter with 4 Previous

D_FINAL_CLASS
@interface DAdapter4Operation<__covariant PrevOpType1,
                              __covariant PrevOpType2,
                              __covariant PrevOpType3,
                              __covariant PrevOpType4,
                              __covariant NextOpType> : DBaseAdapterOperation <PrevOpType1,
                                                                               PrevOpType2,
                                                                               PrevOpType3,
                                                                               PrevOpType4,
                                                                               NSOperation *, // unused
                                                                               NextOpType>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithBlock:
  (void (^)(PrevOpType1 prevOp1, PrevOpType2 prevOp2, PrevOpType3 prevOp3, PrevOpType4 prevOp4, NextOpType nextOp))block
  NS_DESIGNATED_INITIALIZER;

+ (instancetype)newWithBlock:
  (void (^)(PrevOpType1 prevOp1, PrevOpType2 prevOp2, PrevOpType3 prevOp3, PrevOpType4 prevOp4, NextOpType nextOp))
    block;

@end

#pragma mark - Adapter with 5 Previous

D_FINAL_CLASS
@interface DAdapter5Operation<__covariant PrevOpType1,
                              __covariant PrevOpType2,
                              __covariant PrevOpType3,
                              __covariant PrevOpType4,
                              __covariant PrevOpType5,
                              __covariant NextOpType>
  : DBaseAdapterOperation <PrevOpType1, PrevOpType2, PrevOpType3, PrevOpType4, PrevOpType5, NextOpType>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithBlock:(void (^)(PrevOpType1 prevOp1,
                                        PrevOpType2 prevOp2,
                                        PrevOpType3 prevOp3,
                                        PrevOpType4 prevOp4,
                                        PrevOpType5 prevOp5,
                                        NextOpType nextOp))block NS_DESIGNATED_INITIALIZER;

+ (instancetype)newWithBlock:(void (^)(PrevOpType1 prevOp1,
                                       PrevOpType2 prevOp2,
                                       PrevOpType3 prevOp3,
                                       PrevOpType4 prevOp4,
                                       PrevOpType5 prevOp5,
                                       NextOpType nextOp))block;

@end

#pragma mark - Adapter with N Previous

D_FINAL_CLASS
@interface DAdapterNOperation<__covariant PrevOpType, __covariant NextOpType>
  : DBaseAdapterOperation <PrevOpType,
                           NSOperation *, // unused
                           NSOperation *, // unused
                           NSOperation *, // unused
                           NSOperation *, // unused
                           NextOpType>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithBlock:(void (^)(NSArray<PrevOpType> *prevOps, NextOpType nextOp))block
  NS_DESIGNATED_INITIALIZER;

+ (instancetype)newWithBlock:(void (^)(NSArray<PrevOpType> *prevOps, NextOpType nextOp))block;

@end

#pragma mark - Final with 1 Previous

D_FINAL_CLASS
@interface DFinalOperation<__covariant PrevOpType> : DBaseAdapterOperation <PrevOpType,
                                                                            NSOperation *, // unused
                                                                            NSOperation *, // unused
                                                                            NSOperation *, // unused
                                                                            NSOperation *, // unused
                                                                            NSOperation * // unused
                                                                            >

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithBlock:(void (^)(PrevOpType prevOp))block NS_DESIGNATED_INITIALIZER;

+ (instancetype)newWithBlock:(void (^)(PrevOpType prevOp))block;

@end

#pragma mark - Final with 2 Previous

D_FINAL_CLASS
@interface DFinal2Operation<__covariant PrevOpType1, __covariant PrevOpType2>
  : DBaseAdapterOperation <PrevOpType1,
                           PrevOpType2,
                           NSOperation *, // unused
                           NSOperation *, // unused
                           NSOperation *, // unused
                           NSOperation * // unused
                           >

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithBlock:(void (^)(PrevOpType1 prevOp1, PrevOpType2 prevOp2))block NS_DESIGNATED_INITIALIZER;

+ (instancetype)newWithBlock:(void (^)(PrevOpType1 prevOp1, PrevOpType2 prevOp2))block;

@end

#pragma mark - Final with 3 Previous

D_FINAL_CLASS
@interface DFinal3Operation<__covariant PrevOpType1, __covariant PrevOpType2, __covariant PrevOpType3>
  : DBaseAdapterOperation <PrevOpType1,
                           PrevOpType2,
                           PrevOpType3,
                           NSOperation *, // unused
                           NSOperation *, // unused
                           NSOperation * // unused
                           >

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithBlock:(void (^)(PrevOpType1 prevOp1, PrevOpType2 prevOp2, PrevOpType3 prevOp3))block
  NS_DESIGNATED_INITIALIZER;

+ (instancetype)newWithBlock:(void (^)(PrevOpType1 prevOp1, PrevOpType2 prevOp2, PrevOpType3 prevOp3))block;

@end

#pragma mark - Final with 4 Previous

D_FINAL_CLASS
@interface DFinal4Operation<__covariant PrevOpType1,
                            __covariant PrevOpType2,
                            __covariant PrevOpType3,
                            __covariant PrevOpType4> : DBaseAdapterOperation <PrevOpType1,
                                                                              PrevOpType2,
                                                                              PrevOpType3,
                                                                              PrevOpType4,
                                                                              NSOperation *, // unused
                                                                              NSOperation * // unused
                                                                              >

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithBlock:
  (void (^)(PrevOpType1 prevOp1, PrevOpType2 prevOp2, PrevOpType3 prevOp3, PrevOpType4 prevOp4))block
  NS_DESIGNATED_INITIALIZER;

+ (instancetype)newWithBlock:
  (void (^)(PrevOpType1 prevOp1, PrevOpType2 prevOp2, PrevOpType3 prevOp3, PrevOpType4 prevOp4))block;

@end

#pragma mark - Final with 5 Previous

D_FINAL_CLASS
@interface DFinal5Operation<__covariant PrevOpType1,
                            __covariant PrevOpType2,
                            __covariant PrevOpType3,
                            __covariant PrevOpType4,
                            __covariant PrevOpType5> : DBaseAdapterOperation <PrevOpType1,
                                                                              PrevOpType2,
                                                                              PrevOpType3,
                                                                              PrevOpType4,
                                                                              PrevOpType5,
                                                                              NSOperation * // unused
                                                                              >

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithBlock:
  (void (^)(PrevOpType1 prevOp1, PrevOpType2 prevOp2, PrevOpType3 prevOp3, PrevOpType4 prevOp4, PrevOpType5 prevOp5))
    block NS_DESIGNATED_INITIALIZER;

+ (instancetype)newWithBlock:
  (void (^)(PrevOpType1 prevOp1, PrevOpType2 prevOp2, PrevOpType3 prevOp3, PrevOpType4 prevOp4, PrevOpType5 prevOp5))
    block;

@end

#pragma mark - Final with N Previous

D_FINAL_CLASS
@interface DFinalNOperation<__covariant PrevOpType> : DBaseAdapterOperation <PrevOpType,
                                                                             NSOperation *, // unused
                                                                             NSOperation *, // unused
                                                                             NSOperation *, // unused
                                                                             NSOperation *, // unused
                                                                             NSOperation * // unused
                                                                             >

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithBlock:(void (^)(NSArray<PrevOpType> *prevOps))block NS_DESIGNATED_INITIALIZER;

+ (instancetype)newWithBlock:(void (^)(NSArray<PrevOpType> *prevOps))block;

@end

NS_ASSUME_NONNULL_END
