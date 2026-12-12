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

#import <ComponentStoreModel/DEComponentInfoModelPatchType.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 * Represents information for a single Component within a Library. May be used to render content for the Library details screen or from a graphQL response.
 */
D_FINAL_CLASS
NS_SWIFT_SENDABLE
@interface DEComponentStoreComponentInfoModel : NSObject <NSCopying>

/**
 * The name of the component provided by the user. For example, "MyReallyCoolImageComponent"
 */
@property (nonatomic, readonly, copy) NSString *name;
/**
 * The identifier, or "prototype" of the component. For example, "com.facebook.local.15225836173768255272".
 */
@property (nonatomic, readonly, copy) NSString *identifier;
/**
 * The type of the component.
 */
@property (nonatomic, readonly) DEComponentInfoModelPatchType patchType;
/**
 * Release notes detailing what has changed with this individual component. This is user-generated, and optional. As of this writing, the wizard does not provide a way for users to give this information.
 */
@property (nullable, nonatomic, readonly, copy) NSString *releaseNotes;

D_INIT_AND_NEW_UNAVAILABLE

/**
 * @param name The name of the component provided by the user. For example, "MyReallyCoolImageComponent"
 * @param identifier The identifier, or "prototype" of the component. For example, "com.facebook.local.15225836173768255272".
 * @param patchType The type of the component.
 * @param releaseNotes Release notes detailing what has changed with this individual component. This is user-generated, and optional. As of this writing, the wizard does not provide a way for users to give this information.
 */
- (instancetype)initWithName:(NSString *)name
                  identifier:(NSString *)identifier
                   patchType:(DEComponentInfoModelPatchType)patchType
                releaseNotes:(nullable NSString *)releaseNotes NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
