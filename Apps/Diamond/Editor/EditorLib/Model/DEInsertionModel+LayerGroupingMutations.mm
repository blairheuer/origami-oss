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

#import "DEInsertionModel+LayerGroupingMutations.h"

#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DECanvasLayerModel.h>
#import <EditorLib/DECanvasProperty.h>
#import <EditorLib/DECanvasPropertyValues.h>
#import <EditorLib/DEEditorFocus+Constructors.h>
#import <EditorLib/DEEditorFocus+Mutations.h>
#import <EditorLib/DELayer+VisualLayout.h>
#import <EditorLib/DELayout.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorLib/DERendererInspector+Utils.h>
#import <EditorLib/DESmartGroupingWithLayout.h>
#import <EditorLib/DEVisualLayoutValuesToEngine.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEConnectionModel+Utils.h>
#import <Model/DEIdentifier.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchAndValuesModel+Mutations.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortBindingsState.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <Renderer/DRConversions.h>
#import <Renderer/DREditingLayerInfo.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <diamond/core/gated_defines.h>
#import <diamond/foundation/builtins.h>
#import <diamond/foundation/types.h>

#import "DEInsertionModel+LayoutMutations.h"
#import "DEInsertionModel+Mutations.h"
#import "DEPatchLibrary.h"

NS_ASSUME_NONNULL_BEGIN

// Helper struct to return information regarding the group size/offset information
// In the case of artboards, we will actually have a different render parent than our parent in terms of layer hierarchy.
// So we need to make sure we have both available. In many cases they will be the same identifier
typedef struct {
  CGRect frame = CGRectZero;
  CGPoint anchor = CGPointZero;
  CGPoint topLeftMostLayerOrigin = CGPointZero;
  DEIdentifier parentIdentifier = DEIdentifierInvalid;
  DEIdentifier renderParentIdentifier = DEIdentifierInvalid;
  BOOL groupIsMaskedToParent = NO;
} DEGroupLayerInfo;

@implementation DEInsertionModel (LayerGroupingMutations)

#pragma mark - Helper Functions

+ (BOOL)ancestorLayerIsAlsoBeingGrouped:(DEIdentifier)layerId
                     layersBeingGrouped:(NSArray<NSNumber *> *)layersBeingGrouped
                                  patch:(DEPatchContainer *)patch
{
  DELayer *current = [patch.layerHierarchy find:layerId];
  while (current.identifier != DEIdentifierInvalid) {
    current = [patch.layerHierarchy findParentOfLayerWithIdentifier:current.identifier];
    // Is this ancestor also being grouped?
    if ([layersBeingGrouped containsObject:@(current.identifier)]) {
      return YES;
    }
  }
  return NO;
}

// Check if we are in a layer macro. If we are and we are grouping the first child then we actually need to
// pass the component identifier as this is what the renderer is looking for
+ (DEIdentifier)identifierForLayerIdentifier:(DEIdentifier)layerIdentifier inPatch:(DEPatchContainer *)patch
{
  if ([patch.layerHierarchy.root.sublayers.firstObject identifier] == layerIdentifier &&
      patch.layerHierarchy.root.sublayers.count > 0 && patch.builtin == (DEIdentifier)diamond::engine::Builtin::LAYER) {
    return patch.identifier;
  }
  return layerIdentifier;
}

