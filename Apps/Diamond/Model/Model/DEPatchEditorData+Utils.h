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

#import <Model/DEPatchEditorData.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEPatchEditorData (Utils)

- (NSDictionary *)dictionaryRepresentation;

+ (instancetype)fromDictionaryRepresentation:(NSDictionary *)editorDataDictionary;

// Use when making a new patch
+ (instancetype)emptyRootEditorData;

@end

NS_ASSUME_NONNULL_END
