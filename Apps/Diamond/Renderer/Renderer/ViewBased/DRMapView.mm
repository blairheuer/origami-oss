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

#import "DRMapView.h"

#import <algorithm>
#import <cmath>
#import <optional>

#import <QuartzCore/QuartzCore.h>

#import <RendererBase/DRImage.h>
#import <RendererBase/DRImageResponse.h>
#import <RendererBase/DRMediaManager.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

#import "DRCALayer.h"
#import "DRMapViewAnnotation.h"
#import "DRNativeViewTouchObserver.h"

using diamond::engine::AppearanceTheme;
using diamond::engine::MapViewConfiguration;
using diamond::engine::MapViewSettings;
using diamond::engine::MapViewUserLocationMode;
using diamond::media::ImageRequestStatus;

NS_ASSUME_NONNULL_BEGIN

namespace {
struct AnnotationImageResult {
  DImage *_Nullable image;
  BOOL unresolved;
};

CLLocationCoordinate2D validCoordinate(const diamond::engine::FloatVec2 &center)
{
  if (!std::isfinite(center.x) || !std::isfinite(center.y)) {
    return CLLocationCoordinate2DMake(0.0, 0.0);
  }
  return CLLocationCoordinate2DMake(std::clamp(static_cast<CLLocationDegrees>(center.x), -90.0, 90.0),
                                    std::clamp(static_cast<CLLocationDegrees>(center.y), -180.0, 180.0));
}

MKCoordinateSpan validSpan(const diamond::engine::FloatVec2 &span)
{
  if (!std::isfinite(span.x) || !std::isfinite(span.y)) {
    return MKCoordinateSpanMake(180.0, 360.0);
  }
  return MKCoordinateSpanMake(std::clamp(static_cast<CLLocationDegrees>(span.x), 0.0, 180.0),
                              std::clamp(static_cast<CLLocationDegrees>(span.y), 0.0, 360.0));
}

MKPointOfInterestFilter *pointOfInterestFilter(BOOL showPointsOfInterest)
{
  return showPointsOfInterest ? [MKPointOfInterestFilter filterIncludingAllCategories]
                              : [MKPointOfInterestFilter filterExcludingAllCategories];
}
} // namespace

@implementation DRMapView {
  std::optional<MapViewSettings> _settings;
  BOOL _interactionEnabled;
  diamond::engine::MapViewOutput _output;
  BOOL _outputDirty;
  NSMutableDictionary<NSString *, DRMapViewAnnotation *> *_annotationsByIdentifier;
  NSMutableDictionary<NSString *, NSNumber *> *_annotationImageReadiness;
#if !TARGET_OS_IPHONE
  id _Nullable _mouseEventMonitor;
#endif
}

#if TARGET_OS_IPHONE

+ (Class)layerClass
{
  return DRCALayer.class;
}

#endif

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

#if !TARGET_OS_IPHONE
  self.wantsLayer = YES;
  self.layer = [DRCALayer layer];
#endif

  _renderLayer = DESafeCastToClass(self.layer, DRCALayer);

  _mapView = [[MKMapView alloc] initWithFrame:self.bounds];
  _mapView.delegate = self;
  _annotationsByIdentifier = [NSMutableDictionary dictionary];
  _annotationImageReadiness = [NSMutableDictionary dictionary];
#if TARGET_OS_IPHONE
  _mapView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
#else
  _mapView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
#endif
  [self addSubview:_mapView];
  _touchObserver = [[DRNativeViewTouchObserver alloc] initWithView:_mapView];
  return self;
}

- (void)dealloc
{
  [_touchObserver invalidate];
  _mapView.delegate = nil;
#if !TARGET_OS_IPHONE
  if (_mouseEventMonitor) {
    [NSEvent removeMonitor:_mouseEventMonitor];
  }
#endif
}

#if TARGET_OS_IPHONE

- (void)layoutSubviews
{
  [super layoutSubviews];
  _mapView.frame = self.bounds;
}

#else

- (BOOL)isFlipped
{
  return YES;
}

