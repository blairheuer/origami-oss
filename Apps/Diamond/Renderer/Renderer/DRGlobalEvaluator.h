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

#import <Model/DEIdentifier.h>
#import <diamond/analytics/IAnalyticsManager.h>

@class DEEngineBridge;
@class DREvaluator;

/*
 This is an object which manages the lifetime of a DREvaluator which might be shared by several renderers. These renderers
 have a standard configuration which use the main thread for rendering. This object manages the creation and deletion of
 the renderer bridge.
 The method for getting a global evaluator that is shared is really only needed for artboards in Canvas. The method
 could probably be deleted if we just created the evaluators at a higher level and passed them down.
 */
@interface DRGlobalEvaluator : NSObject

/*
 Important! Retain the DRGlobalEvaluator (and not just the DREvaluator inside it) or else it will be released and
 a new DRGlobalEvaluator for the same Evaluator might get created.
 */
+ (DRGlobalEvaluator *)globalEvaluatorForEngine:(DEEngineBridge *)engineBridge
                                    evaluatorID:(DEIdentifier)evaluatorID
                               analyticsManager:
                                 (std::shared_ptr<diamond::client::analytics::IAnalyticsManager>)analyticsManager;

/// Passes the FB Graph access token to every global evaluator of this engine.
/// The global evaluator for the evaluator if something already holds one (the Viewer, a canvas artboard, the editor's
/// value observing), else nil. Unlike +globalEvaluatorForEngine:evaluatorID:analyticsManager: it never creates one.
+ (nullable DRGlobalEvaluator *)existingGlobalEvaluatorForEngine:(DEEngineBridge *)engineBridge
                                                     evaluatorID:(DEIdentifier)evaluatorID;

+ (void)setFBGraphAccessToken:(NSString *)fbGraphAccessToken forEngine:(DEEngineBridge *)engineBridge;

@property (nonatomic, readonly) DREvaluator *evaluator;

- (void)tearDown;
@end
