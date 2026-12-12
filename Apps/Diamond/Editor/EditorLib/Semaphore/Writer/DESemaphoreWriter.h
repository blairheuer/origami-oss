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

@class DECanvasController;
@class DECanvasStateModel;
@class DEComposition;
@class DEDeviceInfo;
@class DEEditorFocus;
@class DEEngineBridge;
@class DEResourceManager;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

typedef BOOL (^DESemaphoreWriterCanvasStateFilterBlock)(DECanvasStateModel *);

// ****************************************************************************//
//
// Semaphore Writer Known Issues and TODOs!!!
//
// * Resources are not always loaded from components. (Empty image.)
// * Artboards are not positioned based on position in Canvas.
// * Layout properties are not set.
// * Group clipping is always off.
// * Video previews are not from current frame.
// * Figure out lifecycle of writer better to avoid holding onto strong self.
// * Add error handling/reporting, including potentially warnings.
// * Tests to cover conversion of each layer type!
//
// ****************************************************************************//

@class DECanvasStateModel;

@interface DESemaphoreWriter : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithComposition:(DEComposition *)composition
                         portValues:(NSDictionary<NSNumber *, DEValue *> *)portValues
                       engineBridge:(DEEngineBridge *)engineBridge
                   canvasController:(DECanvasController *)canvasController
                    resourceManager:(DEResourceManager *)resourceManager
                             device:(DEDeviceInfo *)device;

- (void)semaphoreDictionaryForFocus:(DEEditorFocus *)focus
                  canvasStateFilter:(nullable DESemaphoreWriterCanvasStateFilterBlock)stateFilter
                         completion:(void (^)(NSDictionary *semaphore, NSError *_Nullable error))completion;

- (void)semaphoreFileForFocus:(nullable DEEditorFocus *)focus
            canvasStateFilter:(nullable DESemaphoreWriterCanvasStateFilterBlock)stateFilter
              desiredFileName:(NSString *)desiredFileName
                   completion:(void (^)(NSURL *_Nullable semaphoreFileURL, NSError *_Nullable error))completion;

+ (NSString *)identifierForCanvasState:(DECanvasStateModel *)canvasState;

@end

NS_ASSUME_NONNULL_END