- (void)viewDidMoveToWindow
{
  [super viewDidMoveToWindow];
  [_touchObserver observedViewDidMoveToWindow];
  if (_mouseEventMonitor) {
    [NSEvent removeMonitor:_mouseEventMonitor];
    _mouseEventMonitor = nil;
  }
  if (self.window) {
    __weak auto weakSelf = self;
    _mouseEventMonitor = [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskLeftMouseDown | NSEventMaskMagnify
                                                               handler:^NSEvent *(NSEvent *event) {
                                                                 return [weakSelf processMapInteractionEvent:event];
                                                               }];
  }
}

- (std::optional<NSPoint>)mapPointForEvent:(NSEvent *)event
{
  if (!_interactionEnabled || event.window != self.window) {
    return std::nullopt;
  }

  CALayer *_Nullable const mapLayer = _mapView.layer;
  if (!mapLayer) {
    return std::nullopt;
  }
  NSPoint point = [mapLayer convertPoint:event.locationInWindow fromLayer:nil];
  if (!_mapView.isFlipped) {
    point.y = _mapView.bounds.size.height - point.y;
  }
  return NSPointInRect(point, _mapView.bounds) ? std::optional<NSPoint>(point) : std::nullopt;
}

- (nullable NSEvent *)processMapInteractionEvent:(NSEvent *)event
{
  const std::optional<NSPoint> point = [self mapPointForEvent:event];
  if (!point) {
    return event;
  }

  if (event.type == NSEventTypeMagnify) {
    const MKMapRect visibleMapRect = _mapView.visibleMapRect;
    const MKMapPoint anchor = MKMapPointForCoordinate([_mapView convertPoint:*point toCoordinateFromView:_mapView]);
    const double scale = std::clamp(1.0 + event.magnification, 0.5, 2.0);
    const double relativeX = (anchor.x - MKMapRectGetMinX(visibleMapRect)) / visibleMapRect.size.width;
    const double relativeY = (anchor.y - MKMapRectGetMinY(visibleMapRect)) / visibleMapRect.size.height;
    const MKMapSize size = {
      visibleMapRect.size.width / scale,
      visibleMapRect.size.height / scale,
    };
    const MKMapRect nextMapRect = {
      {anchor.x - relativeX * size.width, anchor.y - relativeY * size.height},
      size,
    };
    [_mapView setVisibleMapRect:nextMapRect animated:NO];
    return nil;
  }

  DRMapViewAnnotation *_Nullable annotationToSelect = nil;
  for (DRMapViewAnnotation *const annotation in _annotationsByIdentifier.objectEnumerator) {
    MKAnnotationView *_Nullable const annotationView = [_mapView viewForAnnotation:annotation];
    if (annotationView &&
        NSPointInRect([annotationView convertPoint:*point fromView:_mapView], annotationView.bounds)) {
      annotationToSelect = annotation;
      break;
    }
  }
  if (annotationToSelect) {
    auto __weak weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
      [weakSelf selectMapAnnotation:annotationToSelect];
    });
    return nil;
  }
  if (event.clickCount == 1) {
    auto __weak weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
      [weakSelf deselectAllMapAnnotations];
    });
  }

  if (event.clickCount < 2) {
    return event;
  }

  MKCoordinateRegion region = _mapView.region;
  region.center = [_mapView convertPoint:*point toCoordinateFromView:_mapView];
  region.span.latitudeDelta /= 2.0;
  region.span.longitudeDelta /= 2.0;
  [_mapView setRegion:region animated:YES];
  return nil;
}

- (void)selectMapAnnotation:(DRMapViewAnnotation *)annotation
{
  [_mapView selectAnnotation:annotation animated:YES];
}

- (void)deselectAllMapAnnotations
{
  for (id<MKAnnotation> const annotation in _mapView.selectedAnnotations) {
    [_mapView deselectAnnotation:annotation animated:YES];
  }
}

- (void)layout
{
  [super layout];
  _mapView.frame = self.bounds;
}

