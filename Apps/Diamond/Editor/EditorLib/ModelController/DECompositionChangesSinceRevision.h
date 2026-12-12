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

@class DECompositionDiff;
@class DEPortValueChange;

NS_ASSUME_NONNULL_BEGIN

typedef void (^DECompositionChangesSinceRevisionUpToDateMatchHandler)(uint64_t revision);
typedef void (^DECompositionChangesSinceRevisionChangesMatchHandler)(uint64_t fromRevision,
                                                                     uint64_t toRevision,
                                                                     DECompositionDiff *compositionDiff,
                                                                     NSArray<DEPortValueChange *> *portValueChanges);
typedef void (^DECompositionChangesSinceRevisionResyncRequiredMatchHandler)(uint64_t revision);

/**
 How the document differs from the way it was at a given revision.

 - upToDate: the revision is the current one.
 - changes: the net changes from fromRevision to the current toRevision. Something changed and changed back does not
   appear, so both can be empty. compositionDiff.updatedComposition is not the current composition, read that from the
   model controller. portValueChanges are sorted by port.
 - resyncRequired: the changes since the revision are no longer known, either because it is too old or because it is
   newer than the current revision, so the document has to be read again at the current revision.
 */
D_FINAL_CLASS
@interface DECompositionChangesSinceRevision : NSObject

+ (instancetype)upToDateAtRevision:(uint64_t)revision;
+ (instancetype)changesFromRevision:(uint64_t)fromRevision
                         toRevision:(uint64_t)toRevision
                    compositionDiff:(DECompositionDiff *)compositionDiff
                   portValueChanges:(NSArray<DEPortValueChange *> *)portValueChanges;
+ (instancetype)resyncRequiredAtRevision:(uint64_t)revision;

D_INIT_AND_NEW_UNAVAILABLE

- (void)matchUpToDate:(nullable NS_NOESCAPE DECompositionChangesSinceRevisionUpToDateMatchHandler)upToDateMatchHandler
              changes:(nullable NS_NOESCAPE DECompositionChangesSinceRevisionChangesMatchHandler)changesMatchHandler
       resyncRequired:
         (nullable NS_NOESCAPE DECompositionChangesSinceRevisionResyncRequiredMatchHandler)resyncRequiredMatchHandler;

@end

NS_ASSUME_NONNULL_END
