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

#import "DEDebugMonitorLayersCommand.h"

#import <sstream>

#import <Engine/core/engine.h>
#import <Engine/evaluator/IEditorBridgeEvaluator.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <diamond/foundation/PatchIndexPath.h>
#import <diamond/foundation/render_layer_enums_generated.h>

using namespace diamond::engine;

// We don't want to update this every run loop tick so define an update interval
static const NSTimeInterval kDEMonitorLayersUpdateTime = .5; // 1/2 second

@implementation DEDebugMonitorLayersCommand {
  NSTimeInterval _nextUpdateTime;
}

+ (DDebugCommandDefinition *)commandDefinition
{
  return [DDebugCommandDefinition definitionWithInvocationCommand:@"monitor-layers"
                                                             type:DDebugCommandTypeDocument
                                                      description:@"Logs information about layers."];
}

static void printHierarchy(id<DDebugConsoleOutput> output,
                           const RenderLayerHierarchy &hierarchy,
                           const RenderState &renderState,
                           const NSUInteger indent = 0,
                           const bool isMask = false)
{
  // Masked layers
  for (const auto &maskedHierarchy : hierarchy.maskedLayers) {
    printHierarchy(output, maskedHierarchy, renderState, indent + 1, true);
  }

  // This layer
  NSString *prefix = @"";
  if (indent) {
    // Put the sublayer or mask indicator
    if (isMask) {
      prefix = [prefix stringByAppendingString:@"m "];
    } else {
      prefix = [prefix stringByAppendingString:@"- "];
    }
    // If more than one level of ident, add more spacing for it
    if (indent > 1) {
      prefix = [[@"" stringByPaddingToLength:((indent - 1) * 2) withString:@" "
                             startingAtIndex:0] stringByAppendingString:prefix];
    }
  }

  NSString *type = @"UnknownLayerType";
  NSString *statusIndicators = @"";
  BOOL hasWarning = NO;
  {
    const auto &renderLayer = renderState.getLayerMustCheckIfValid(hierarchy.layerPath);
    if (renderLayer.isValid()) {
      type = diamond::toNSString(std::string(EnumNameRenderLayerType(renderLayer.type)));

      // Show [HIDDEN] if the layer is disabled by user
      if (!renderLayer.enable) {
        statusIndicators = [statusIndicators stringByAppendingString:@" [HIDDEN]"];
        hasWarning = YES;
      }

      // Show [CULLED] if the layer was culled by occlusion optimization
      if (renderLayer.isOcclusionCulled) {
        statusIndicators = [statusIndicators stringByAppendingString:@" [CULLED]"];
        hasWarning = YES;
      }
    }
  }

  std::ostringstream stream;
  stream << hierarchy.layerPath;
  std::string layerPathString = stream.str();

  if (hasWarning) {
    [output writeLine:[NSString stringWithFormat:@"%@%@ %s%@", prefix, type, layerPathString.c_str(), statusIndicators]
            withColor:[NSColor redColor]];
  } else {
    [output writeInfo:@"%@%@ %s", prefix, type, layerPathString.c_str()];
  }

  // Sublayers
  for (const auto &sublayerHierarchy : hierarchy.sublayers) {
    printHierarchy(output, sublayerHierarchy, renderState, indent + 1);
  }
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
      [output writeError:@"Unable to attach to engine."];
      return DDebugCommandActionTerminate;
    }

    // Get the render state
    const auto *evaluator = engine->editorBridgeEvaluator(DefaultEvaluatorID);
    if (!evaluator) {
      [output writeError:@"Unable to get editor bridge evaluator for evaluator in engine."];
      return DDebugCommandActionTerminate;
    }

    const auto renderState = evaluator->renderState();

    [output writeCommand:@"Monitoring layers..."];
    printHierarchy(output, renderState.rootHierarchy(), renderState);

    _nextUpdateTime = currentTick + kDEMonitorLayersUpdateTime;
  }

  return DDebugCommandActionContinue;
}

@end