- (nullable NSView *)hitTest:(NSPoint)point
{
  return _interactionEnabled ? [super hitTest:point] : nil;
}

#endif

- (void)updateWithSettings:(const MapViewSettings &)settings interactionEnabled:(BOOL)interactionEnabled
{
  const BOOL needsInitialOutput = !_settings;
  const BOOL regionChanged = !_settings || _settings->center != settings.center || _settings->span != settings.span;
  const BOOL mapStyleChanged = !_settings || _settings->configuration != settings.configuration ||
    _settings->showPointsOfInterest != settings.showPointsOfInterest;
  const BOOL controlsChanged =
    !_settings || _settings->showScale != settings.showScale || _settings->showCompass != settings.showCompass;
  const BOOL userLocationModeChanged = !_settings || _settings->userLocationMode != settings.userLocationMode;
  const BOOL appearanceChanged = !_settings || _settings->appearance != settings.appearance;
  const BOOL interactionChanged = !_settings || _interactionEnabled != interactionEnabled;
  const BOOL annotationsChanged = !_settings || _settings->annotations != settings.annotations;

  if (regionChanged) {
    const MKCoordinateRegion region = {
      validCoordinate(settings.center),
      validSpan(settings.span),
    };
    [_mapView setRegion:region animated:NO];
  }

  if (mapStyleChanged) {
    [self updateMapStyle:settings.configuration showPointsOfInterest:settings.showPointsOfInterest];
  }

  if (controlsChanged) {
    _mapView.showsScale = settings.showScale;
    _mapView.showsCompass = settings.showCompass;
  }

  if (userLocationModeChanged) {
    [self updateUserLocationMode:settings.userLocationMode];
  }

  if (appearanceChanged) {
    [self updateAppearance:settings.appearance];
  }

  if (interactionChanged) {
    _interactionEnabled = interactionEnabled;
    _touchObserver.enabled = interactionEnabled;
    _mapView.zoomEnabled = interactionEnabled;
    _mapView.scrollEnabled = interactionEnabled;
    _mapView.rotateEnabled = interactionEnabled;
    _mapView.pitchEnabled = interactionEnabled;
#if TARGET_OS_IPHONE
    _mapView.userInteractionEnabled = interactionEnabled;
#endif
  }

  if (annotationsChanged) {
    [self reconcileAnnotations:settings.annotations];
  }
  [self refreshAnnotationImages];

  [self updateVisibleRegionOutputRecordingChange:NO];
  _outputDirty = _outputDirty || needsInitialOutput;
  _settings = settings;
}

- (void)reconcileAnnotations:(const diamond::engine::Unstructured &)value
{
  NSArray<DRMapViewAnnotation *> *const parsedAnnotations = DRMapViewAnnotationsFromUnstructured(value);
  NSDictionary<NSString *, DRMapViewAnnotation *> *const currentAnnotations = _annotationsByIdentifier;
  NSMutableDictionary<NSString *, DRMapViewAnnotation *> *const nextAnnotations = [NSMutableDictionary dictionary];
  NSMutableArray<DRMapViewAnnotation *> *const annotationsToAdd = [NSMutableArray array];
  NSMutableArray<DRMapViewAnnotation *> *const annotationsToRemove = [NSMutableArray array];
  NSMutableSet<NSString *> *const selectedIdentifiers = [NSMutableSet set];
  for (id<MKAnnotation> const selectedAnnotation in _mapView.selectedAnnotations) {
    DRMapViewAnnotation *_Nullable const mapAnnotation = DESafeCastToClass(selectedAnnotation, DRMapViewAnnotation);
    if (mapAnnotation) {
      [selectedIdentifiers addObject:mapAnnotation.identifier];
    }
  }

  for (DRMapViewAnnotation *const annotation in parsedAnnotations) {
    DRMapViewAnnotation *_Nullable const existingAnnotation = currentAnnotations[annotation.identifier];
    if (existingAnnotation && [existingAnnotation hasSameContentAsAnnotation:annotation]) {
      nextAnnotations[annotation.identifier] = existingAnnotation;
      continue;
    }
    if (existingAnnotation) {
      [annotationsToRemove addObject:existingAnnotation];
    }
    [annotationsToAdd addObject:annotation];
    nextAnnotations[annotation.identifier] = annotation;
    [_annotationImageReadiness removeObjectForKey:annotation.identifier];
  }

  for (NSString *const identifier in currentAnnotations) {
    DRMapViewAnnotation *_Nullable const currentAnnotation = currentAnnotations[identifier];
    if (!nextAnnotations[identifier] && currentAnnotation) {
      [annotationsToRemove addObject:currentAnnotation];
      [_annotationImageReadiness removeObjectForKey:identifier];
    }
  }

  if (annotationsToRemove.count > 0) {
    [_mapView removeAnnotations:annotationsToRemove];
  }
  if (annotationsToAdd.count > 0) {
    [_mapView addAnnotations:annotationsToAdd];
  }
  _annotationsByIdentifier = nextAnnotations;
  for (NSString *const identifier in selectedIdentifiers) {
    DRMapViewAnnotation *_Nullable const annotation = nextAnnotations[identifier];
    if (annotation) {
      [_mapView selectAnnotation:annotation animated:NO];
    }
  }
}

