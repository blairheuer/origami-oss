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

#import "DEConnectionAnalytics.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorAnalytics/DEAnalytics.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <Model/DEPortModel.h>

@implementation DEConnectionAnalytics

NS_INLINE NSString *NSStringFromBindingCreationSource(DEPortBindingCreationSource source)
{
  switch (source) {
    case DEPortBindingCreationSourceClickedPortName:
      return @"Clicked on Port";
    case DEPortBindingCreationSourceDraggedConnection:
      return @"Dragged";
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEPortBindingCreationSource, source);
  }
}

NS_INLINE NSString *NSStringFromConnectionCreationSource(DEConnectionCreationSource source)
{
  switch (source) {
    case DEConnectionCreationSourceDrag:
      return @"Dragged";
    case DEConnectionCreationSourceShiftClicked:
      return @"Shift Clicked";
    case DEConnectionCreationSourceDraggedPatchOnExistingConnection:
      return @"Dragged patch over existing connection";
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEConnectionCreationSource, source);
  }
}

+ (void)trackCreationOfBindingOnPort:(DEPortModel *)port
                        selectedPort:(DEIdentifier)selectedPort
                           wholePort:(BOOL)wholePort
                              source:(DEPortBindingCreationSource)source
{
  NSString *portName = port.name ?: @"";
  BOOL portSelected = selectedPort != DEIdentifierInvalid;
  NSString *method = NSStringFromBindingCreationSource(source);

  NSMutableDictionary *info = [NSMutableDictionary dictionary];
  info[@"port_name"] = portName;
  info[@"whole_port"] = @(wholePort);
  info[@"port_selected"] = @(portSelected);
  info[@"method"] = method;
  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.LayerBindingCreated userInfo:info];
  [[DEFalcoAnalytics sharedAnalytics] logLayerBindingCreated:portName
                                                   wholePort:wholePort
                                                portSelected:portSelected
                                                      method:method];
}

+ (void)trackCreationOfConnectionWithSource:(DEConnectionCreationSource)source
{
  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.ConnectionCreated
                                           userInfo:@{@"method" : NSStringFromConnectionCreationSource(source)}];
  [[DEFalcoAnalytics sharedAnalytics] logConnectionCreatedWithMethod:NSStringFromConnectionCreationSource(source)];
}

@end
