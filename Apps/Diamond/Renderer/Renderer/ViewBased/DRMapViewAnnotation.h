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

// patternlint-disable-next-line maps-infra-no-third-party-map-sdks
#import <MapKit/MapKit.h>

#import <Utils/DDefines.h>
#import <diamond/foundation/unstructured.h>

NS_ASSUME_NONNULL_BEGIN

@interface DRMapViewAnnotation : NSObject <MKAnnotation>

D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithIdentifier:(NSString *)identifier
                        coordinate:(CLLocationCoordinate2D)coordinate
                             title:(nullable NSString *)title
                          subtitle:(nullable NSString *)subtitle
                   imageIdentifier:(diamond::engine::ID)imageIdentifier NS_DESIGNATED_INITIALIZER;

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) CLLocationCoordinate2D coordinate;
@property (nullable, nonatomic, readonly, copy) NSString *title;
@property (nullable, nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, assign) diamond::engine::ID imageIdentifier;

- (BOOL)hasSameContentAsAnnotation:(DRMapViewAnnotation *)annotation;

@end

FOUNDATION_EXPORT NSArray<DRMapViewAnnotation *> *
DRMapViewAnnotationsFromUnstructured(const diamond::engine::Unstructured &value);

NS_ASSUME_NONNULL_END