- (AnnotationImageResult)imageForAnnotation:(DRMapViewAnnotation *)annotation
{
  if (annotation.imageIdentifier == diamond::engine::IDInvalid || !_mediaManager) {
    return {nil, NO};
  }

  BOOL unresolved = NO;
  const folly::not_null_unique_ptr<diamond::renderer::DRImageResponse> response =
    [_mediaManager imageWithId:annotation.imageIdentifier
                       forSize:CGSizeMake(64.0, 64.0)
                     withScale:_mediaManager.screenScale];
  if (response->status() == ImageRequestStatus::NotFound ||
      response->status() == ImageRequestStatus::NeedsToRequestImageButCacheFound) {
    [_mediaManager requireResource:annotation.imageIdentifier];
    unresolved = YES;
  }
  if (response->status() == ImageRequestStatus::RequestingPhotoLibrary) {
    unresolved = YES;
  }

  DRImage *_Nullable const image = response->image();
  if (!image) {
    return {nil, unresolved};
  }
#if TARGET_OS_IPHONE
  return {image, unresolved};
#else
  CGImageRef const imageRef = image.CGImage;
  if (!imageRef) {
    return {nil, unresolved};
  }
  const CGFloat imageScale = image.scale > 0.0 ? image.scale : 1.0;
  CGSize imageSize = CGSizeMake(image.size.width / imageScale, image.size.height / imageScale);
  const CGFloat maximumDimension = std::max(imageSize.width, imageSize.height);
  if (maximumDimension > 64.0) {
    const CGFloat annotationScale = 64.0 / maximumDimension;
    imageSize.width *= annotationScale;
    imageSize.height *= annotationScale;
  }
  return {[[NSImage alloc] initWithCGImage:imageRef size:imageSize], unresolved};
#endif
}

- (void)refreshAnnotationImages
{
  _hasUnresolvedAnnotationImages = NO;
  NSMutableArray<DRMapViewAnnotation *> *const annotationsToReload = [NSMutableArray array];
  NSDictionary<NSString *, DRMapViewAnnotation *> *const annotations = _annotationsByIdentifier;
  for (DRMapViewAnnotation *const annotation in annotations.objectEnumerator) {
    if (annotation.imageIdentifier == diamond::engine::IDInvalid) {
      continue;
    }

    const AnnotationImageResult result = [self imageForAnnotation:annotation];
    _hasUnresolvedAnnotationImages = _hasUnresolvedAnnotationImages || result.unresolved;
    NSNumber *_Nullable const previousReadiness = _annotationImageReadiness[annotation.identifier];
    const BOOL imageReady = result.image != nil;
    _annotationImageReadiness[annotation.identifier] = @(imageReady);
    if (previousReadiness != nil && previousReadiness.boolValue != imageReady) {
      [annotationsToReload addObject:annotation];
    }
  }

  if (annotationsToReload.count == 0) {
    return;
  }
  NSSet<id<MKAnnotation>> *const selectedAnnotations = [NSSet setWithArray:_mapView.selectedAnnotations];
  [_mapView removeAnnotations:annotationsToReload];
  [_mapView addAnnotations:annotationsToReload];
  for (DRMapViewAnnotation *const annotation in annotationsToReload) {
    if ([selectedAnnotations containsObject:annotation]) {
      [_mapView selectAnnotation:annotation animated:NO];
    }
  }
}

