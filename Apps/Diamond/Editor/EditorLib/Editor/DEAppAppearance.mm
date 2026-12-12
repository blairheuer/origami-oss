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

#import "DEAppAppearance.h"

#import <AppKit/AppKit.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DiamondPreferences/DEPreferences.h>
#import <DiamondPreferences/DEPreferencesObservationManager.h>
#import <DiamondPreferences/DEPreferencesObserver.h>

static void *kDEAppAppearanceManagerKVOContext = &kDEAppAppearanceManagerKVOContext;
static NSString *const kDEAppAppearanceManagerEffectiveAppearanceKVOProperty = @"effectiveAppearance";

@interface DEAppAppearanceManager () <DEPreferencesObserver>
@end

@implementation DEAppAppearanceManager {
  BOOL _ignoreAppearanceUpdates;
  NSHashTable *_observers;
}

+ (instancetype)sharedInstance
{
  static DEAppAppearanceManager *sharedInstance;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    sharedInstance = [[DEAppAppearanceManager alloc] init];
  });
  return sharedInstance;
}

- (instancetype)init
{
  self = [super init];
  if (self) {
    _observers = [NSHashTable weakObjectsHashTable];
  }
  return self;
}

- (void)beginMonitoring
{
  // Monitor changes to effective appearance to get changes to the system light/dark
  // as well as high/low contrast.
  [NSApp addObserver:self
          forKeyPath:kDEAppAppearanceManagerEffectiveAppearanceKVOProperty
             options:0
             context:kDEAppAppearanceManagerKVOContext];

  // Monitor changes to the app preference
  [[DEPreferencesObservationManager sharedInstance] addObserver:self];

  // Make sure that we are up-to-date based on current preferences.
  [self _updateAppAppearance];
}

- (void)endMonitoring
{
  [NSApp removeObserver:self
             forKeyPath:kDEAppAppearanceManagerEffectiveAppearanceKVOProperty
                context:kDEAppAppearanceManagerKVOContext];

  [[DEPreferencesObservationManager sharedInstance] removeObserver:self];
}

- (void)addObserver:(id<DEAppAppearanceObserver>)observer
{
  [_observers addObject:observer];
}

- (void)removeObserver:(id<DEAppAppearanceObserver>)observer
{
  [_observers removeObject:observer];
}

- (void)_updateAppAppearance
{
  // Avoid triggering updates while responding to updates!
  if (_ignoreAppearanceUpdates) {
    return;
  }
  _ignoreAppearanceUpdates = YES;

  // Make sure we choose the appropriate appearance for our app based on our
  // app preference and the system, if desired.
  DEAppAppearance desiredAppearance = DEPreferences.appAppearance;

  // If our desired appearance is the system default then we need to determine what
  // that currently maps to and use that instead or else there seems to be some macOS
  // bug where things will not consistently be light or dark and we get a mix.
  if (desiredAppearance == DEAppAppearanceSystemDefault) {
    // You can determine if the system preference is for dark mode by checking user defaults.
    // If AppleInterfaceStyle is Dark then it is dark, nil is Light.
    NSString *const interfaceStyle = [[NSUserDefaults standardUserDefaults] valueForKey:@"AppleInterfaceStyle"];
    desiredAppearance = [interfaceStyle isEqualToString:@"Dark"] ? DEAppAppearanceDarkMode : DEAppAppearanceLightMode;
  }

  switch (desiredAppearance) {
    case DEAppAppearanceLightMode:
      NSApp.appearance = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
      break;

    case DEAppAppearanceDarkMode:
      NSApp.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
      break;

    case DEAppAppearanceSystemDefault:
      DEReportMustFix(
        @"Desired appearance of System Default should have been mapped to Light or Dark mode. Falling back to Light mode.");
      NSApp.appearance = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
      break;

    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEAppAppearance, desiredAppearance);
      break;
  }

  // NOTE: The appearance we set above may not have changed, but low/high contrast may have changed,
  // so we notify observers without checking if anything actually changed, so this could over notify.
  for (id<DEAppAppearanceObserver> observer in _observers) {
    [observer appAppearanceDidChange];
  }

  // Resume triggering updates for appearance changes.
  _ignoreAppearanceUpdates = NO;
}

#pragma mark - KVO

- (void)observeValueForKeyPath:(NSString *)keyPath
                      ofObject:(id)object
                        change:(NSDictionary *)change
                       context:(void *)context
{
  if (context == kDEAppAppearanceManagerKVOContext && object == NSApp &&
      [keyPath isEqualToString:kDEAppAppearanceManagerEffectiveAppearanceKVOProperty]) {
    [self _updateAppAppearance];
  }
}

#pragma mark - DEPreferencesObserver

- (NSArray<NSString *> *)preferenceKeysToObserve
{
  return @[
    kDEPreferenceAppAppearance,
  ];
}

- (void)preferenceDidUpdate:(NSString *)preference
{
  if ([preference isEqualToString:kDEPreferenceAppAppearance]) {
    [self _updateAppAppearance];
  }
}

@end
