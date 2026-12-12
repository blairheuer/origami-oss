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

#if TARGET_OS_OSX

#import <Foundation/Foundation.h>

#import <Model/DIdentifierMutableDictionary.h>
#import <Utils/DDefines.h>

@class DEComposition;
@class DEDeviceInfo;
@class DEExternalComponent;
@class DEResourceInfo;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

/// This Object is responsible for establishing a conection with an XPC service that generates preview images out of a composition or a component
/// This is preferred class to use when needing to get a preview, as this pattern allows us to have a better Fault isolation and split privileges.
/// In case there's a bug that might crash the preview generation, this should not crash Origami app.
/// this is only available on macOS
D_FINAL_CLASS
@interface DRPreviewClientService : NSObject

/// This method is used mostly to warm-up the XPC process, to avoid a long wait on the first real call we want to make.
- (void)queryStatus:(void (^)(NSNumber *))completionBlock;

/// Generates a preview "image" (in the form of an NSData) from a composition
/// It is important to pass correctly the composition, staticValues and resources
/// without those values the service won't be able to generate the preview or the preview might be incomplete or wrong
///
/// For device prefer to use the current one. This parameter is used by the service to compute the right size of the window, the desired platform among other things.
///
/// The processing of this method is done and the completion block are going to be executed in a background queue.
- (void)previewRootOfComposition:(DEComposition *)composition
                          values:(DIdentifierDictionary<DEValue *> *)staticValues
                       resources:(NSArray<DEResourceInfo *> *)resources
                          device:(DEDeviceInfo *)device
                      completion:(void (^)(NSData *_Nullable))completionBlock;

/// Generates a preview "image" (in the form of an NSData) from a component.
/// In general this method requires a:
/// DEComponent, values & resources and the component dependencies.
/// Here we're using a DEExternalComponent as that object can hold all those requirements.
/// So if you have a simple DEComponent you need to gather the values & resources, you can use:
/// -[DEComposition documentComponentAndValuesForPrototype:changedPortValues:portValuesToRemove:basePortValuesBeforeChanges:resourceHandler:]
/// Then you need to also get the dependencies:
/// -[DEComposition collectDirectAndTransitiveDependenciesOfComponentWithPrototype:localDependencies:externalDependencies:]
/// All those values are important to be filled in the DEExternalComponent otherwise the preview generation might give you incomplete results.
///
/// For device prefer to use the current one. This parameter is used by the service to compute the right size of the window, the desired platform among other things.
///
/// The processing of this method is done and the completion block are going to be executed in a background queue.
- (void)previewComponent:(DEExternalComponent *)component
                  device:(DEDeviceInfo *)device
              completion:(void (^)(NSData *_Nullable))completionBlock;

@end

NS_ASSUME_NONNULL_END

#endif