- (nullable MKAnnotationView *)mapView:(MKMapView *)mapView viewForAnnotation:(id<MKAnnotation>)annotation
{
  DRMapViewAnnotation *_Nullable const mapAnnotation = DESafeCastToClass(annotation, DRMapViewAnnotation);
  if (!mapAnnotation) {
    return nil;
  }

  const AnnotationImageResult result = [self imageForAnnotation:mapAnnotation];
  DImage *_Nullable const image = result.image;
  MKAnnotationView *_Nullable annotationView = nil;
  if (image) {
    static NSString *const imageReuseIdentifier = @"DRMapViewImageAnnotation";
    annotationView = [mapView dequeueReusableAnnotationViewWithIdentifier:imageReuseIdentifier];
    if (!annotationView) {
      annotationView = [[MKAnnotationView alloc] initWithAnnotation:annotation reuseIdentifier:imageReuseIdentifier];
    }
    annotationView.image = image;
#if !TARGET_OS_IPHONE
    NSMutableAttributedString *const calloutText = [NSMutableAttributedString new];
    if (mapAnnotation.title.length > 0) {
      [calloutText
        appendAttributedString:[[NSAttributedString alloc]
                                 initWithString:mapAnnotation.title
                                     attributes:@{
                                       NSFontAttributeName : [NSFont boldSystemFontOfSize:NSFont.systemFontSize],
                                       NSForegroundColorAttributeName : NSColor.labelColor,
                                     }]];
    }
    if (mapAnnotation.subtitle.length > 0) {
      if (calloutText.length > 0) {
        [calloutText appendAttributedString:[[NSAttributedString alloc] initWithString:@"\n"]];
      }
      [calloutText
        appendAttributedString:[[NSAttributedString alloc]
                                 initWithString:mapAnnotation.subtitle
                                     attributes:@{
                                       NSFontAttributeName : [NSFont systemFontOfSize:NSFont.smallSystemFontSize],
                                       NSForegroundColorAttributeName : NSColor.secondaryLabelColor,
                                     }]];
    }
    if (calloutText.length > 0) {
      const NSRect textBounds =
        [calloutText boundingRectWithSize:NSMakeSize(240.0, CGFLOAT_MAX)
                                  options:NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingUsesFontLeading];
      const NSSize calloutSize = NSMakeSize(std::ceil(textBounds.size.width), std::ceil(textBounds.size.height));
      NSView *const calloutView =
        [[NSView alloc] initWithFrame:NSMakeRect(0.0, 0.0, calloutSize.width, calloutSize.height)];
      CATextLayer *const calloutTextLayer = [CATextLayer layer];
      calloutTextLayer.frame = calloutView.bounds;
      calloutTextLayer.string = calloutText;
      const CGFloat windowScale = self.window.backingScaleFactor;
      calloutTextLayer.contentsScale = windowScale > 0.0 ? windowScale : 1.0;
      calloutTextLayer.wrapped = YES;
      calloutView.wantsLayer = YES;
      calloutView.layer = calloutTextLayer;
      calloutView.translatesAutoresizingMaskIntoConstraints = NO;
      [NSLayoutConstraint activateConstraints:@[
        [calloutView.widthAnchor constraintEqualToConstant:calloutSize.width],
        [calloutView.heightAnchor constraintEqualToConstant:calloutSize.height],
      ]];
      annotationView.detailCalloutAccessoryView = calloutView;
    } else {
      annotationView.detailCalloutAccessoryView = nil;
    }
#endif
  } else {
    static NSString *const markerReuseIdentifier = @"DRMapViewMarkerAnnotation";
    annotationView = [mapView dequeueReusableAnnotationViewWithIdentifier:markerReuseIdentifier];
    if (!annotationView) {
      annotationView = [[MKMarkerAnnotationView alloc] initWithAnnotation:annotation
                                                          reuseIdentifier:markerReuseIdentifier];
    }
  }
  annotationView.annotation = annotation;
  annotationView.canShowCallout = mapAnnotation.title.length > 0 || mapAnnotation.subtitle.length > 0;
  return annotationView;
}

