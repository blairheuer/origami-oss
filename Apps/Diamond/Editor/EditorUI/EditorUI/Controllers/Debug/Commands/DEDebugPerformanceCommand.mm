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

#import "DEDebugPerformanceCommand.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DesktopUIUtils/NSView+DEAdditions.h>
#import <EditorLib/DEDocument.h>
#import <Engine/core/engine.h>
#import <Engine/evaluation/Evaluator.h>
#import <EngineBridge/DEEngineBridge.h>
#import <Renderer/DRDisplayLink.h>
#import <Renderer/DREvaluator.h>
#import <Renderer/DRGlobalEvaluator.h>
#import <Renderer/DRRenderer.h>

#import "DEEditorViewController.h"
#import "DEFramesPerSecondView.h"
#import "NSColor+DebugConsole.h"

using namespace diamond;

// We don't want to update this every run loop tick so define an update interval
static const NSTimeInterval kDEEngineInfoUpdateTime = .5; // 1/2 second
static const NSUInteger kDEPerformanceDebugFramesToTrack =
  10; // If it is going very slow, like 2fps, then even 10 frames take 5 seconds to collect

struct DERendererDebugMetrics {
  bool isPaused = true;
  CGFloat avgFrameTime = 0.;
  CGFloat minFrameTime = 0.;
  CGFloat maxFrameTime = 0.;
  NSUInteger framesPerSecond = 0;
  NSUInteger sampleCount = 0;
};

@implementation DEDebugPerformanceCommand {
  NSTimeInterval _nextUpdateTime;

  DEFramesPerSecondView *_fpsView;
  NSUInteger _samplesToTrack;
}

+ (DDebugCommandDefinition *)commandDefinition
{
  DDebugCommandDefinition *definition = [DDebugCommandDefinition
    definitionWithInvocationCommand:@"performance"
                               type:DDebugCommandTypeDocument
                        description:
                          @"Shows performance measurements for interactions captured by Quick Performance Logger"];

  [definition addArgumentWithType:DDebugArgumentTypeNumber
                             name:@"samples"
                        shortName:@"n"
                         optional:YES
                      description:@"Pass this change the number of frame samples to collect."];

  return definition;
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  // Increase the tab stop width for easier data display
  NSMutableParagraphStyle *style = [output.paragraphStyle mutableCopy];
  style.defaultTabInterval = 120.0;
  style.tabStops = @[];

  output.paragraphStyle = style;

  if ([context hasValueForArgument:@"samples"]) {
    _samplesToTrack = (NSUInteger)[context readArgumentAsNumber:@"samples"];
  } else {
    _samplesToTrack = kDEPerformanceDebugFramesToTrack;
  }

  _fpsView = [[DEFramesPerSecondView alloc] initWithFrame:CGRectMake(0, 0, 1, 1)];
  _fpsView.alphaValue = 0.01; // Not visible
  NSView *superview = self.editorViewController.view;
  [superview addSubview:_fpsView positioned:NSWindowBelow relativeTo:superview.subviews.firstObject];
  [_fpsView setDebugSampleLastXFrames:_samplesToTrack];
  return DDebugCommandActionContinue;
}

