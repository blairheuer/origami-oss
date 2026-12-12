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
#import <Model/DEPatchModel.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DECopyForUnlinkingResult : NSObject <NSCopying>

D_INIT_AND_NEW_UNAVAILABLE

/// The original component, before it was unlinked. It could be a DEComponentAndValues or a DEExternalComponent.
@property (nonatomic, readonly, copy) DEComponentAndValues *originalComponent;
/// When we unlink a component, this is the new main created off of the main of the unlinked component
@property (nonatomic, readonly, copy) DEComponentAndValues *unlinkedComponent;
/// The identifier map from the original component to the unlinked component
@property (nonatomic, readonly, copy) DEIdentifierMap identifierMapFromPreviousMainToNewMain;
/// When we unlink an external component, it may generate more than one document component, this contains the other unlinked document components
@property (nonatomic, readonly, copy)
  NSDictionary<NSString *, DEComponentAndValues *> *dependenciesThatBecomeDocumentComponents;
/// When we unlink an external component, it may generate new cached external components, this contains those new external dependencies.
@property (nonatomic, readonly, copy)
  NSDictionary<NSString *, DEExternalComponent *> *dependenciesThatBecomeExternalComponents;

@end

@interface DEComponentAndValues (Unlinking)

/**
 Returns a copy of this Component that is unlinked.

 @param newName optional new name for the unlinked Component Main
 @returns an object containing the unlinked Component, an identifier map from from this Component to the unlinked,
          a set of other document components that were unlinked as a consequence and a set of new external component
          that become new external dependencies.
 */
- (DECopyForUnlinkingResult *)copyForUnlinkingWithName:(nullable NSString *)newName;

@end

@interface DEExternalComponent (Unlinking)

/**
Returns a copy of this Component that is unlinked.

@param newName optional new name for the unlinked Component Main
@returns an object containing the unlinked Component, an identifier map from from this Component to the unlinked,
         a set of other document components that were unlinked as a consequence and a set of new external component
         that become new external dependencies.
*/
- (DECopyForUnlinkingResult *)copyForUnlinkingWithName:(nullable NSString *)newName;

@end

NS_ASSUME_NONNULL_END
