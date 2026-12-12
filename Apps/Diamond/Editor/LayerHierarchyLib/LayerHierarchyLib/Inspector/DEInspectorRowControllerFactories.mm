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

#import "DEInspectorRowControllerFactories.h"

#import <EditorLib/DEDimensionAutocompletePortController.h>
#import <EditorLib/DEGenericAutocompleteVectorPortController.h>
#import <EditorLib/DESpacingAutocompletePortController.h>
#import <Inspector/DEInspectorRowContent2x2GridLayout.h>

#import "DEInspectorAutocompleteRowController.h"
#import "DEInspectorAutocompleteVectorRowController.h"
#import "DEInspectorColorStyleRowController.h"
#import "DEInspectorConnectionRowController.h"
#import "DEInspectorDesignSystemRowController.h"
#import "DEInspectorJSONRowController.h"
#import "DEInspectorPositionTypeRowController.h"
#import "DEInspectorRowControllers.h"
#import "DEInspectorSegmentedControlRowController.h"
#import "DEInspectorSizeRowController.h"
#import "DEInspectorTextRowControllers.h"
#import "DEInspectorTextStyleRowController.h"

namespace diamond::inspector {
RowControllerFactories rowControllerFactories(__weak id context,
                                              DEValueFormatter *valueFormatter,
                                              DEResourceManager *resourceManager,
                                              DEStyleLibrary *styleLibrary)
{
  return {{inspector::positionType, [DEInspectorPositionTypeRowController class]},
          {inspector::color, [DEInspectorColorRowController class]},
          {inspector::json,
           ^NSResponder<DEInspectorPortRowController> * {
             if (__strong id strongSelf =
                   context) {return [[DEInspectorJSONRowController alloc] initWithResourceManager:resourceManager];
}
return nil;
}
}
, {inspector::font, [DEInspectorFontRowController class]},
  {inspector::anchor,
   ^NSResponder<DEInspectorPortRowController> * {
     if (__strong id strongSelf =
           context) {return [[DEInspectorAnchorRowController alloc] initWithSupportForUpdatePosition:YES];
}
return nil;
}
}
,
  {inspector::pivot,
   ^NSResponder<DEInspectorPortRowController> * {
     if (__strong id strongSelf =
           context) {return [[DEInspectorAnchorRowController alloc] initWithSupportForUpdatePosition:NO];
}
return nil;
}
}
,
  {inspector::vector,
   ^NSResponder<DEInspectorPortRowController> * {
     if (__strong id strongSelf = context) {DEGenericAutocompleteVectorPortController *portController =
                                              [DEGenericAutocompleteVectorPortController new];
return [[DEInspectorAutocompleteVectorRowController alloc] initWithValueFormatter:valueFormatter
                                                                   portController:portController];
}
return nil;
}
}
,
  {inspector::cornerRadius,
   ^NSResponder<DEInspectorPortRowController> * {
     if (__strong id strongSelf = context) {DEGenericAutocompleteVectorPortController *portController =
                                              [DEGenericAutocompleteVectorPortController new];
return
  [[DEInspectorAutocompleteVectorRowController alloc] initWithValueFormatter:valueFormatter
                                                              portController:portController
                                                               contentLayout:[DEInspectorRowContent2x2GridLayout new]];
}
return nil;
}
}
,
  {inspector::sound,
   ^NSResponder<DEInspectorPortRowController> * {
     if (__strong id strongSelf =
           context) {return [[DEInspectorSoundRowController alloc] initWithResourceManager:resourceManager];
}
return nil;
}
}
,
  {inspector::media,
   ^NSResponder<DEInspectorPortRowController> * {
     if (__strong id strongSelf =
           context) {return [[DEInspectorMediaRowController alloc] initWithResourceManager:resourceManager];
}
return nil;
}
}
, {inspector::pulse, [DEInspectorPulseRowController class]},
  {inspector::checkbox, [DEInspectorCheckboxRowController class]},
  {inspector::enableLayout, [DEInspectorEnableLayoutRowController class]},
  {inspector::segmentedEnumeration, [DEInspectorSegmentedControlRowController class]},
  {inspector::enumeration, [DEInspectorEnumerationRowController class]},
  {inspector::layerEffects, [DEInspectorLayerEffectsRowController class]},
  {inspector::layerID,
   ^NSResponder<DEInspectorPortRowController> * {
     if (__strong id strongSelf =
           context) {return [[DEInspectorLayerIDRowController alloc] initWithCurrentContainerProvider:strongSelf];
}
return nil;
}
}
, {inspector::path, [DEInspectorPathRowController class]},
  {inspector::designSystem,
   ^NSResponder<DEInspectorPortRowController> * {
     if (__strong id strongSelf =
           context) {return [[DEInspectorDesignSystemRowController alloc] initWithStyleLibrary:styleLibrary];
}
return nil;
}
}
,
  {inspector::colorStyle,
   ^NSResponder<DEInspectorPortRowController> * {
     if (__strong id strongSelf =
           context) {return [[DEInspectorColorStyleRowController alloc] initWithStyleLibrary:styleLibrary];
}
return nil;
}
}
,
  {inspector::textStyle,
   ^NSResponder<DEInspectorPortRowController> * {
     if (__strong id strongSelf =
           context) {return [[DEInspectorTextStyleRowController alloc] initWithStyleLibrary:styleLibrary];
}
return nil;
}
}
, {inspector::textAttributes, [DEInspectorTextAttributesRowController class]},
  {inspector::percent,
   ^NSResponder<DEInspectorPortRowController> * {
     if (__strong id strongSelf =
           context) {return [[DEInspectorFloatSliderRowController alloc] initWithValueFormatter:valueFormatter];
}
return nil;
}
}
,
  {inspector::duration,
   ^NSResponder<DEInspectorPortRowController> * {
     if (__strong id strongSelf =
           context) {return [[DEInspectorFloatLabelRowController alloc] initWithValueFormatter:valueFormatter];
}
return nil;
}
}
,
  {inspector::number,
   ^NSResponder<DEInspectorPortRowController> * {
     if (__strong id strongSelf =
           context) {return [[DEInspectorNumberRowController alloc] initWithValueFormatter:valueFormatter];
}
return nil;
}
}
,
  {inspector::text,
   ^NSResponder<DEInspectorPortRowController> * {
     if (__strong id strongSelf =
           context) {return [[DEInspectorTextRowController alloc] initWithValueFormatter:valueFormatter];
}
return nil;
}
}
,
  {inspector::size,
   ^NSResponder<DEInspectorPortRowController> * {
     if (__strong id strongSelf = context) {DEDimensionAutocompletePortController *portController =
                                              [DEDimensionAutocompletePortController new];
return [[DEInspectorSizeRowController alloc] initWithValueFormatter:valueFormatter portController:portController];
}
return nil;
}
}
,
  {inspector::dimension,
   ^NSResponder<DEInspectorPortRowController> * {
     if (__strong id strongSelf = context) {DEDimensionAutocompletePortController *portController =
                                              [DEDimensionAutocompletePortController new];
return [[DEInspectorAutocompleteRowController alloc] initWithValueFormatter:valueFormatter
                                                             portController:portController];
}
return nil;
}
}
,
  {inspector::spacing,
   ^NSResponder<DEInspectorPortRowController> * {
     if (__strong id strongSelf = context) {DESpacingAutocompletePortController *portController =
                                              [DESpacingAutocompletePortController new];
return [[DEInspectorAutocompleteRowController alloc] initWithValueFormatter:valueFormatter
                                                             portController:portController];
}
return nil;
}
}
,
  {inspector::spacingVec2,
   ^NSResponder<DEInspectorPortRowController> * {
     if (__strong id strongSelf = context) {DESpacingAutocompletePortController *portController =
                                              [DESpacingAutocompletePortController new];
return [[DEInspectorAutocompleteVectorRowController alloc] initWithValueFormatter:valueFormatter
                                                                   portController:portController];
}
return nil;
}
}
,
  {inspector::keyframesFile,
   ^NSResponder<DEInspectorPortRowController> * {
     if (__strong id strongSelf =
           context) {return [[DEInspectorMediaRowController alloc] initWithResourceManager:resourceManager];
}
return nil;
}
}
,
  {inspector::lottieAnimation,
   ^NSResponder<DEInspectorPortRowController> * {
     if (__strong id strongSelf =
           context) {return [[DEInspectorMediaRowController alloc] initWithResourceManager:resourceManager];
}
return nil;
}
}
,
  {inspector::model3DFile,
   ^NSResponder<DEInspectorPortRowController> * {
     if (__strong id strongSelf =
           context) {return [[DEInspectorMediaRowController alloc] initWithResourceManager:resourceManager];
}
return nil;
}
}
, {inspector::connection, [DEInspectorConnectionRowController class]},
  {inspector::rawData, [DEInspectorRawDataRowController class]},
}
;
}
} // namespace diamond::inspector