- (std::optional<diamond::engine::MapViewOutput>)takeOutputIfDirty
{
  if (!_outputDirty) {
    return std::nullopt;
  }
  _outputDirty = NO;
  return _output;
}

- (void)prepareForRendererReset
{
  _settings.reset();
  _outputDirty = YES;
}

- (void)mapViewWillStartLoadingMap:(MKMapView *)mapView
{
  if (!_output.loading) {
    _output.loading = true;
    _outputDirty = YES;
  }
}

- (void)mapViewDidFinishLoadingMap:(MKMapView *)mapView
{
  if (_output.loading) {
    _output.loading = false;
    _outputDirty = YES;
  }
}

- (void)mapView:(MKMapView *)mapView didFailLoadingMapWithError:(NSError *)error
{
  if (_output.loading) {
    _output.loading = false;
    _outputDirty = YES;
  }
}

- (void)mapView:(MKMapView *)mapView regionDidChangeAnimated:(BOOL)animated
{
  [self updateVisibleRegionOutputRecordingChange:YES];
}

- (void)mapViewDidChangeVisibleRegion:(MKMapView *)mapView
{
  [self updateVisibleRegionOutputRecordingChange:YES];
}

- (void)updateVisibleRegionOutputRecordingChange:(BOOL)recordChange
{
  const MKCoordinateRegion region = _mapView.region;
  const diamond::engine::FloatVec2 visibleCenter = {
    region.center.latitude,
    region.center.longitude,
  };
  const diamond::engine::FloatVec2 visibleSpan = {
    region.span.latitudeDelta,
    region.span.longitudeDelta,
  };
  if (recordChange && (_output.visibleCenter != visibleCenter || _output.visibleSpan != visibleSpan)) {
    ++_output.regionChangeSequence;
  }
  if (_output.visibleCenter != visibleCenter || _output.visibleSpan != visibleSpan) {
    _outputDirty = YES;
  }
  _output.visibleCenter = visibleCenter;
  _output.visibleSpan = visibleSpan;
}

- (void)mapViewWillStartLocatingUser:(MKMapView *)mapView
{
  if (!_output.locatingUser) {
    _output.locatingUser = true;
    _outputDirty = YES;
  }
}

- (void)mapViewDidStopLocatingUser:(MKMapView *)mapView
{
  if (_output.locatingUser) {
    _output.locatingUser = false;
    _outputDirty = YES;
  }
}

- (void)mapView:(MKMapView *)mapView didFailToLocateUserWithError:(NSError *)error
{
  _outputDirty = _outputDirty || _output.locatingUser || _output.userLocationAvailable ||
    _output.userLocation != diamond::engine::FloatVec2Zero;
  _output.locatingUser = false;
  _output.userLocationAvailable = false;
  _output.userLocation = {};
}

- (void)mapView:(MKMapView *)mapView didUpdateUserLocation:(MKUserLocation *)userLocation
{
  CLLocation *_Nullable const location = userLocation.location;
  const CLLocationCoordinate2D coordinate = location != nil ? location.coordinate : kCLLocationCoordinate2DInvalid;
  const BOOL userLocationAvailable = location != nil && CLLocationCoordinate2DIsValid(coordinate);
  const diamond::engine::FloatVec2 outputUserLocation = userLocationAvailable
    ? diamond::engine::FloatVec2 {coordinate.latitude, coordinate.longitude}
    : diamond::engine::FloatVec2Zero;
  if (_output.userLocationAvailable != userLocationAvailable || _output.userLocation != outputUserLocation) {
    _outputDirty = YES;
  }
  _output.userLocationAvailable = userLocationAvailable;
  _output.userLocation = outputUserLocation;
}