+ (DEGroupLayerInfo)layerGroupInfoForLayers:(NSArray<NSNumber *> *)layerIds
                                 screenSize:(CGSize)screenSize
                                      patch:(DEPatchContainer *)patch
                          rendererInspector:(DERendererInspector *)rendererInspector
                            graphPortValues:(NSDictionary *)graphPortValues
                             fitToContainer:(BOOL)fitToContainer
{
  // First calculate the union of all the layer bounds.
  // Keep track of the top-left most layer as we will use this to offset all the other layer positions
  // Keep track of the furthest parent offset
  CGRect groupRect = CGRectNull;
  CGPoint groupAnchor = CGPointZero;
  CGPoint topLeftMostLayerOrigin = {CGFLOAT_MAX, CGFLOAT_MAX};
  DEIdentifier groupParentIdentifier = DEIdentifierInvalid;
  DEIdentifier renderParentIdentifier = DEIdentifierInvalid;
  BOOL isMasked = NO;

  DEIdentifier highestLayerInHierarchy = [patch.layerHierarchy findHighestLayerIn:layerIds].identifier;

  // Helper block to work out that given a selected masked layer are we also grouping the layer that it's masked to?
  BOOL (^groupAlsoIncludesMaskLayer)(DEIdentifier maskedLayerIdentifier) = ^(DEIdentifier maskedLayerIdentifier) {
    for (NSNumber *identifier in layerIds) {
      if (identifier.deIdentifierValue == maskedLayerIdentifier) {
        continue;
      }
      DELayer *modelForIdentifier = [patch.layerHierarchy find:identifier.deIdentifierValue];
      // If we find the masked layer inside of this layer hierarchies masked layer then return YES
      if ([modelForIdentifier.maskedLayers de_firstObjectPassingTest:^BOOL(DELayer *obj, NSUInteger idx, BOOL *stop) {
            return obj.identifier == maskedLayerIdentifier;
          }]) {
        return YES;
      }
    }
    return NO;
  };

  // Enumerate all the selected layer patches
  for (NSNumber *identifier in layerIds) {
    // If this is the highest layer in the hierarchy then grab the parent identifier as this will be where the group belongs
    if (identifier.deIdentifierValue == highestLayerInHierarchy) {
      DELayer *current = [patch.layerHierarchy find:identifier.deIdentifierValue];

      // First see if we are masked and use that as our parent if we are. If not then find our actual parent
      DELayer *maskOfCurrent = [patch.layerHierarchy findMaskOfLayerWithIdentifier:current.identifier];
      if (maskOfCurrent && !groupAlsoIncludesMaskLayer(identifier.deIdentifierValue)) {
        groupParentIdentifier = maskOfCurrent.identifier;
        renderParentIdentifier = groupParentIdentifier;
        isMasked = YES;
      } else {
        DELayer *parent = [patch.layerHierarchy findParentOfLayerWithIdentifier:current.identifier];
        groupParentIdentifier = parent.identifier;
        renderParentIdentifier = [rendererInspector findParentOfLayerWithIdentifier:current.identifier];
      }
    }

    DEPatchInstance *model = [patch findPatchWithIdentifier:identifier.deIdentifierValue];
    DEReportMustFixIfNil(model, @"Patch with id:%llu not found", identifier.deIdentifierValue);
    DEIdentifier modelToMeasureIdentifier = DEIdentifierInvalid;

    // Color/Gradient fills have slightly special behavior in that thier intrinsic size should be the parent they are filling
    if ([model.prototype isEqualToString:DEPatchPrototypeColorFill] ||
        [model.prototype isEqualToString:DEPatchPrototypeGradientFill]) {
      DELayer *colorFillHierarchy = [patch.layerHierarchy find:model.identifier];
      if (colorFillHierarchy) {
        DELayer *parentOfColorFill =
          [patch.layerHierarchy findParentOfLayerWithIdentifier:colorFillHierarchy.identifier];
        if (parentOfColorFill) {
          modelToMeasureIdentifier = parentOfColorFill.identifier;
        }
      }
    } else {
      modelToMeasureIdentifier = model.identifier;
    }

    // If we have an invalid identifier (or it's the current container root identifier) then don't include this model in measurement
    CGRect boundingRectOfLayer = {.size = screenSize};
    if (modelToMeasureIdentifier != patch.identifier) {
      boundingRectOfLayer = [rendererInspector
        boundingRectForLayerPatch:[self identifierForLayerIdentifier:modelToMeasureIdentifier inPatch:patch]
                        loopIndex:0];
    }
    // Update our top/left most layer offset if smaller
    topLeftMostLayerOrigin.x = MIN(topLeftMostLayerOrigin.x, boundingRectOfLayer.origin.x);
    topLeftMostLayerOrigin.y = MIN(topLeftMostLayerOrigin.y, boundingRectOfLayer.origin.y);

    // Update the bounding rect of our group
    groupRect = CGRectIsNull(groupRect) ? boundingRectOfLayer : CGRectUnion(groupRect, boundingRectOfLayer);
  }

  if (fitToContainer) {
    topLeftMostLayerOrigin = groupRect.origin;

    if (groupParentIdentifier == DEIdentifierInvalid) {
      // If the parent is the root, size to the screen and use top/left anchor.
      groupRect = (CGRect) {.size = screenSize};
      groupAnchor = {0, 0};
    } else {
      // Otherwise, size to the parent layer and use its anchor.
      groupRect = [rendererInspector boundingRectForLayerPatch:groupParentIdentifier loopIndex:0];

      DEPatchInstance *groupParent = [patch findPatchWithIdentifier:groupParentIdentifier];
      if (groupParent) {
        DEPortModel *anchorPort = [groupParent findInputPortWithTag:DELayerPortTag::Anchor];
        DEValue *anchor = graphPortValues[@(anchorPort.identifier)];
        if (anchorPort && anchor) {
          DEFloatVec2 anchorValue = anchor.floatVec2Value;
          groupAnchor = {anchorValue.x, anchorValue.y};
        }
      }
    }
  }

  return (DEGroupLayerInfo) {
    .frame = groupRect,
    .anchor = groupAnchor,
    .topLeftMostLayerOrigin = topLeftMostLayerOrigin,
    .parentIdentifier = groupParentIdentifier,
    .renderParentIdentifier = renderParentIdentifier,
    .groupIsMaskedToParent = isMasked,
  };
}

