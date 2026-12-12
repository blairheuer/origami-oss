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

#import "DEDebugEngineInfoCommand.h"

#import <Engine/core/engine.h>
#import <Engine/evaluator/EvaluatorType.h>
#import <EngineBridge/DEEngineBridge.h>
#import <Model/DECanvasStateModel.h>
#import <Renderer/DRDisplayLink.h>
#import <Renderer/DREvaluator.h>
#import <Renderer/DRGlobalEvaluator.h>
#import <Renderer/DRRenderer.h>
#import <diamond/foundation/graph.h>

#import "NSColor+DebugConsole.h"

using namespace diamond::engine;

// We don't want to update this every run loop tick so define an update interval
static const NSTimeInterval kDEEngineInfoUpdateTime = .5; // 1/2 second

struct EngineDebugInfoCounts {
  NSUInteger builtins = 0;
  NSUInteger patches = 0;
  NSUInteger ports = 0;
  NSUInteger connections = 0;
};

@implementation DEDebugEngineInfoCommand {
  NSTimeInterval _nextUpdateTime;

  NSColor *_headingColor;
  NSColor *_subHeadingColor;
  NSColor *_detailsColor;
}

+ (DDebugCommandDefinition *)commandDefinition
{
  return [DDebugCommandDefinition
    definitionWithInvocationCommand:@"monitor-engine"
                               type:DDebugCommandTypeDocument
                        description:
                          @"Logs information about the engine including information about evaluation contexts."];
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  _headingColor = [NSColor yellowColor];
  _subHeadingColor = [NSColor lightGrayColor];
  _detailsColor = [NSColor orangeColor];
  return DDebugCommandActionContinue;
}

- (DDebugCommandAction)tickWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  NSTimeInterval currentTick = NSDate.timeIntervalSinceReferenceDate;
  if (currentTick > _nextUpdateTime) {
    // Update!
    [output clearScreen];

    // Get our engine
    const auto engine = [self engineFromContext:context];
    if (!engine) {
      return DDebugCommandActionTerminate;
    }
    EngineDebugInfoCounts counts = [self _engineDebugInfoCounts:engine];

    [output writeLine:[NSString stringWithFormat:@"Engine instance %p", engine.get()] withColor:_headingColor];
    [output writeInfo:@"builtins: %lu", counts.builtins];
    [output writeInfo:@"patches: %lu", counts.patches];
    [output writeInfo:@"ports: %lu", counts.ports];
    [output writeInfo:@"connections: %lu", counts.connections];

    // Use the default Evaluator to log state that applies to the entire engine
    const auto *debugEvaluator = [self debugEvaluatorWithContext:context];
    if (!debugEvaluator) {
      [output writeError:@"Engine is Unavailable"];
    } else if (debugEvaluator->paused()) {
      [output writeError:@"Engine is Paused"];
    } else {
      [output writeLine:@"Engine is Running" withColor:[NSColor greenColor]];
    }
    [output writeLine:@""];
    [output writeLine:@"Evaluation Contexts" withColor:_headingColor];
    [output writeCommand:
              @"Only one evaluation context should be primary. The primary evaluation context tells the evaluator"];
    [output writeCommand:@"to do things like record changed values or notify the editor of execution."];
    [output writeCommand:@"We only need these things to happen ONCE so the other evaluation contexts no-op instead."];
    [output writeLine:@""];

    // Find info about each Evaluator!
    engine->iterateDebugEvaluators([&](const ID evaluatorID, IDebugEvaluator *evaluator) {
      [output writeLine:[NSString stringWithFormat:@"Evaluator: %llu", evaluatorID] withColor:_subHeadingColor];

      // Get the type and log info about the Evaluator
      switch (evaluator->evaluatorType()) {
        case EvaluatorType::Primary:
          [output write:@"Primary"];
          [output write:@" This evaluator is powering the viewer" withColor:_detailsColor];
          break;
        case EvaluatorType::Stasis:
          [output write:@"Stasis"];
          break;
        case EvaluatorType::Component:
        default:
          break;
      }

      if (evaluatorID == DECanvasEvaluator) {
        [output write:@" This evaluator is powering ALL artboards in canvas" withColor:_detailsColor];
      }
      [output writeLine:@""];

      // Get all renderers for this Evaluator
      DEEngineBridge *engineBridge = [self engineBridgeFromContext:context];
      DRGlobalEvaluator *globalEvaluator = [DRGlobalEvaluator globalEvaluatorForEngine:engineBridge
                                                                           evaluatorID:evaluatorID
                                                                      analyticsManager:nullptr];
      for (id<DREvaluatorRenderer> renderer in
           [[DRDisplayLink sharedDisplayLink] _debugOnlyRenderersEvaluator:globalEvaluator.evaluator]) {
        [output write:[NSString stringWithFormat:@"   %@ is ", NSStringFromClass(renderer.class)]
            withColor:_subHeadingColor];
        if (renderer.paused) {
          [output write:@"Paused" withColor:[NSColor errorTextColor]];
        } else {
          [output write:@"Running" withColor:[NSColor greenColor]];
        }
        [output writeLine:@""];
      }

      // Write a line break after each Evaluator
      [output writeLine:@""];
    });

    _nextUpdateTime = currentTick + kDEEngineInfoUpdateTime;
  }

  return DDebugCommandActionContinue;
}

- (EngineDebugInfoCounts)_engineDebugInfoCounts:(const std::shared_ptr<const diamond::engine::IEngineDebugInfo> &)engine
{
  EngineDebugInfoCounts counts {
    .builtins = engine->builtinRegistry()->builtinCount(),
  };

  [self _computeCountsForPatch:*(engine->composition()->rootPatch()) debugInfoCounts:counts];

  return counts;
}

- (void)_computeCountsForPatch:(const diamond::engine::Patch &)patch debugInfoCounts:(EngineDebugInfoCounts &)counts
{
  counts.patches++;

  counts.ports += patch.inputs.size() + patch.outputs.size();
  counts.connections += patch.connections.size();

  for (const auto &subpatch : patch.subpatches) {
    [self _computeCountsForPatch:subpatch debugInfoCounts:counts];
  }
}

@end
