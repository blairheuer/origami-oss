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

@class DEComposition;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

/// The document as it was at a revision: its composition and the static port values of every container.
D_FINAL_CLASS
@interface DEDocumentStateAtRevision : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithRevision:(uint64_t)revision
                     composition:(DEComposition *)composition
                staticPortValues:(NSDictionary<NSNumber *, DEValue *> *)staticPortValues
                  changedPortIDs:(NSSet<NSNumber *> *)changedPortIDs NS_DESIGNATED_INITIALIZER;

@property (nonatomic, readonly, assign) uint64_t revision;
@property (nonatomic, readonly, strong) DEComposition *composition;
@property (nonatomic, readonly, copy) NSDictionary<NSNumber *, DEValue *> *staticPortValues;
/// The ports whose static value was set or removed since the revision, including ones that changed back.
@property (nonatomic, readonly, copy) NSSet<NSNumber *> *changedPortIDs;

@end

NS_ASSUME_NONNULL_END