- (DDebugCommandAction)tickWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  NSTimeInterval currentTick = NSDate.timeIntervalSinceReferenceDate;
  if (currentTick > _nextUpdateTime) {
    // Check that we still have access to the document/engine.
    const auto engine = [self engineFromContext:context];
    if (!engine) {
      // If the engine is gone, we cannot update any anymore and should just stop updating.
      return DDebugCommandActionContinue;
    }

    // Update!
    [output clearScreen];
    [output writeInfo:@"Performance (samples=%lu)\n", (unsigned long)_samplesToTrack];

    const auto mainMetrics = [DEDebugPerformanceCommand metricsForFrameSamples:[_fpsView debugFrameSamples]];
    [output
      writeInfo:@"Main thread frames latency\n  %@", [DEDebugPerformanceCommand printableStringForMetrics:mainMetrics]];

    int runningMainComponents = 0;
    DERendererDebugMetrics mainComponentMetrics {
      .minFrameTime = CGFLOAT_MAX, // start with max so we get the minimum
      .sampleCount = UINT_MAX, // we report the minimum sample count, so start with max
    };

    DEEngineBridge *engineBridge = [self engineBridgeFromContext:context];
    std::vector<NSUInteger> artboardRenderersFrameCounts;

    engine->iterateDebugEvaluators([&](const ID evaluatorID, IDebugEvaluator *evaluator) {
      // Get all renderers for this Evaluator
      DRGlobalEvaluator *globalEvaluator = [DRGlobalEvaluator globalEvaluatorForEngine:engineBridge
                                                                           evaluatorID:evaluatorID
                                                                      analyticsManager:nullptr];
      [globalEvaluator.evaluator setDebugSampleLastXFrames:self->_samplesToTrack];

      DERendererDebugMetrics metrics =
        [DEDebugPerformanceCommand metricsForFrameSamples:[globalEvaluator.evaluator debugFrameSamples]];
      const auto evaluatorType = evaluator->evaluatorType();
      switch (evaluatorType) {
        case EvaluatorType::Primary: {
          if (metrics.isPaused) {
            [output writeWarning:@"Viewer renderer is paused"];
          } else {
            [output writeInfo:@"Viewer renderer frames latency\n  %@",
                              [DEDebugPerformanceCommand printableStringForMetrics:metrics]];
          }
          break;
        }
        case EvaluatorType::Stasis: {
          if (metrics.isPaused) {
            [output writeWarning:@"Artboard renderers are paused"];
          } else {
            [output writeInfo:@"Artboard renderers frames latency\n  %@",
                              [DEDebugPerformanceCommand printableStringForMetrics:metrics]];
          }
          break;
        }
        case EvaluatorType::Component: {
          if (!metrics.isPaused) {
            runningMainComponents += 1;
            mainComponentMetrics.isPaused = false;
            mainComponentMetrics.framesPerSecond += metrics.framesPerSecond; // averaged later
            mainComponentMetrics.avgFrameTime += metrics.avgFrameTime; // averaged later
            mainComponentMetrics.maxFrameTime = MAX(metrics.maxFrameTime, mainComponentMetrics.maxFrameTime);
            mainComponentMetrics.minFrameTime = MIN(metrics.minFrameTime, mainComponentMetrics.minFrameTime);
            mainComponentMetrics.sampleCount = MIN(metrics.sampleCount, mainComponentMetrics.sampleCount);
          }
          break;
        }
        default:
          DE_SWITCH_UNEXPECTED_VALUE_REPORT(EvaluatorType, evaluatorType);
          break;
      }
    });

    if (runningMainComponents) {
      mainComponentMetrics.avgFrameTime = mainComponentMetrics.avgFrameTime / runningMainComponents;
      mainComponentMetrics.framesPerSecond = mainComponentMetrics.framesPerSecond / runningMainComponents;
      [output writeInfo:@"Main components (%i running) frames latency\n  %@",
                        runningMainComponents,
                        [DEDebugPerformanceCommand printableStringForMetrics:mainComponentMetrics]];
    } else {
      [output writeWarning:@"No main component evaluation contexts running"];
    }

    [output writeNewLine];
    [output writeInfo:@"Total number of views in editor %ld",
                      (long)[self.editorViewController.view debug_recursiveSubviewCount]];

    [output writeNewLine];

    [output writeLine:@"Interact with the app to get performance samples."];
    [output writeNewLine];

    [output writeLine:@"median ms\tsample count\tinteraction"];

    const auto currentDocument = (DEDocument *)context.currentDocument;
    [output writeInfo:@"%d\t1\tORIGAMI_STUDIO.OPEN_DOCUMENT", (int)(currentDocument.debugDocumentTimeToOpen * 1000)];

    _nextUpdateTime = currentTick + kDEEngineInfoUpdateTime;
  }

  return DDebugCommandActionContinue;
}

- (void)terminateWithReason:(DDebugCommandTerminateReason)reason
                    context:(id<DDebugExecutionContext>)context
                     output:(id<DDebugConsoleOutput>)output
{
  [_fpsView removeFromSuperview];
  _fpsView = nil;
}

+ (DERendererDebugMetrics)metricsForFrameSamples:(std::deque<DRDebugFrameSample>)frameSamples
{
  DERendererDebugMetrics metrics = {
    .sampleCount = frameSamples.size(),
  };

  if (metrics.sampleCount) {
    metrics.isPaused = false;

    // Frame times
    metrics.minFrameTime = CGFLOAT_MAX;
    for (const auto &sample : frameSamples) {
      CGFloat frameTime = sample.frameTime * 1000.;
      metrics.avgFrameTime += frameTime; // averaged later
      metrics.minFrameTime = MIN(frameTime, metrics.minFrameTime);
      metrics.maxFrameTime = MAX(frameTime, metrics.maxFrameTime);
    }
    metrics.avgFrameTime = metrics.avgFrameTime / static_cast<double>(metrics.sampleCount);

    // Frames per second
    if (metrics.sampleCount > 1) {
      const CGFloat duration = (frameSamples.back().frameTimestamp - frameSamples.front().frameTimestamp);
      // Round the FPS because sometimes this can be very close to the next number and will
      // otherwise round down. This is especially true when we are running at 60 FPS but measurement
      // would make this 59.99 and show up as 59 FPS.
      metrics.framesPerSecond = static_cast<NSUInteger>(std::round((metrics.sampleCount - 1) / duration));
    }
  }

  return metrics;
}

+ (NSString *)printableStringForMetrics:(DERendererDebugMetrics)metrics
{
  return
    [NSString stringWithFormat:@"Frame Time (avg %0.2f ms, min %0.2f ms, max %0.2f ms) - FPS (avg %lu) - Samples (%lu)",
                               metrics.avgFrameTime,
                               metrics.minFrameTime,
                               metrics.maxFrameTime,
                               (unsigned long)metrics.framesPerSecond,
                               (unsigned long)metrics.sampleCount];
}

@end
