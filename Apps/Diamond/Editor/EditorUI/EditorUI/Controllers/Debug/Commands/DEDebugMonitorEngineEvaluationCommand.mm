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

#import "DEDebugMonitorEngineEvaluationCommand.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEModelController.h>
#import <Engine/core/engine.h>
#import <Engine/evaluation/EvalStatistics.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DEComposition.h>

using namespace diamond;

struct _EvalComputedStats {
  NSString *name;
  double evaluationTime;
  uint64_t instanceCount;
  uint64_t loopCount;
};

typedef NS_ENUM(NSInteger, _SortByField) {
  SortByFieldTime,
  SortByFieldInstances,
  SortByFieldLoops,
};

@implementation DEDebugMonitorEngineEvaluationCommand {
  NSTimeInterval _nextUpdateTime;
}

+ (DDebugCommandDefinition *)commandDefinition
{
  DDebugCommandDefinition *definition =
    [DDebugCommandDefinition definitionWithInvocationCommand:@"monitor-evaluation"
                                                        type:DDebugCommandTypeDocument
                                                 description:@"Shows statistics from engine evaluation."];
  [definition addArgumentWithType:DDebugArgumentTypeAny
                             name:@"layers"
                        shortName:@"l"
                         optional:YES
                      description:@"Just show layer info."];
  [definition addArgumentWithType:DDebugArgumentTypeAny
                             name:@"components"
                        shortName:@"c"
                         optional:YES
                      description:@"Just show component info."];
  [definition addArgumentWithType:DDebugArgumentTypeAny
                             name:@"builtins"
                        shortName:@"b"
                         optional:YES
                      description:@"Just show builtin info."];
  [definition addArgumentWithType:DDebugArgumentTypeString
                             name:@"sort"
                        shortName:@"s"
                         optional:YES
                      description:@"How to sort results: time (default), instances, or loops."];
  [definition addArgumentWithType:DDebugArgumentTypeNumber
                             name:@"interval"
                        shortName:@"i"
                         optional:YES
                      description:@"The interval in seconds in which to update results. Defaults to 1.0 second."];
  return definition;
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  // Start collecting statistics
  [self setShouldCollectStatistics:YES withContext:context];
  return DDebugCommandActionContinue;
}

