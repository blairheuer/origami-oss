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

NS_ASSUME_NONNULL_BEGIN

@class DDocument;
@class DEComponentAndValues;
@class DEExternalComponent;

// This is the only class that should be used when packaging patches to go to a system/patch library
// Handles validating patches, adding tags, stripping current values, serialization etc.
@interface DEPatchExporter : NSObject

// Callbacks will be called on the main queue
- (void)exportMainComponent:(DEComponentAndValues *)mainComponent
            asPreferredType:(NSString *)documentType
          localDependencies:(NSDictionary<NSString *, DEComponentAndValues *> *)localDependencies
       externalDependencies:(NSDictionary<NSString *, DEExternalComponent *> *)externalDependencies
              patchExported:(void (^)(DEExternalComponent *_Nullable exportedPatch,
                                      DDocument *_Nullable document,
                                      NSError *error))exported;

// This helper can be used to get the correct file name to save the prototype, given the desired document type
D_EXTERN NSString *preferredFileNameForPrototypeName(NSString *const prototypeName, NSString *const documentType);

@end

NS_ASSUME_NONNULL_END
