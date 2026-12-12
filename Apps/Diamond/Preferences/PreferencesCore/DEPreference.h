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

#import <PreferencesCore/DEPreferenceKind.h>
#import <PreferencesCore/DEPreferenceOption.h>
#import <PreferencesCore/DEPreferenceType.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEPreference : NSObject <NSCopying>

@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, copy) NSString *desc;
@property (nonatomic, readonly, copy) NSString *key;
@property (nonatomic, readonly) DEPreferenceKind kind;
@property (nonatomic, readonly) SEL getter;
@property (nonatomic, readonly) SEL setter;
@property (nonatomic, readonly) SEL resetter;
@property (nonatomic, readonly) DEPreferenceType type;
@property (nonatomic, readonly) BOOL restartRequired;
@property (nonatomic, readonly) BOOL engine;
@property (nullable, nonatomic, readonly, copy) NSArray<DEPreferenceOption *> *options;
@property (nullable, nonatomic, readonly, copy) NSString *windowCategory;
@property (nullable, nonatomic, readonly, copy) NSString *windowSection;
@property (nonatomic, readonly) BOOL windowDebugOnly;
@property (nonatomic, readonly) BOOL windowInternalOnly;
/**
 * The snapshot key is the key to log in the preference snapshot for this preference.
 * This is the original key and is not affected by changing the storage_key. If this
 * preference should not be logged, then this will be null.
 */
@property (nullable, nonatomic, readonly, copy) NSString *snapshotKey;
@property (nullable, nonatomic, readonly, copy) id defaultValue;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithName:(NSString *)name
                        desc:(NSString *)desc
                         key:(NSString *)key
                        kind:(DEPreferenceKind)kind
                      getter:(SEL)getter
                      setter:(SEL)setter
                    resetter:(SEL)resetter
                        type:(DEPreferenceType)type
             restartRequired:(BOOL)restartRequired
                      engine:(BOOL)engine
                     options:(nullable NSArray<DEPreferenceOption *> *)options
              windowCategory:(nullable NSString *)windowCategory
               windowSection:(nullable NSString *)windowSection
             windowDebugOnly:(BOOL)windowDebugOnly
          windowInternalOnly:(BOOL)windowInternalOnly
                 snapshotKey:(nullable NSString *)snapshotKey
                defaultValue:(nullable id)defaultValue NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
