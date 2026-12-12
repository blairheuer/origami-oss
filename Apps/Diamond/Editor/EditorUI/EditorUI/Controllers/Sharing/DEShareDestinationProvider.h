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

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class DESaveToDeviceShareDestinationProvider;
@class DEShareController;
@class DEShareDestination;
@class FBAHDevice;

@protocol DEShareDestinationHandler <NSObject>

- (void)saveToDeviceShareDestinationProvider:(DESaveToDeviceShareDestinationProvider *)provider
                        didSaveToDestination:(DEShareDestination *)destination;

- (void)mirrorToDevice:(DEShareDestination *)destination;

- (BOOL)isFloatingViewerOpened;

@end

/*
 * Controllers wanting to share content should conform to this protocol
 * and register themselves with the share controller.
 */
@protocol DEShareDestinationProvider <NSObject>

- (nullable NSString *)titleForShareController:(DEShareController *)controller;

- (NSArray<DEShareDestination *> *)provideShareDestinationsForShareController:(DEShareController *)controller;

@property (nonatomic, weak) id<DEShareDestinationHandler> handler;

@property (nonatomic, copy) NSArray<FBAHDevice *> *realDevices;

@property (nullable, nonatomic, strong) FBAHDevice *ownedDevice;

@end

NS_ASSUME_NONNULL_END
