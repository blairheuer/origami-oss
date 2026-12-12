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

#import <Cocoa/Cocoa.h>
#import <DYDesktop/DYViewController.h>
#import <Utils/DDefines.h>

@class DEComponentPopoverMutationController;
@class DEPortModel;
@class DEResourceManager;
@class DEStyleLibrary;
@class DEValueFormatter;
@protocol DEExternalMediaCoordinator;

NS_ASSUME_NONNULL_BEGIN

typedef NSArray<DEPortModel *> *_Nonnull (^DESelectedPortsProvider)(void);

/**
 Detail controller for editing ports of a component.
 When multiple ports are selected, certain settings (like Loop Behavior) will apply to all selected ports.
 */
@interface DEComponentPopoverPortDetailsViewController : DYViewController

D_INIT_AND_NEW_UNAVAILABLE

/**
 @param port The primary port to display details for
 @param selectedPortsProvider A block that returns the currently selected ports (for multi-selection mutations)
 @param isInput Whether these are input ports
 */
- (instancetype)initWithPort:(DEPortModel *)port
       selectedPortsProvider:(DESelectedPortsProvider)selectedPortsProvider
                     isInput:(BOOL)isInput
          mutationController:(DEComponentPopoverMutationController *)mutationController
              valueFormatter:(DEValueFormatter *)valueFormatter
             resourceManager:(DEResourceManager *)resourceManager
            mediaCoordinator:(id<DEExternalMediaCoordinator>)mediaCoordinator
                styleLibrary:(DEStyleLibrary *)styleLibrary;

@end

NS_ASSUME_NONNULL_END
