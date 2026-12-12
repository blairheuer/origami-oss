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

#import <EditorLib/DECompositionChangeLog.h>

@class DEComposition;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

/// Only the model controller records changes, everyone else reads them.
@interface DECompositionChangeLog ()

/**
 Records a change and increases the revision. If both this change and the previous one only changed the same port, they
 are merged, keeping the state from before the previous one.
 */
- (void)recordChangeWithCompositionBefore:(DEComposition *)compositionBefore
                       compositionChanged:(BOOL)compositionChanged
                         portValuesBefore:(NSDictionary<NSNumber *, DEValue *> *)portValuesBefore
                  portsWithoutValueBefore:(NSSet<NSNumber *> *)portsWithoutValueBefore;

@end

NS_ASSUME_NONNULL_END