+ (DEPortModel *)portModelToConnectOffsetPatchForBindingPatch:(DEPatchInstance *)bindingPatchModel
{
  return bindingPatchModel.prototype == DEPatchPrototypeCombiner
    ? [bindingPatchModel findInputPortWithTag:DECombinerPortTagValue]
    : bindingPatchModel.firstVisibleInputPort;
}

+ (DEFloatVec4)offsetForVector4:(DEFloatVec4)a b:(DEFloatVec4)b
{
  return (DEFloatVec4) {-(a.x - b.x), -(a.y - b.y), -(a.z - b.z), -(a.w - b.w)};
}

- (DEInsertionModel *)insertionModelWithInsertOffsetBindingForPort:(DEPortModel *)inputPort
                                                existingConnection:(DEConnectionModel *)connection
                                                  currentContainer:(DEPatchContainer *)patch
                                                      patchLibrary:(DEPatchLibrary *)patchLibrary
                                                     mutableValues:(NSMutableDictionary *)mutableValues
                                                       offsetValue:(DEValue *)value
{
  DEPatchInstance *patchBeforeOffset = [patch findPatchWithIdentifier:connection.fromPatch];
  DEPatchInstance *offsetModel = [[patchLibrary variantPatchForPrototype:DEPatchPrototypeAdd
                                                            withPortType:inputPort.typeInfo.type
                                                       preferPortSubtype:inputPort.typeInfo.subtype] newUniqueInstance]
                                   .instance;
  offsetModel = [offsetModel
    modelByChangingName:NSLocalizedString(@"Grouping Offset", @"Title of offset patch inserted when grouping layers")];
  offsetModel = [offsetModel modelWithPosition:(DEPatchPosition) {patchBeforeOffset.editorData.position.x +
                                                                    10, // Try and find a sane position for this patch
                                                                  patchBeforeOffset.editorData.position.y}];

  patch = [patch modelByAddingPatch:offsetModel];

  // Remove the old connection, add 2 new ones joining the offset model into the chain
  patch = [patch modelByDeletingConnection:connection];
  DEConnectionModel *beforeBindingToOffset = [DEConnectionModel modelWithFromPortIdentifier:connection.fromPort
                                                                          ofPatchIdentifier:connection.fromPatch
                                                                           toPortIdentifier:offsetModel.firstInputPortID
                                                                          ofPatchIdentifier:offsetModel.identifier];
  DEConnectionModel *offsetToBinding = [DEConnectionModel modelWithFromPortIdentifier:offsetModel.firstOutputPortID
                                                                    ofPatchIdentifier:offsetModel.identifier
                                                                     toPortIdentifier:connection.toPort
                                                                    ofPatchIdentifier:connection.toPatch];
  patch = [patch modelByAddingConnection:beforeBindingToOffset];
  patch = [patch modelByAddingConnection:offsetToBinding];
  mutableValues[@([offsetModel.inputs.lastObject identifier])] = value;
  return [[self insertionModelWithPatch:patch]
    insertionModelWithFocus:[self.focus focusWithSelectedPatches:[self.focus.selectedPatches
                                                                   arrayByAddingObject:@(offsetModel.identifier)]]];
}

#pragma mark - Main Grouping Function

