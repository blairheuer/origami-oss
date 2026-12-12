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

#import "DEDebugMonitorEngineExecutionCommand.h"

#import <Engine/core/IStaticValueProvider.h>
#import <Engine/core/engine.h>
#import <Engine/execution/ExecComponent.h>
#import <Engine/execution/ExecComponentInstance.h>
#import <Engine/execution/ExecComposition.h>
#import <Engine/execution/ExecExternalComponent.h>
#import <Engine/execution/ExecPatchInstance.h>
#import <Engine/execution/ExecRoot.h>
#import <EngineBridge/DEEngineBridge.h>
#import <EngineTypeAdapter/objc_interop.h>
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

@implementation DEDebugMonitorEngineExecutionCommand {
  NSTimeInterval _nextUpdateTime;
}

+ (DDebugCommandDefinition *)commandDefinition
{
  auto definition =
    [DDebugCommandDefinition definitionWithInvocationCommand:@"monitor-execution"
                                                        type:DDebugCommandTypeDocument
                                                 description:@"Logs information about the engine execution."];
  [definition addArgumentWithType:DDebugArgumentTypeString
                             name:@"prototype"
                        shortName:@"p"
                         optional:YES
                      description:@"Specify the prototype for a component to monitor only that component."];
  return definition;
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

    // Get the execComposition and show info.
    const auto &execComposition = engine->execComposition();
    if (!execComposition) {
      [output writeError:@"There is no execComposition. Make sure to enable engine normalization."];
      return DDebugCommandActionTerminate;
    }

    [output writeInfo:@"ExecComposition: %p", execComposition.get()];

    // Enumerate all the patch containers to display info about them.
    BOOL printed = NO;
    NSString *onlyMatchingPrototype = [context readArgument:@"prototype"];
    execComposition->debugEnumerateAllPatchContainers(
      [&output, &onlyMatchingPrototype, &printed](std::shared_ptr<const ExecPatchContainer> patchContainer) {
        printed = printExecPatchContainer(patchContainer, output, onlyMatchingPrototype) || printed;
      });

    // If filtering on a prototpye, make sure we found it.
    if (onlyMatchingPrototype != nil && !printed) {
      [output writeError:@"Unable to find component with prototype: %@", onlyMatchingPrototype];
      return DDebugCommandActionTerminate;
    }

    _nextUpdateTime = currentTick + kDEEngineInfoUpdateTime;
  }

  return DDebugCommandActionContinue;
}

static NSString *staticValueCount(const std::shared_ptr<const ExecPatchContainer> &container)
{
  if (const auto staticValueProvider = container->staticValueProvider()) {
    return [NSString stringWithFormat:@"%lu", staticValueProvider->staticValueCount()];
  } else {
    return @"no static value provider";
  }
}

static BOOL printExecPatchContainer(std::shared_ptr<const ExecPatchContainer> container,
                                    id<DDebugConsoleOutput> output,
                                    NSString *onlyMatchingPrototype)
{
  if (auto root = std::dynamic_pointer_cast<const ExecRoot>(container)) {
    // Skip root if filtering on a component prototype.
    if (onlyMatchingPrototype != nil) {
      return NO;
    }
    // Root
    [output writeInfo:@"* Root"];
    [output increaseIndent];
    [output writeInfo:@"- subpatch count: %lu", container->subpatches().size()];
    [output writeInfo:@"- static value count: %@", staticValueCount(container)];
    [output decreaseIndent];
  } else if (auto externalComponent = std::dynamic_pointer_cast<const ExecExternalComponent>(container)) {
    NSString *prototype = diamond::toNSString(externalComponent->prototype());
    // Skip if filtering on a component prototype and this is not it.
    if (onlyMatchingPrototype != nil && ![prototype isEqualToString:onlyMatchingPrototype]) {
      return NO;
    }
    // Component
    [output writeInfo:@"* ExternalComponent"];
    [output increaseIndent];
    [output writeInfo:@"- prototype: %@", prototype];
    [output writeInfo:@"- identifier: %llu", externalComponent->identifier()];
    [output writeInfo:@"- subpatch count: %lu", container->subpatches().size()];
    [output writeInfo:@"- static value count: %@", staticValueCount(container)];
    {
      // Find all the external components referenced in the component by looking at the subpatches.
      folly::F14FastSet<diamond::engine::ComponentReference> dependencies;
      for (const auto &subpatch : externalComponent->subpatches()) {
        if (const auto *const componentInstance = subpatch->asComponentInstance()) {
          if (const auto &componentReference = componentInstance->componentReference();
              componentReference.isExternalComponent()) {
            dependencies.emplace(componentReference);
          }
        }
      }
      [output writeInfo:@"- dependency count: %lu", dependencies.size()];
    }
    [output decreaseIndent];
  } else if (auto component = std::dynamic_pointer_cast<const ExecComponent>(container)) {
    NSString *prototype = diamond::toNSString(component->prototype());
    // Skip if filtering on a component prototype and this is not it.
    if (onlyMatchingPrototype != nil && ![prototype isEqualToString:onlyMatchingPrototype]) {
      return NO;
    }
    // Component
    [output writeInfo:@"* Component"];
    [output increaseIndent];
    [output writeInfo:@"- prototype: %@", prototype];
    [output writeInfo:@"- identifier: %llu", component->identifier()];
    [output writeInfo:@"- subpatch count: %lu", container->subpatches().size()];
    [output writeInfo:@"- static value count: %@", staticValueCount(container)];
    [output decreaseIndent];
  } else {
    // Skip unknown if filtering on a component prototype.
    if (onlyMatchingPrototype != nil) {
      return NO;
    }
    // Unknown
    [output writeError:@"* Unknown PatchContainer"];
  }

  return YES;
}

@end