- (DDebugCommandAction)tickWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  // Check that we can access the debug evaluator and stop if we cannot.
  const auto *debugEvaluator = [self debugEvaluatorWithContext:context];
  if (!debugEvaluator) {
    return DDebugCommandActionTerminate;
  }

  const auto statistics = debugEvaluator->statistics();

  NSTimeInterval currentTick = NSDate.timeIntervalSinceReferenceDate;
  if (!statistics.enabled) {
    // Skip until we get statistics back from engine.
  } else if (currentTick > _nextUpdateTime) {
    // Determine what to show
    BOOL showLayers = [context hasValueForArgument:@"layers"];
    BOOL showComponents = [context hasValueForArgument:@"components"];
    BOOL showBuiltins = [context hasValueForArgument:@"builtins"];
    // If nothing specified, show everything.
    if (!showLayers && !showComponents && !showBuiltins) {
      showLayers = YES;
      showComponents = YES;
      showBuiltins = YES;
    }

    // Determine how to sort
    _SortByField sortByField = _SortByField::SortByFieldTime;
    if (NSString *sortByString = [context readArgument:@"sort"]) {
      if ([sortByString isEqualToString:@"time"]) {
        sortByField = _SortByField::SortByFieldTime;
      } else if ([sortByString isEqualToString:@"instances"]) {
        sortByField = _SortByField::SortByFieldInstances;
      } else if ([sortByString isEqualToString:@"loops"]) {
        sortByField = _SortByField::SortByFieldLoops;
      } else {
        [output writeError:@"Invalid sorting option: %@.", sortByString];
        return DDebugCommandActionTerminate;
      }
    }

    // Compute update interval
    NSTimeInterval updateInterval = [context readArgumentAsNumber:@"interval"] ?: 1.0;

    // Update!
    [output clearScreen];
    [output writeLine:@"Monitor Evaluation"];
    [output writeNewLine];

    // Layers
    if (showLayers) {
      [output writeLine:@"Layers"];
      [output writeInfo:@" * Total Layer Count: %llu", statistics.totalLayerCount];
      [output writeNewLine];
    }

    // Components
    if (showComponents) {
      std::vector<_EvalComputedStats> componentStats;
      componentStats.reserve(statistics.componentStatistics.size());
      uint64_t componentInstanceCount = 0;
      uint64_t componentLoopCount = 0;

      DEComposition *composition = self.modelController.composition;
      for (const auto &pair : statistics.componentStatistics) {
        NSString *prototype = toNSString(pair.first);
        DEComponent *component = [composition documentComponentWithPrototype:prototype]
          ?: [composition externalComponentWithPrototype:prototype].component;
        if (!component) {
          // This must be an external component dependency which will not be useful,
          // since it is also captured in the external component itself.
          continue;
        }
        const auto &stats = pair.second;
        componentStats.push_back({
          .name = component.name ?: prototype,
          .evaluationTime = stats.evaluationTime,
          .instanceCount = stats.instanceCount,
          .loopCount = stats.loopCount,
        });
        componentInstanceCount += stats.instanceCount;
        componentLoopCount += stats.loopCount;
      }
      [output writeLine:[NSString stringWithFormat:@"Components: (instances=%llu, loops=%llu)",
                                                   componentInstanceCount,
                                                   componentLoopCount]];
      [self outputStats:componentStats withOutput:output usingSortField:sortByField];
    }

    // Builtins
    if (showBuiltins) {
      std::vector<_EvalComputedStats> builtinStats;
      builtinStats.reserve(statistics.builtinStatistics.size());
      uint64_t builtinInstanceCount = 0;
      uint64_t builtinLoopCount = 0;
      double builtinEvaluationTime = 0;

      const auto builtinRegistry = [self engineFromContext:context]->builtinRegistry();
      for (const auto &pair : statistics.builtinStatistics) {
        const auto *prototype = builtinRegistry->builtin(pair.first);
        NSString *name = prototype ? toNSString(prototype->patches().front().name)
                                   : [NSString stringWithFormat:@"Builtin<%hu>", pair.first];
        const auto &stats = pair.second;
        builtinStats.push_back({
          .name = name,
          .evaluationTime = stats.evaluationTime,
          .instanceCount = stats.instanceCount,
          .loopCount = stats.loopCount,
        });
        builtinInstanceCount += stats.instanceCount;
        builtinLoopCount += stats.loopCount;
        builtinEvaluationTime += stats.evaluationTime;
      }
      [output writeLine:[NSString stringWithFormat:@"Builtins: (time=%0.3fms, instances=%llu, loops=%llu)",
                                                   builtinEvaluationTime,
                                                   builtinInstanceCount,
                                                   builtinLoopCount]];
      [self outputStats:builtinStats withOutput:output usingSortField:sortByField];
    }

    _nextUpdateTime = currentTick + updateInterval;
  }

  return DDebugCommandActionContinue;
}

- (void)outputStats:(std::vector<_EvalComputedStats>)stats
         withOutput:(id<DDebugConsoleOutput>)output
     usingSortField:(_SortByField)sortField
{
  std::sort(stats.begin(), stats.end(), [sortField](const _EvalComputedStats &a, const _EvalComputedStats &b) {
    switch (sortField) {
      case SortByFieldTime:
        return a.evaluationTime > b.evaluationTime;
      case SortByFieldInstances:
        return a.instanceCount > b.instanceCount;
      case SortByFieldLoops:
        return a.loopCount > b.loopCount;
      default:
        DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(_SortByField, sortField);
    }
  });
  for (const auto &stat : stats) {
    [output writeInfo:@" * %@: %0.3fms %llu %llu", stat.name, stat.evaluationTime, stat.instanceCount, stat.loopCount];
  }
  [output writeNewLine];
}

- (void)terminateWithReason:(DDebugCommandTerminateReason)reason
                    context:(id<DDebugExecutionContext>)context
                     output:(id<DDebugConsoleOutput>)output
{
  // Stop collecting statistics
  [self setShouldCollectStatistics:NO withContext:context];
}

- (void)setShouldCollectStatistics:(BOOL)shouldCollectStatistics withContext:(id<DDebugExecutionContext>)context
{
  if (auto *const debugEvaluator = [self debugEvaluatorWithContext:context]) {
    debugEvaluator->setShouldCollectStatistics(shouldCollectStatistics);
  }
}

@end