// Helper method to reset certain layout props (such as "Grow") when grouping layers into a new group without layout enabled
- (DEInsertionModel *)_removeLayoutSpecificPropsForGroupedLayers:(NSArray<NSNumber *> *)layerIds
                                                  insertionModel:(DEInsertionModel *)insertionModel
                                         propertyValuesInterface:(id<DECanvasPropertyValuesInterface>)propValuesImpl
                                                   bindingsState:(DEPortBindingsState *)bindingsState
                                               rendererInspector:(DERendererInspector *)rendererInspector
{
  using namespace diamond::engine;

  NSMutableDictionary<NSNumber *, DEValue *> *values = [insertionModel.values ?: @{} mutableCopy];

  for (NSNumber *identifierValue in layerIds) {
    DEIdentifier identifier = identifierValue.deIdentifierValue;

    DECanvasLayerModel *model = [propValuesImpl canvasLayerModelForIdentifier:identifier];
    if (!model) {
      DEReportMustFix(@"Could not find model from identifier:%llu", identifier);
      continue;
    }

    // Do we have a size property? If not we can skip this layer
    if (!model.sizeProperty) {
      continue;
    }

    DEPortBindingModel *bindingModel = [bindingsState bindingForLayerPort:model.sizeProperty.layerPort.identifier
                                                                  onPatch:model.identifier];
    if (bindingModel) { /* Binding */
      // We are bound to the entire port so we don't want to change anything here
      if (bindingModel.isBoundToEntirePort) {
        continue;
      }

      // Ok we have a binding for some components so work out what axis we can set
      DEPatchInstance *foundPatch = [insertionModel.patch findPatchWithIdentifier:model.identifier];
      DEReportMustFixIfNil(foundPatch, @"Expected to find a patch model for this layer being grouped");
      CGRect calculatedSize = [rendererInspector boundingRectForLayerPatch:model.identifier loopIndex:0];

      // Update any axis that aren't bound
      for (NSUInteger i = 0; i < DEValueTypeNumberOfComponents(DEValueType::DIMENSION_VEC2); i++) {
        if ([bindingModel componentBound:i]) {
          continue;
        }

        // Update this axis
        DEPortModel *port = [bindingModel portForComponent:i];
        DEValue *setValue = [propValuesImpl valueForPort:port ofPatch:foundPatch];

        // We expect a single dimension here
        if (setValue && setValue.type == DEValueType::DIMENSION) {
          Dimension dimension = setValue.dimensionValue;
          if (dimension.type == DimensionType::GROW) {
            CGFloat sizeForDimension = i == 0 ? calculatedSize.size.width : calculatedSize.size.height;
            values[@(port.identifier)] = [DEValue valueWithDimension:DimensionMake(sizeForDimension)];
          }
        }
      }
    } else { /* No binding */
      DEValue *setValue = [propValuesImpl valueFromProperty:model.sizeProperty];

      // Ensure this is a dimension vector - if not we will skip for now
      if (setValue && setValue.type == DEValueType::DIMENSION_VEC2) {
        DimensionVec2 vec2 = setValue.dimensionVec2Value;
        CGRect calculatedSize = [rendererInspector boundingRectForLayerPatch:model.identifier loopIndex:0];

        // Remove GROW from layout props
        // Make sure we only update if either (or both) dimensions are set to grow
        if (vec2.x.type == DimensionType::GROW || vec2.y.type == DimensionType::GROW) {
          if (vec2.x.type == DimensionType::GROW) {
            vec2.x = DimensionMake(calculatedSize.size.width);
          }
          if (vec2.y.type == DimensionType::GROW) {
            vec2.y = DimensionMake(calculatedSize.size.height);
          }
          values[@(model.sizeProperty.layerPort.identifier)] = [DEValue valueWithDimensionVec2:vec2];
        }
      }
    }
  }

  // If we've made any changes
  if (![values isEqualToDictionary:insertionModel.values]) {
    insertionModel = [insertionModel insertionModelWithValues:values];
  }
  return insertionModel;
}

