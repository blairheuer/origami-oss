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

#import <Model/DELibraryInstance.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEBuiltin;
@class DEComponentAndValues;
@class DEExternalComponent;
@class DEPatchLibraryInfo;
@class DEPatchLibrarySource;

@protocol DEPatchMain;

D_FINAL_CLASS
@interface DEPatchLibraryMain : NSObject <NSCopying>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDocumentComponent:(DEComponentAndValues *)documentComponent;

- (instancetype)initWithBuiltin:(DEBuiltin *)builtin
         instanceOverrideValues:(DIdentifierDictionary<DEValue *> *)instanceOverrideValues
                    libraryInfo:(DEPatchLibraryInfo *)libraryInfo;

- (instancetype)initWithSystemComponent:(DEExternalComponent *)systemComponent
                             fromSource:(DEPatchLibrarySource *)source;

- (instancetype)initWithMain:(nullable id<DEPatchMain>)main
      instanceOverrideValues:(DIdentifierDictionary<DEValue *> *)instanceOverrideValues
                 libraryInfo:(DEPatchLibraryInfo *)libraryInfo NS_DESIGNATED_INITIALIZER;

- (instancetype)copyByAddingOverrideValues:(DIdentifierDictionary<DEValue *> *)overrideValues;

- (instancetype)copyByAddingOverrideValues:(DIdentifierDictionary<DEValue *> *)overrideValues
                               libraryInfo:(DEPatchLibraryInfo *)libraryInfo;

@property (nonatomic, readonly) DEPatchLibraryInfo *libraryInfo;

- (DELibraryInstance)newUniqueInstance;

- (DELibraryInstance)newUniqueInstanceWithoutOverrides;

@property (nonatomic, readonly) NSArray<NSString *> *replaceableBuiltins;

@property (nullable, nonatomic, readonly) id<DEPatchMain> main;

- (DELibraryInstance)newInstanceWithID:(DEIdentifier)instanceID;

- (nullable DEExternalComponent *)externalComponent;

@end

NS_ASSUME_NONNULL_END
