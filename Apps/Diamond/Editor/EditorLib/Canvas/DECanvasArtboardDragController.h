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

#ifndef DE_DECanvasArtboardDragController_h
#define DE_DECanvasArtboardDragController_h

#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 Helper controller to manage some state while dragging artboards
 */
@interface DECanvasArtboardDragController : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/**
 Initializes a new drag controller. The controller will hold additional state if the artboard is being duplicated.
 This state can be used to change where the duplicated artboard appears and also prevent gestures during duplication.

 If YES is passed into the duplicate parameter then it is up the owner of this controller to invoke a duplication event.
 Once the event has completed the -artboardWasDuplicatedWithNewIdentifier: should be called to update our internal state

 @param artboard The artboard to drag
 @param duplicate If YES then this artboard will be duplicated.
 @return A drag controller to ask questions regarding the current drag gesture
 */
- (instancetype)initWithArtboardToDrag:(DEIdentifier)artboard duplicate:(BOOL)duplicate;

- (void)artboardWasDuplicatedWithNewIdentifier:(DEIdentifier)identifier;

@property (nonatomic, readonly) BOOL waitingToDuplicateArtboard;

@property (nonatomic, readonly) DEIdentifier artboardIdentifier;

@end

NS_ASSUME_NONNULL_END

#endif // DE_DECanvasArtboardDragController_h