- (DEInsertionModel *)_updateCoordinatesOfGroupedLayers:(NSArray<NSNumber *> *)layerIds
                                         insertionModel:(DEInsertionModel *)insertionModel
                                              groupInfo:(DEGroupLayerInfo)groupInfo
                                           patchLibrary:(DEPatchLibrary *)patchLibrary
                                propertyValuesInterface:(id<DECanvasPropertyValuesInterface>)propValuesImpl
                                          bindingsState:(DEPortBindingsState *)bindingsState
                                         fitToContainer:(BOOL)fitToContainer
                                      skipRepositioning:(BOOL)skipRepositioning
{
  DEPatchContainer *newRoot = insertionModel.patch;

  NSMutableDictionary<NSNumber *, DEValue *> *mutableValues = insertionModel.values.mutableCopy;
  const CGSize groupSize = groupInfo.frame.size;

  // If all the layers do not have the same parent, then we must adjust them to make them appear as if they did not move.
  for (NSNumber *identifierValue in layerIds) {
    DEIdentifier identifier = identifierValue.deIdentifierValue;

    // If a layer higher up the hierarchy is also being grouped then we should skip this child layer as its position will still be valid
    if ([self.class ancestorLayerIsAlsoBeingGrouped:identifier layersBeingGrouped:layerIds patch:self.patch]) {
      continue;
    }

    // If we are sizing to the parent and this layer is within the parent, then we do not need to adjust it.
    if (fitToContainer) {
      DELayer *layerParent = [self.patch.layerHierarchy findParentOfLayerWithIdentifier:identifier];
      DEReportMustFixIfTrue(
        !layerParent || layerParent.isTopLevelHierarchy, @"Couldn't find a parent of layer with id:%llu", identifier);
      if (layerParent.identifier == groupInfo.parentIdentifier) {
        continue;
      }
    }

    DECanvasLayerModel *model = [propValuesImpl canvasLayerModelForIdentifier:identifier];
    if (!model) {
      DEReportMustFix(@"Could not find model from identifier:%llu", identifier);
      continue;
    }

    // If we don't have a position port, then there is nothing to update.
    if (!model.positionProperty) {
      continue;
    }

    CGPoint anchor = CGPointZero;
    if (model.anchorProperty) {
      DEValue *anchorValue = [propValuesImpl valueFromProperty:model.anchorProperty];
      anchor = (CGPoint) {anchorValue.floatVec2Value.x, anchorValue.floatVec2Value.y};
    }

    // Find the current position of this layer
    DEValue *positionValue = [propValuesImpl valueFromProperty:model.positionProperty];

    // If we don't have a current value or the value we have is not an expected type then we shouldn't touch this layer
    if (!positionValue || positionValue.type > DEValueType::VEC4) {
      continue;
    }

    // Offset the frame in screen coordinates
    DEIdentifier identifierToMeasure = [self.class identifierForLayerIdentifier:model.identifier inPatch:self.patch];
    CGRect currentFrame =
      [propValuesImpl layerInfoForEditingForLayerPatch:identifierToMeasure loopIndex:0].boundingRectInRoot;

    if (!skipRepositioning) {
      CGPoint groupOffsetPosition = {currentFrame.origin.x - groupInfo.topLeftMostLayerOrigin.x,
                                     currentFrame.origin.y - groupInfo.topLeftMostLayerOrigin.y};

      // Convert back to our coordinate system.
      CGPoint newPosition =
        DRConvertPositionFromCA(groupOffsetPosition, anchor, currentFrame.size, groupSize, CGPointZero);
      positionValue =
        [DEValue valueWithFloatVec3:(DEFloatVec3) {newPosition.x, newPosition.y, positionValue.floatVec3Value.z}];
    }

    // Check if this port is bound
    DEPortBindingModel *bindingModel = [bindingsState bindingForLayerPort:model.positionProperty.layerPort.identifier
                                                                  onPatch:model.identifier];
    if (bindingModel) {
      // Are we bound to the whole port?
      if (bindingModel.isBoundToEntirePort) {
        DEBuiltinInstance *bindingPatch = [bindingModel patchRepresentingBindingForEntirePort];
        DEPortModel *inputPort = [self.class portModelToConnectOffsetPatchForBindingPatch:bindingPatch];
        DEConnectionModel *connectionFromBinding = [self.patch findConnectionToInputPort:inputPort.identifier];
        if (!connectionFromBinding) {
          // Yay, just set the value on the binding patch
          mutableValues[@(inputPort.identifier)] = positionValue;
        } else {
          // Insert an offset patch
          // Set the offset value
          DEValue *currentValue =
            [propValuesImpl valueForPort:inputPort ofPatch:bindingPatch] ?: inputPort.defaultValue;
          DEFloatVec4 offset = [self.class offsetForVector4:currentValue.floatVec4Value b:positionValue.floatVec4Value];
          if (offset != diamond::engine::FloatVec4Zero) {
            insertionModel =
              [insertionModel insertionModelWithInsertOffsetBindingForPort:inputPort
                                                        existingConnection:connectionFromBinding
                                                          currentContainer:newRoot
                                                              patchLibrary:patchLibrary
                                                             mutableValues:mutableValues
                                                               offsetValue:[DEValue valueWithFloatVec4:offset]];
          }
        }
      } else {
        // We aren't bound to the whole port so we need to find the hidden vector patch and see what we can do for each value
        DEPatchInstance *hiddenVectorPatch = bindingModel.hiddenVectorPatch;
        // Create an array of the vector components for easier consumption
        DEFloatVec4 vec4 = positionValue.floatVec4Value;
        NSArray *components = @[ @(vec4.x), @(vec4.y), @(vec4.z), @(vec4.w) ];

        // Enumerate all the input ports on the hidden vector patch and see what to do for each port
        for (NSUInteger i = 0; i < hiddenVectorPatch.inputs.count; i++) {
          // See if there is a connection from this hidden vector component
          DEPortModel *inputPortOnVector = hiddenVectorPatch.inputs[i];
          DEConnectionModel *connectionFromInput = [self.patch findConnectionToInputPort:inputPortOnVector.identifier];
          if (!connectionFromInput) {
            // No connection - so let's just set this value directly
            mutableValues[@(inputPortOnVector.identifier)] = [DEValue valueWithFloat:[components[i] doubleValue]];
          } else {
            // Find the patch that this vector patch input is connected to. hopefully it's a binding or a combiner!!
            DEPatchInstance *fromPatch = [self.patch findPatchWithIdentifier:connectionFromInput.fromPatch];
            if (fromPatch && [fromPatch isLayerBindingOrCombiner]) {
              // First see if there is a connection from this binding/combiner patch (either the Value port of combiners or the first input port)
              DEPortModel *inputPort = [self.class portModelToConnectOffsetPatchForBindingPatch:fromPatch];

              // Can't do much if we don't find this port at all
              if (!inputPort) {
                continue;
              }

              // Check if there is a connection to this port.
              DEConnectionModel *connectionFromBinding = [self.patch findConnectionToInputPort:inputPort.identifier];
              if (!connectionFromBinding) {
                // No connection plugged into the combiner/binding so we can set the value directly here
                mutableValues[@(inputPort.identifier)] = [DEValue valueWithFloat:[components[i] doubleValue]];
              } else {
                // Insert an offset patch before the layer binding/combiner's value port
                DEValue *currentValue =
                  [propValuesImpl valueForPort:inputPort ofPatch:fromPatch] ?: inputPort.defaultValue;
                DEFloat offset = -(currentValue.floatValue - [components[i] doubleValue]);
                if (!diamond::math::FloatIsZero(offset)) {
                  insertionModel =
                    [insertionModel insertionModelWithInsertOffsetBindingForPort:inputPort
                                                              existingConnection:connectionFromBinding
                                                                currentContainer:newRoot
                                                                    patchLibrary:patchLibrary
                                                                   mutableValues:mutableValues
                                                                     offsetValue:[DEValue valueWithFloat:offset]];
                }
              }
            }
          }
        }
      }
    } else {
      // Set the value directly on the proper axis
      positionValue = [model.positionProperty convertValue:positionValue
                                                    toType:[DETypeInfo typeInfoWithType:DEValueType::VEC3]];
      mutableValues[@(model.positionProperty.layerPort.identifier)] = positionValue;
    }
  }

  return [insertionModel insertionModelWithValues:mutableValues];
}

