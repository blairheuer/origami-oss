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

/**
 A change recorded by DECompositionChangeLog. It keeps the state from before the change, like an undo step: the current
 state is the state after it. A single edit is one change; consecutive edits that only change the same port are merged into
 one change spanning all their revisions.
 */
@interface DECompositionChange : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFromRevision:(uint64_t)fromRevision
                          toRevision:(uint64_t)toRevision
                   compositionBefore:(DEComposition *)compositionBefore
                  compositionChanged:(BOOL)compositionChanged
                    portValuesBefore:(NSDictionary<NSNumber *, DEValue *> *)portValuesBefore
             portsWithoutValueBefore:(NSSet<NSNumber *> *)portsWithoutValueBefore NS_DESIGNATED_INITIALIZER;

/// The revision of the document before the change.
@property (nonatomic, readonly) uint64_t fromRevision;

/// The revision of the document after the change.
@property (nonatomic, readonly) uint64_t toRevision;

/// The composition at fromRevision.
@property (nonatomic, readonly) DEComposition *compositionBefore;

/// NO when the change only changed static port values.
@property (nonatomic, readonly) BOOL compositionChanged;

/// The static values that the changed ports had at fromRevision, for the ports that had one.
@property (nonatomic, readonly, copy) NSDictionary<NSNumber *, DEValue *> *portValuesBefore;

/// The changed ports that had no static value at fromRevision.
@property (nonatomic, readonly, copy) NSSet<NSNumber *> *portsWithoutValueBefore;

/// Every port whose static value changed.
@property (nonatomic, readonly) NSSet<NSNumber *> *changedPortIDs;

@end

NS_ASSUME_NONNULL_END
