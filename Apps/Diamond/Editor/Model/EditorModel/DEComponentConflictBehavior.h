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

/**
 Defines the behavior when processing an insertion model in the presence of conflicting versions of components.

 A conflict occurrs when the insertion model has new incoming components (document or external) but a component with the same
 prototype already exist in the Composition. The conflict only occurs if the two Components are not equal.
 */
typedef NS_ENUM(NSUInteger, DEComponentConflictBehavior) {
  /// Fail the insertion model with an error
  DEComponentConflictBehaviorFail = 0,
  /// Adds the incoming conflicting components to the Composition as new (unlinked) document components
  DEComponentConflictBehaviorUnlinkIncomingAndAddAsNewDocumentComponent,
  /// Discards the incoming conflicting components in the insertion model and upgrades any of their instances to the Component version already in Composition
  DEComponentConflictBehaviorDiscardIncomingAndUpgradeInstancesToComponentAlreadyInComposition,
  /// Takes the incoming conflicting components as the new Component for the Composition and upgrades all the instances to it. Used to upgrade External Components.
  DEComponentConflictBehaviorDiscardExistingAndUpgradeInstancesToIncomingComponent,
};