- (DEInsertionModel *)groupLayers:(NSArray<NSNumber *> *)layerIds
                           device:(DEDeviceInfo *const)device
                     patchLibrary:(DEPatchLibrary *)patchLibrary
                  graphPortValues:(NSDictionary<NSNumber *, DEValue *> *)graphPortValues
                    bindingsState:(DEPortBindingsState *)bindingsState
                rendererInspector:(DERendererInspector *)rendererInspector
                   fitToContainer:(BOOL)fitToContainer
                skipRepositioning:(BOOL)skipRepositioning
                     enableLayout:(BOOL)enableLayout
                       mainLookup:(nullable id<DEMainLookup>)mainLookup
{
  // Basic layer grouping algorithm:
  // - Find the bounding rect of all selected layers from the renderer
  // - Color fills will be sized to thier parent rather than making a group that's super large
  // - Find out the top/left most layer
  // - We will use this to offset all the layers being grouped
  // - If smart layout is enabled:
  // - Calculate Direction, Order, Paddings and Spacing based on the grouped layers
  // - Else:
  // - For each layer being grouped:
  // - See if we can find a port we can manipulate
  // - Check first if there is an ancestor being grouped. If so we don't want to apply offsets to child layers, only the ancestor
  // - Offset the rect in screen coordinates by the top/left most layer position
  // - Convert to Origami Studio coordinates and update the current position port

  DELibraryInstance groupLayerModel = [patchLibrary defaultNewInstanceForPrototype:DEPatchPrototypeLayerGroup];
  DEGroupLayerInfo groupInfo = [self.class layerGroupInfoForLayers:layerIds
                                                        screenSize:device.screenSize
                                                             patch:self.patch
                                                 rendererInspector:rendererInspector
                                                   graphPortValues:graphPortValues
                                                    fitToContainer:fitToContainer];

  const CGSize groupSize = groupInfo.frame.size;
  CGRect convertedRect = [rendererInspector convertRect:groupInfo.frame
                                           toLayerPatch:groupInfo.renderParentIdentifier
                                              loopIndex:0];
  // If the renderer couldn't find the group parent then it will return CGRectZero. In this case we should just convert the position
  // to the current container root. If we are in a component this will resolve to the root of the component
  if (CGRectEqualToRect(convertedRect, CGRectZero)) {
    convertedRect = [rendererInspector convertRect:groupInfo.frame toLayerPatch:self.patch.identifier loopIndex:0];
  }
  const CGPoint groupPosition = convertedRect.origin;

  using namespace diamond::engine;
  DimensionVec2 size = DimensionVec2Make({groupSize.width, groupSize.height});

  NSDictionary<NSNumber *, DEValue *> *defaultGroupLayerPortValues = @{
    @(DELayerPortTag::Size) : [DEValue valueWithDimensionVec2:size],
    @(DELayerPortTag::Position) : [DEValue valueWithFloatVec3:{groupPosition.x, groupPosition.y, 0.f}],
    @(DELayerPortTag::Anchor) : [DEValue valueWithFloatVec2:{groupInfo.anchor.x, groupInfo.anchor.y}],
    @(DELayerPortTag::FlexLayoutEnabled) : [DEValue valueWithBool:NO]
  };

  DIdentifierMutableDictionary<DEValue *> *newValues =
    [DIdentifierMutableDictionary mutableCopyOf:groupLayerModel.values];
  [groupLayerModel.instance mapValuesFromPortTagToPortID:defaultGroupLayerPortValues addTo:newValues];
  groupLayerModel.values = newValues.immutableCopy;

  DELayer *groupParent = [self.patch.layerHierarchy find:groupInfo.parentIdentifier];
  DEInsertionModel *result = [self _createGroupHierarchyForLayers:layerIds
                                                      groupParent:groupParent
                                                         isMasked:groupInfo.groupIsMaskedToParent
                                                  usingGroupModel:groupLayerModel];

  auto propValuesImpl = [[DECanvasPropertyValues alloc] initWithPatch:result.patch
                                                           portValues:graphPortValues
                                                         bindingState:bindingsState
                                                    rendererInspector:rendererInspector
                                                               device:device
                                                           mainLookup:mainLookup];
  if (enableLayout) {
    result = [result smartLayout:YES
                         onGroup:groupLayerModel.instance
         propertyValuesInterface:(id<DECanvasPropertyValuesInterface>)propValuesImpl
                   bindingsState:bindingsState
                allowSizeUpdates:!fitToContainer];
  } else {
    result = [self _updateCoordinatesOfGroupedLayers:layerIds
                                      insertionModel:result
                                           groupInfo:groupInfo
                                        patchLibrary:patchLibrary
                             propertyValuesInterface:(id<DECanvasPropertyValuesInterface>)propValuesImpl
                                       bindingsState:bindingsState
                                      fitToContainer:fitToContainer
                                   skipRepositioning:skipRepositioning];
    result = [self _removeLayoutSpecificPropsForGroupedLayers:layerIds
                                               insertionModel:result
                                      propertyValuesInterface:(id<DECanvasPropertyValuesInterface>)propValuesImpl
                                                bindingsState:bindingsState
                                            rendererInspector:rendererInspector];
  }

  return result;
}

