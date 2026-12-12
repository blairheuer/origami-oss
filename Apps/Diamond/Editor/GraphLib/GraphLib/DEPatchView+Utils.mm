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

#import "DEPatchView+Utils.h"

#import <Model/DECommonPatches.h>
#import <Model/DEPatchModel+Classifications.h>

#import "DECommentPatchView.h"
#import "DEJavascriptPatchView.h"
#import "DEMediaPatchView.h"
#import "DEWirelessBroadcasterPatchView.h"
#import "DEWirelessReceiverPatchView.h"

@implementation DEPatchView (Utils)

+ (DEPatchView *)getViewForPatch:(DEPatchInstance *)instance
                        delegate:(id<DEPatchViewDelegate>)delegate
                 modelController:(DEModelController *)modelController
                  valueFormatter:(DEValueFormatter *)valueFormatter
                 resourceManager:(DEResourceManager *)resourceManager
{
  if ([instance isComment]) {
    return [[DECommentPatchView alloc] initWithPatch:instance
                                            delegate:delegate
                                     modelController:modelController
                                      valueFormatter:valueFormatter
                                     resourceManager:resourceManager];
  } else if ([instance isMediaPatch]) {
    return [[DEMediaPatchView alloc] initWithPatch:instance
                                          delegate:delegate
                                   modelController:modelController
                                    valueFormatter:valueFormatter
                                   resourceManager:resourceManager];
  } else if ([instance isWirelessBroadcaster]) {
    return [[DEWirelessBroadcasterPatchView alloc] initWithPatch:instance
                                                        delegate:delegate
                                                 modelController:modelController
                                                  valueFormatter:valueFormatter
                                                 resourceManager:resourceManager];
  } else if ([instance isWirelessReceiver]) {
    return [[DEWirelessReceiverPatchView alloc] initWithPatch:instance
                                                     delegate:delegate
                                              modelController:modelController
                                               valueFormatter:valueFormatter
                                              resourceManager:resourceManager];
  } else if ([instance isPatchBuilder]) {
    return [[DEJavascriptPatchView alloc] initWithPatch:instance
                                               delegate:delegate
                                        modelController:modelController
                                         valueFormatter:valueFormatter
                                        resourceManager:resourceManager];
  } else {
    return [[DEDefaultPatchView alloc] initWithPatch:instance
                                            delegate:delegate
                                     modelController:modelController
                                      valueFormatter:valueFormatter
                                     resourceManager:resourceManager];
  }
}

@end
