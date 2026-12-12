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

#import <Model/DEEngineTypes.h>
#import <Model/DEIdentifiable.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEPortEditorData;
@class DETypeInfo;
@class DEValue;

D_FINAL_CLASS
@interface DEPortModel : NSObject <DEIdentifiable, NSCopying>

@property (nullable, nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly) DEIdentifier identifier;
@property (nonatomic, readonly) DEIdentifier tag;
@property (nonatomic, readonly, copy) DETypeInfo *typeInfo;
@property (nonatomic, readonly, copy) DEValue *defaultValue;
@property (nonatomic, readonly, copy) DEPortEditorData *editorData;
@property (nonatomic, readonly) DEPortLoopBehavior loopBehavior;
@property (nonatomic, readonly) DEIdentifier virtualPortID;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithName:(nullable NSString *)name
                  identifier:(DEIdentifier)identifier
                         tag:(DEIdentifier)tag
                    typeInfo:(DETypeInfo *)typeInfo
                defaultValue:(DEValue *)defaultValue
                  editorData:(DEPortEditorData *)editorData
                loopBehavior:(DEPortLoopBehavior)loopBehavior
               virtualPortID:(DEIdentifier)virtualPortID NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