- (NSArray *)_addHierarchyToArray:(NSArray *)array atIndex:(NSUInteger)idx hierarchy:(DELayer *)model
{
  NSMutableArray *newArray = [(array ?: @[]) mutableCopy];
  if (idx < newArray.count) {
    [newArray insertObject:model atIndex:idx];
  } else {
    [newArray addObject:model];
  }
  return [newArray copy];
}

- (DEInsertionModel *)_createGroupHierarchyForLayers:(NSArray<NSNumber *> *)layerIds
                                         groupParent:(DELayer *)groupParent
                                            isMasked:(BOOL)isMasked
                                     usingGroupModel:(DELibraryInstance)groupModel
{
  DEPatchContainer *root = self.patch;

  // In order to place the new group in a somewhat sane place, we want to insert the group layer into the hierarchy
  // at the position of the first patch to be grouped (in terms of it being the highest shown in the layer hierarchy.
  // This is more easily done by converting into row models, finding the position, inserting, and then converting back
  // into a layer hierarchy.

  DELayerHierarchy *currentHierarchy = self.patch.layerHierarchy;

  // Work out a hierarchy for our group with all the selected layers
  DELayer *groupedLayerHierarchyRoot = [currentHierarchy.root filteredModelWithTest:^BOOL(DELayer *l) {
    return [layerIds containsObject:@(l.identifier)];
  }];
  DELayerHierarchy *groupedLayerHierarchy = [DELayerHierarchy newWithRoot:groupedLayerHierarchyRoot];

  NSArray<DELayer *> *sublayers = (groupedLayerHierarchy.root.identifier == root.identifier ||
                                   groupedLayerHierarchy.root.identifier == DEIdentifierInvalid)
    ? groupedLayerHierarchy.root.sublayers
    : @[ groupedLayerHierarchy.root ];
  // If we have an invalid identifier AND masked layers then we want to move these layers to be sublayers of the new group
  if (groupedLayerHierarchy.root.maskedLayers.count > 0 &&
      groupedLayerHierarchy.root.identifier == DEIdentifierInvalid) {
    sublayers = [sublayers arrayByAddingObjectsFromArray:groupedLayerHierarchy.root.maskedLayers];
  }
  DELayer *groupHierarchy = [DELayer modelWithIdentifier:groupModel.instance.identifier
                                               sublayers:sublayers
                                            maskedLayers:@[]];

  // We need to find what the topmost layer being grouped is - this shouldn't rely on the selection order
  DELayer *topMost = [groupParent findTopmostHierarchyForLayers:layerIds];
  DEIdentifier topMostLayerId = topMost.identifier;
  if (!topMost) {
    topMostLayerId = layerIds.firstObject.deIdentifierValue;
  }

  // Find the index that the layer was at before grouping. We will attempt to insert the new group at this index.
  // If the index no longer exists we will just add it as the last child/mask of the parent
  NSUInteger insertionIndex = NSNotFound;
  // Because we may be taking other layers out of the hierarchy below (which actually ends up being above due to how we flip hierarchies)
  // we need to keep track of how many layers also being grouped that we visit before we find our insertion index and offset it to get the correct insertion point
  __block NSUInteger aboveOffset = 0;
  NSArray<DELayer *> *arrayToSearch = isMasked ? groupParent.maskedLayers : groupParent.sublayers;
  insertionIndex = [arrayToSearch indexOfObjectPassingTest:^(DELayer *obj, NSUInteger idx, BOOL *stop) {
    if (obj.identifier == topMostLayerId) {
      return YES;
    }
    if ([layerIds containsObject:@(obj.identifier)]) {
      aboveOffset++;
    }
    return NO;
  }];

  // Remove our offset
  insertionIndex -= aboveOffset;

  // Remove all the layers being grouped from the hierarchy
  DELayerHierarchy *remainingHierarchy = [currentHierarchy layerHierarchyByRemovingLayersPassingTest:^BOOL(DELayer *l) {
    return [layerIds containsObject:@(l.identifier)];
  }];

  // Add the new group hierarchy as either a mask or a sublayer at the insertion index
  DELayer *newParentHierarchy = [remainingHierarchy find:groupParent.identifier];
  if (isMasked) {
    newParentHierarchy =
      [newParentHierarchy modelWithMaskedLayers:[self _addHierarchyToArray:newParentHierarchy.maskedLayers
                                                                   atIndex:insertionIndex
                                                                 hierarchy:groupHierarchy]];
  } else {
    newParentHierarchy = [newParentHierarchy modelWithSublayers:[self _addHierarchyToArray:newParentHierarchy.sublayers
                                                                                   atIndex:insertionIndex
                                                                                 hierarchy:groupHierarchy]];
  }
  remainingHierarchy = [remainingHierarchy layerHierarchyByReplacingLayerWithId:newParentHierarchy.identifier
                                                                      withLayer:newParentHierarchy];

  // Add the groupLayer to the set of expanded patches
  DEPatchEditorData *rootEditorData = [root.editorData byExpandingLayerPatch:groupModel.instance.identifier];

  // Note: Do not add the subpatch with modelByAddingPatch as that will create and insert a layer hierarchy for us that we
  // have managed separately above.
  NSArray<DEPatchInstance *> *newSubpatches = [root.patchGraph.patches arrayByAddingObject:groupModel.instance];

  DEPatchContainer *newRoot = [[root class]
    modelWithIdentifier:root.identifier
                builtin:root.builtin
              prototype:root.prototype
     componentReference:root.componentReference
                   type:root.type
                   name:root.name
                 inputs:root.inputs
                outputs:root.outputs
             patchGraph:[DEPatchGraph patchGraphWithPatches:newSubpatches connections:root.patchGraph.connections]
         layerHierarchy:remainingHierarchy
             editorData:rootEditorData
    replaceableBuiltins:root.replaceableBuiltins
       isPatchEphemeral:NO];

  DEInsertionModel *result = self;
  result = [result insertionModelWithPatch:newRoot];
  result = [result addValues:groupModel.values];
  result = [result insertionModelWithFocus:[DEEditorFocus layerPatch:groupModel.instance.identifier]];
  return result;
}

@end

NS_ASSUME_NONNULL_END