- (void)updateMapStyle:(MapViewConfiguration)configuration showPointsOfInterest:(BOOL)showPointsOfInterest
{
  const MKCoordinateRegion visibleRegion = _mapView.region;
  MKPointOfInterestFilter *const filter = pointOfInterestFilter(showPointsOfInterest);

  if (@available(macOS 13.0, iOS 16.0, *)) {
    switch (configuration) {
      case MapViewConfiguration::Standard:
      default: {
        MKStandardMapConfiguration *const mapConfiguration = [[MKStandardMapConfiguration alloc] init];
        mapConfiguration.pointOfInterestFilter = filter;
        _mapView.preferredConfiguration = mapConfiguration;
        break;
      }
      case MapViewConfiguration::Hybrid: {
        MKHybridMapConfiguration *const mapConfiguration = [[MKHybridMapConfiguration alloc] init];
        mapConfiguration.pointOfInterestFilter = filter;
        _mapView.preferredConfiguration = mapConfiguration;
        break;
      }
      case MapViewConfiguration::Satellite:
        _mapView.preferredConfiguration = [[MKImageryMapConfiguration alloc] init];
        break;
    }
  } else {
    switch (configuration) {
      case MapViewConfiguration::Standard:
      default:
        _mapView.mapType = MKMapTypeStandard;
        break;
      case MapViewConfiguration::Hybrid:
        _mapView.mapType = MKMapTypeHybrid;
        break;
      case MapViewConfiguration::Satellite:
        _mapView.mapType = MKMapTypeSatellite;
        break;
    }
    _mapView.pointOfInterestFilter = filter;
  }

  [_mapView setRegion:visibleRegion animated:NO];
}

- (void)updateUserLocationMode:(MapViewUserLocationMode)mode
{
  _mapView.showsUserLocation = mode != MapViewUserLocationMode::Off;
  if (mode == MapViewUserLocationMode::Off) {
    _outputDirty = _outputDirty || _output.locatingUser || _output.userLocationAvailable ||
      _output.userLocation != diamond::engine::FloatVec2Zero;
    _output.locatingUser = false;
    _output.userLocationAvailable = false;
    _output.userLocation = {};
  }

  MKUserTrackingMode trackingMode = MKUserTrackingModeNone;
  switch (mode) {
    case MapViewUserLocationMode::Off:
    case MapViewUserLocationMode::Show:
    default:
      break;
    case MapViewUserLocationMode::Follow:
      trackingMode = MKUserTrackingModeFollow;
      break;
    case MapViewUserLocationMode::FollowWithHeading:
#if TARGET_OS_IPHONE
      trackingMode = MKUserTrackingModeFollowWithHeading;
#else
      trackingMode = MKUserTrackingModeFollow;
#endif
      break;
  }
  [_mapView setUserTrackingMode:trackingMode animated:NO];
}

#pragma mark - Snapshot

/// `snapshot` with `annotationViews` drawn at their frames in `mapView`, which the snapshot covers point for point.
static CGImageRef _Nullable _copyImageWithAnnotations(MKMapSnapshot *snapshot,
                                                      MKMapView *mapView,
                                                      NSArray<MKAnnotationView *> *annotationViews)
{
  const CGSize size = mapView.bounds.size;
#if TARGET_OS_IPHONE
  UIGraphicsImageRenderer *const renderer = [[UIGraphicsImageRenderer alloc] initWithSize:size];
  UIImage *const image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *) {
    [snapshot.image drawInRect:CGRectMake(0, 0, size.width, size.height)];
    for (MKAnnotationView *annotationView in annotationViews) {
      [annotationView drawViewHierarchyInRect:[annotationView convertRect:annotationView.bounds toView:mapView]
                           afterScreenUpdates:NO];
    }
  }];
  return CGImageRetain(image.CGImage);
