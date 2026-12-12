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

#import <deque>

#import <DebugCore/DDebugCommand.h>
#import <Renderer/DREvaluator.h>
#import <Utils/DDefines.h>

/**
 Asks to be displayed each frame and records the timestamp for each drawRect call. From these timestamps you can calculate frames-per-second.
 */
@interface DEFramesPerSecondView : NSView

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

/**
 If a non-zero numbe is passed in this will keep track of the last X frames.
 For example, setDebugSampleLastXFrames:60, will keep samples for the last 60 frames.
 */
- (void)setDebugSampleLastXFrames:(NSUInteger)numberOfFramesToSample;

/**
 If setDebugSampleLastXFrames was called with a non-zero count then this will
 return the samples for the last X frames it tracked.

 This will be empty if the renderer is paused.
 */
- (std::deque<DRDebugFrameSample>)debugFrameSamples;

@end
