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

#import <optional>

// patternlint-disable-next-line maps-infra-no-third-party-map-sdks
#import <MapKit/MapKit.h>

#import <Common/DPlatformDefines.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/map_view_output.h>
#import <diamond/foundation/render_layer.h>

@class DRCALayer;
@class DRNativeViewTouchObserver;
@protocol DRMediaManager;

NS_ASSUME_NONNULL_BEGIN

@interface DRMapView : DRView <MKMapViewDelegate>

+ (instancetype)new NS_UNAVAILABLE;
- (instancetype)init NS_UNAVAILABLE;
- (instancetype)initWithFrame:(CGRect)frame NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

@property (nonatomic, readonly, strong) MKMapView *mapView;
@property (nonatomic, readonly, strong) DRCALayer *renderLayer;
@property (nonatomic, readonly, strong) DRNativeViewTouchObserver *touchObserver;
@property (nullable, nonatomic, weak) id<DRMediaManager> mediaManager;
@property (nonatomic, readonly, assign) BOOL hasUnresolvedAnnotationImages;
- (void)updateWithSettings:(const diamond::engine::MapViewSettings &)settings
        interactionEnabled:(BOOL)interactionEnabled;

- (void)prepareForRendererReset;

- (std::optional<diamond::engine::MapViewOutput>)takeOutputIfDirty;

/// A picture of what the map shows: the same region, style and appearance drawn by `MKMapSnapshotter` (Core Animation
/// and `cacheDisplayInRect:` do not draw MapKit's Metal content), with the annotation views on top. Calls `completion` on
/// the main thread, with NULL when the map is empty or MapKit fails.
- (void)snapshotWithCompletion:(void (^)(CGImageRef _Nullable image))completion;

@end

NS_ASSUME_NONNULL_END