#else
  NSImage *const image = [[NSImage alloc] initWithSize:size];
  [image lockFocusFlipped:mapView.isFlipped];
  [snapshot.image drawInRect:NSMakeRect(0, 0, size.width, size.height)
                    fromRect:NSZeroRect
                   operation:NSCompositingOperationSourceOver
                    fraction:1
              respectFlipped:YES
                       hints:nil];
  for (MKAnnotationView *annotationView in annotationViews) {
    NSBitmapImageRep *const bitmap = [annotationView bitmapImageRepForCachingDisplayInRect:annotationView.bounds];
    if (bitmap) {
      [annotationView cacheDisplayInRect:annotationView.bounds toBitmapImageRep:bitmap];
      [bitmap drawInRect:[annotationView convertRect:annotationView.bounds toView:mapView]
                fromRect:NSZeroRect
               operation:NSCompositingOperationSourceOver
                fraction:1
          respectFlipped:YES
                   hints:nil];
    }
  }
  [image unlockFocus];
  NSRect bounds = NSMakeRect(0, 0, size.width, size.height);
  return CGImageRetain([image CGImageForProposedRect:&bounds context:nil hints:nil]);
#endif
}

- (void)snapshotWithCompletion:(void (^)(CGImageRef _Nullable image))completion
{
  const CGSize size = _mapView.bounds.size;
  if (size.width < 1 || size.height < 1) {
    completion(NULL);
    return;
  }
  MKMapSnapshotOptions *const options = [MKMapSnapshotOptions new];
  options.camera = _mapView.camera;
  options.size = size;
  if (@available(macOS 14.0, iOS 17.0, *)) {
    options.preferredConfiguration = _mapView.preferredConfiguration;
  } else {
    options.mapType = _mapView.mapType;
  }
#if TARGET_OS_IPHONE
  options.traitCollection = _mapView.traitCollection;
#else
  options.appearance = _mapView.effectiveAppearance;
#endif
  NSArray<MKAnnotationView *> *const annotationViews =
    [_mapView.annotations map:^id _Nullable(id<MKAnnotation> annotation) {
      return [self->_mapView viewForAnnotation:annotation];
    }];
  MKMapView *const mapView = _mapView;
  [[[MKMapSnapshotter alloc] initWithOptions:options]
    startWithCompletionHandler:^(MKMapSnapshot *_Nullable snapshot, NSError *_Nullable error) {
      CGImageRef const image = snapshot ? _copyImageWithAnnotations(snapshot, mapView, annotationViews) : NULL;
      completion(image);
      CGImageRelease(image);
    }];
}

- (void)updateAppearance:(AppearanceTheme)appearance
{
#if TARGET_OS_IPHONE
  switch (appearance) {
    case AppearanceTheme::Default:
    default:
      self.overrideUserInterfaceStyle = UIUserInterfaceStyleUnspecified;
      break;
    case AppearanceTheme::Light:
      self.overrideUserInterfaceStyle = UIUserInterfaceStyleLight;
      break;
    case AppearanceTheme::Dark:
      self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
      break;
  }
#else
  switch (appearance) {
    case AppearanceTheme::Default: {
      NSAppearanceName _Nullable const appearanceName = [NSApp.effectiveAppearance bestMatchFromAppearancesWithNames:@[
        NSAppearanceNameAqua,
        NSAppearanceNameDarkAqua,
      ]];
      self.appearance = [NSAppearance appearanceNamed:[appearanceName isEqualToString:NSAppearanceNameDarkAqua]
                                        ? NSAppearanceNameDarkAqua
                                        : NSAppearanceNameAqua];
      break;
    }
    case AppearanceTheme::Light:
      self.appearance = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
      break;
    case AppearanceTheme::Dark:
      self.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
      break;
    default:
      self.appearance = nil;
      break;
  }
#endif
}

@end

NS_ASSUME_NONNULL_END
