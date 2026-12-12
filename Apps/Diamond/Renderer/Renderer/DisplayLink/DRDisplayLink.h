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

@class DREvaluator;
@protocol DREvaluatorRenderer;

@protocol DRDisplayLinkObserver

- (void)displayLinkFiredPreStepFrame;

@end

/*
 The DisplayLink is what allows Renderers to start a frame 60 times
 per second. If multiple Renderers share the same Evaluator, then
 the DisplayLink can make sure they step as a group only once per frame.
 */
@interface DRDisplayLink : NSObject

+ (DRDisplayLink *)sharedDisplayLink;

- (void)addRenderer:(id<DREvaluatorRenderer>)renderer;
- (void)removeRenderer:(id<DREvaluatorRenderer>)renderer;

- (void)addObserver:(id<DRDisplayLinkObserver>)observer;
- (void)removeObserver:(id<DRDisplayLinkObserver>)observer;

- (void)stepImmediately:(id<DREvaluatorRenderer>)renderer;

- (NSArray<id<DREvaluatorRenderer>> *)_debugOnlyRenderersEvaluator:(DREvaluator *)evaluator;

/// The frame rate that this is running at. Set to change.
@property (nonatomic, readwrite, assign) NSUInteger frameRate;

/// The frame rate that this display link is actually running at.
@property (nonatomic, readonly, assign) NSUInteger displayFrameRate;

@end
