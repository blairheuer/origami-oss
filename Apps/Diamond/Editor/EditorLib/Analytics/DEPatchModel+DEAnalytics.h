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

#import <EditorLib/DEPatchInsertionSource.h>
#import <Model/DEPatchModel.h>

@class DEPortBindingsState;

@interface DEPatchInstance (DEAnalytics)
- (NSDictionary<NSString *, id> *)analyticsInfo;

- (NSDictionary<NSString *, id> *)analyticsInfoWithInsertionSource:(DEPatchInsertionSource)source;

- (NSDictionary<NSString *, id> *)analyticsInfoWithBindingsState:(DEPortBindingsState *)bindingsState;

- (NSDictionary<NSString *, id> *)analyticsInfoForReplaceWith:(DEPatchInstance *)toPatch
                                          brokeAnyConnections:(BOOL)brokeAnyConnections
                                              replacementType:(NSString *)replacementType;

- (DEIdentifier)analyticsIdentifier;
- (NSString *)analyticsPatchInstancePrototype;
- (NSString *)analyticsPatchInstanceName;
- (NSString *)analyticsPatchInstanceType;
- (NSString *)analyticsPatchInstanceUnlinkedPrototype;
- (NSString *)analyticsPatchInstanceInsertionSource:(DEPatchInsertionSource)source;
- (NSString *)analyticsPatchInstanceDeletionSource:(DEPatchDeletionSource)source;
- (BOOL)analyticsPatchInstanceIsConnected:(DEPortBindingsState *)bindingsState;
@end

@interface DEPatchContainer (DEAnalytics)

- (NSDictionary<NSString *, id> *)analyticsInfo;
- (NSString *)analyticsPatchContainerPrototype;
- (NSString *)analyticsPatchContainerName;
- (NSString *)analyticsPatchContainerType;
- (NSString *)analyticsPatchContainerUnlinkedPrototype;

@end
