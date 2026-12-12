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

#import <CoreLocation/CoreLocation.h>
#import <Foundation/Foundation.h>
#import <MapKit/MKGeometry.h>

#import <Renderer/DRCALayer.h>
#import <diamond/foundation/render_layer.h>

NS_ASSUME_NONNULL_BEGIN

/**
 * Map layer
 */
@interface DRMapLayer : DRCALayer

+ (instancetype)new NS_UNAVAILABLE;

- (instancetype)init NS_DESIGNATED_INITIALIZER;

@property (nonatomic, assign) diamond::engine::ContentMode contentMode;

@property (nonatomic, assign) CLLocationCoordinate2D mapCenter;

@property (nonatomic, assign) MKCoordinateSpan mapSpan;

@property (nonatomic, assign) BOOL showPointsOfInterest;

@property (nonatomic, assign) diamond::engine::AppearanceTheme appearance;

@end

NS_ASSUME_NONNULL_END
