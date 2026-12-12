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

#import "DRMapLayer.h"

#import <algorithm>

#import <MapKit/MapKit.h>

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#endif

#import <Utils/DSetterDefines.h>
#import <diamond/utils/math.h>

@implementation DRMapLayer {
  MKMapSnapshotter *_snapshotter;
  CGSize _prevSize;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _showPointsOfInterest = YES;
  _appearance = diamond::engine::AppearanceTheme::Default;
  return self;
}

- (void)setMapCenter:(CLLocationCoordinate2D)mapCenter
{
  mapCenter = (CLLocationCoordinate2D) {
    std::min(std::max(mapCenter.latitude, -90.), 90.),
    std::min(std::max(mapCenter.longitude, -180.), 180.),
  };
  if (diamond::math::FloatsEqual(_mapCenter.latitude, mapCenter.latitude) &&
      diamond::math::FloatsEqual(_mapCenter.longitude, mapCenter.longitude)) {
    return;
  }
  _mapCenter = mapCenter;
  [self updateMapSnapshot];
}

- (void)setMapSpan:(MKCoordinateSpan)mapSpan
{
  mapSpan = (MKCoordinateSpan) {
    std::min(std::max(mapSpan.latitudeDelta, 0.), 180.),
    std::min(std::max(mapSpan.longitudeDelta, 0.), 360.),
  };
  if (diamond::math::FloatsEqual(_mapSpan.latitudeDelta, mapSpan.latitudeDelta) &&
      diamond::math::FloatsEqual(_mapSpan.longitudeDelta, mapSpan.longitudeDelta)) {
    return;
  }
  _mapSpan = mapSpan;
  [self updateMapSnapshot];
}

- (void)setContentMode:(diamond::engine::ContentMode)contentMode
{
  DSetterReturnIfSameValue(_contentMode, contentMode) _contentMode = contentMode;
  [self updateMapSnapshot];
}

- (void)setShowPointsOfInterest:(BOOL)showPointsOfInterest
{
  DSetterReturnIfSameValue(_showPointsOfInterest, showPointsOfInterest) _showPointsOfInterest = showPointsOfInterest;
  [self updateMapSnapshot];
}

- (void)setAppearance:(diamond::engine::AppearanceTheme)appearance
{
  DSetterReturnIfSameValue(_appearance, appearance) _appearance = appearance;
  [self updateMapSnapshot];
}

- (void)layoutSublayers
{
  [super layoutSublayers];

  // Don't update the map snapshot unless the size has changed.
  const CGSize size = self.bounds.size;
  if (CGSizeEqualToSize(size, _prevSize)) {
    return;
  }
  _prevSize = size;
  [self updateMapSnapshot];
}

static CGImageRef DRImageFromSnapshot(MKMapSnapshot *snapshot)
{
#if TARGET_OS_IPHONE
  return snapshot.image.CGImage;
#else
  const auto image = snapshot.image;
  NSRect bounds = (NSRect) {CGPointZero, image.size};
  return [image CGImageForProposedRect:&bounds context:nil hints:nil];
#endif
}

- (void)updateMapSnapshot
{
  [_snapshotter cancel];
  _snapshotter = nil;

  // Snapshotter crashes if a size with a zero width or height is passed in,
  // so we have to guard against either of these cases instead of checking
  // that it is not CGSizeZero specifically.
  const CGSize size = self.bounds.size;
  if (diamond::math::FloatIsZero(size.width) || diamond::math::FloatIsZero(size.height)) {
    self.contents = nil;
    return;
  }

  MKMapSnapshotOptions *options = [MKMapSnapshotOptions new];
  MKPointOfInterestFilter *filter = _showPointsOfInterest ? [MKPointOfInterestFilter filterIncludingAllCategories]
                                                          : [MKPointOfInterestFilter filterExcludingAllCategories];
  if (@available(macOS 14.0, iOS 17, *)) {
    MKStandardMapConfiguration *config = [[MKStandardMapConfiguration alloc] init];
    config.pointOfInterestFilter = filter;
    options.preferredConfiguration = config;
  } else {
    options.pointOfInterestFilter = filter;
  }

#if TARGET_OS_IPHONE
  switch (_appearance) {
    case diamond::engine::AppearanceTheme::Default:
    default:
      break;
    case diamond::engine::AppearanceTheme::Light:
      options.traitCollection = [UITraitCollection traitCollectionWithUserInterfaceStyle:UIUserInterfaceStyleLight];
      break;
    case diamond::engine::AppearanceTheme::Dark:
      options.traitCollection = [UITraitCollection traitCollectionWithUserInterfaceStyle:UIUserInterfaceStyleDark];
      break;
  }
#else
  switch (_appearance) {
    case diamond::engine::AppearanceTheme::Default:
    default:
      options.appearance = nil;
      break;
    case diamond::engine::AppearanceTheme::Light:
      options.appearance = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
      break;
    case diamond::engine::AppearanceTheme::Dark:
      options.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
      break;
  }
#endif

  options.region = (MKCoordinateRegion) {
    _mapCenter,
    _mapSpan,
  };
  options.size = size;
  _snapshotter = [[MKMapSnapshotter alloc] initWithOptions:options];
  auto __weak weakSelf = self;
  [_snapshotter startWithCompletionHandler:^(MKMapSnapshot *_Nullable snapshot, NSError *_Nullable error) {
    if (error) {
      return;
    }
    if (auto strongSelf = weakSelf) {
      strongSelf.contents = (__bridge id)DRImageFromSnapshot(snapshot);
    }
  }];
}

@end
